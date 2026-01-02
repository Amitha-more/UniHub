const admin = require('firebase-admin');
const { onDocumentCreated, onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { setGlobalOptions } = require('firebase-functions/v2');
const fetch = require('node-fetch');
const functions = require('firebase-functions');

admin.initializeApp();
setGlobalOptions({ region: 'us-central1' });

exports.notifyOnEventCreate = onDocumentCreated({ document: 'events/{eventId}', region: 'asia-south1' }, async (event) => {
  const eventId = event.params.eventId;
  const snap = event.data;
  if (!snap) return;
  const eventData = snap.data();

  console.log(`[Event Created] Processing notifications for event: ${eventData.title}`);

  // Get users who have enabled 'eventCreated' notifications
  const usersSnapshot = await admin.firestore().collection('users').get();
  const prefsSnapshot = await admin.firestore().collection('notification_preferences').get();

  // Build preference map for quick lookup
  const userPrefsMap = {};
  prefsSnapshot.docs.forEach((doc) => {
    userPrefsMap[doc.id] = doc.data();
  });

  const tokens = [];
  const userIds = [];

  for (const userDoc of usersSnapshot.docs) {
    const userData = userDoc.data();
    const userPrefs = userPrefsMap[userDoc.id];

    // Check if user has FCM token and notifications enabled
    if (userData.fcmToken) {
      // IMPORTANT: Only send if user has explicitly enabled event notifications
      // Default is FALSE (opt-in) - user must go to settings and enable
      const wantsNotification = userPrefs && userPrefs.eventCreated === true;

      // Check if in quiet hours
      const inQuietHours = userPrefs && userPrefs.quietHoursEnabled &&
        isInQuietHours(userPrefs.quietHoursStart, userPrefs.quietHoursEnd);

      if (wantsNotification && !inQuietHours) {
        tokens.push(userData.fcmToken);
        userIds.push(userDoc.id);
      }
    }
  }

  if (tokens.length === 0) {
    console.log('No eligible users for notification.');
    return;
  }

  const payload = {
    notification: {
      title: `🎉 New Event: ${eventData.title}`,
      body: eventData.description || 'Check out this new event!',
      imageUrl: eventData.bannerUrl || undefined,
    },
    data: {
      eventId: eventId,
      type: 'eventCreated',
      actionUrl: `/event/${eventId}`,
      channel_id: 'fcm_default_channel',
    },
    android: {
      priority: 'high',
      notification: {
        channelId: 'fcm_default_channel',
        imageUrl: eventData.bannerUrl || undefined,
      },
    },
  };

  try {
    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: payload.notification,
      data: payload.data,
      android: payload.android,
    });

    // Save to in-app notification history for each user
    const batch = admin.firestore().batch();
    for (const userId of userIds) {
      const notificationRef = admin.firestore().collection('notifications').doc();
      batch.set(notificationRef, {
        userId: userId,
        title: `New Event: ${eventData.title}`,
        body: eventData.description || 'Check out this new event!',
        type: 'eventCreated',
        priority: 'normal',
        imageUrl: eventData.bannerUrl || null,
        data: {
          eventId: eventId,
        },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        actionUrl: `/event/${eventId}`,
      });
    }
    await batch.commit();

    console.log(`[Event Created] Sent notifications to ${tokens.length} users`);
  } catch (error) {
    console.error('[Event Created] Error sending notifications:', error);
  }
});

// Helper function to check if current time is in quiet hours
function isInQuietHours(start, end) {
  const now = new Date();
  const currentHour = now.getUTCHours(); // Use UTC or adjust based on user timezone

  if (start < end) {
    return currentHour >= start && currentHour < end;
  } else {
    return currentHour >= start || currentHour < end;
  }
}

// Notify when event is updated or cancelled
exports.notifyOnEventUpdate = onDocumentWritten({ document: 'events/{eventId}', region: 'us-central1' }, async (event) => {
  // Skip if document was created (handled by notifyOnEventCreate)
  if (!event.data.before || !event.data.before.exists) {
    console.log('[Event Update] Skipping - document created (handled by notifyOnEventCreate)');
    return;
  }

  // Skip if document was deleted
  if (!event.data.after || !event.data.after.exists) {
    console.log('[Event Update] Skipping - document deleted');
    return;
  }

  const before = event.data.before.data() || {};
  const after = event.data.after.data() || {};

  const eventId = event.params.eventId;
  const registeredUserIds = Array.isArray(after.registeredUserIds) ? after.registeredUserIds : [];

  if (registeredUserIds.length === 0) return;

  // Check if event was cancelled
  const wasCancelled = before.status !== 'cancelled' && after.status === 'cancelled';

  // Check if important fields were updated
  const wasUpdated = (
    before.title !== after.title ||
    before.description !== after.description ||
    before.location !== after.location ||
    before.venue !== after.venue ||
    (before.dateTime && after.dateTime && before.dateTime.toMillis() !== after.dateTime.toMillis())
  );

  if (!wasCancelled && !wasUpdated) return;

  const notificationType = wasCancelled ? 'eventCancelled' : 'eventUpdated';
  const priority = wasCancelled ? 'urgent' : 'high';

  // Get tokens for registered users who want this type of notification
  const prefsSnapshot = await admin.firestore().collection('notification_preferences')
    .where(admin.firestore.FieldPath.documentId(), 'in', registeredUserIds)
    .get();

  const userPrefsMap = {};
  prefsSnapshot.docs.forEach((doc) => {
    userPrefsMap[doc.id] = doc.data();
  });

  const usersSnapshot = await admin.firestore().collection('users')
    .where(admin.firestore.FieldPath.documentId(), 'in', registeredUserIds)
    .get();

  const tokens = [];
  const notifyUserIds = [];

  for (const userDoc of usersSnapshot.docs) {
    const userData = userDoc.data();
    const userPrefs = userPrefsMap[userDoc.id];

    if (userData.fcmToken) {
      const wantsNotification = !userPrefs ||
        (wasCancelled ? userPrefs.eventCancelled !== false : userPrefs.eventUpdated !== false);

      const inQuietHours = userPrefs && userPrefs.quietHoursEnabled &&
        isInQuietHours(userPrefs.quietHoursStart, userPrefs.quietHoursEnd);

      if (wantsNotification && !inQuietHours) {
        tokens.push(userData.fcmToken);
        notifyUserIds.push(userDoc.id);
      }
    }
  }

  if (tokens.length === 0) return;

  const title = wasCancelled ?
    `❌ Event Cancelled: ${after.title}` :
    `📝 Event Updated: ${after.title}`;

  const body = wasCancelled ?
    'This event has been cancelled. We apologize for any inconvenience.' :
    'Event details have been updated. Check the latest information.';

  const payload = {
    notification: {
      title: title,
      body: body,
    },
    data: {
      eventId: eventId,
      type: notificationType,
      priority: priority,
      actionUrl: `/event/${eventId}`,
      channel_id: 'fcm_default_channel',
    },
    android: {
      priority: 'high',
      notification: {
        channelId: 'fcm_default_channel',
      },
    },
  };

  try {
    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: payload.notification,
      data: payload.data,
      android: payload.android,
    });

    // Save to notification history
    const batch = admin.firestore().batch();
    for (const userId of notifyUserIds) {
      const notificationRef = admin.firestore().collection('notifications').doc();
      batch.set(notificationRef, {
        userId: userId,
        title: title,
        body: body,
        type: notificationType,
        priority: priority,
        imageUrl: after.bannerUrl || null,
        data: {
          eventId: eventId,
        },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        actionUrl: `/event/${eventId}`,
      });
    }
    await batch.commit();

    console.log(`[Event ${wasCancelled ? 'Cancelled' : 'Updated'}] Notified ${tokens.length} users`);
  } catch (error) {
    console.error(`[Event Update] Error:`, error);
  }
});

exports.sendEventReminders = onSchedule({ schedule: 'every 1 minutes', timeZone: 'UTC' }, async () => {
  const now = admin.firestore.Timestamp.now();
  const oneHourLater = admin.firestore.Timestamp.fromMillis(now.toMillis() + 60 * 60 * 1000);

  // Query events starting in ~1 hour (10-minute window to avoid misses)
  const eventsSnapshot = await admin.firestore().collection('events')
    .where('dateTime', '>=', oneHourLater)
    .where('dateTime', '<', admin.firestore.Timestamp.fromMillis(oneHourLater.toMillis() + 10 * 60 * 1000))
    .get();

  for (const eventDoc of eventsSnapshot.docs) {
    const eventData = eventDoc.data();
    const reminderUsers = eventData.reminderUsers || [];
    if (reminderUsers.length === 0) continue;

    // Get FCM tokens for these users
    const tokens = [];
    for (const uid of reminderUsers) {
      const userDoc = await admin.firestore().collection('users').doc(uid).get();
      if (userDoc.exists && userDoc.data().fcmToken) {
        tokens.push(userDoc.data().fcmToken);
      }
    }

    if (tokens.length > 0) {
      const payload = {
        notification: {
          title: `Event Reminder: ${eventData.title}`,
          body: `Starts in 1 hour${eventData.location ? ' at ' + eventData.location : ''}`,
        },
        data: {
          eventId: eventDoc.id,
          channel_id: 'fcm_default_channel',
        },
        android: {
          priority: 'high',
          notification: { channelId: 'fcm_default_channel' },
        },
      };
      await admin.messaging().sendEachForMulticast({
        tokens,
        notification: payload.notification,
        data: payload.data,
        android: payload.android,
      });
    }

    // Prevent duplicate reminders for this event
    await eventDoc.ref.update({ reminderUsers: [] });
  }
});

// Immediate push when a user enables a reminder on an event
exports.notifyOnReminderEnrollment = onDocumentWritten({ document: 'events/{eventId}', region: 'us-central1' }, async (event) => {
  // Skip if document was just created
  if (!event.data.before || !event.data.before.exists) {
    console.log('[Reminder Enrollment] Skipping - new event created');
    return;
  }

  // Skip if document was deleted
  if (!event.data.after || !event.data.after.exists) {
    console.log('[Reminder Enrollment] Skipping - event deleted');
    return;
  }

  const before = event.data.before.data() || {};
  const after = event.data.after.data() || {};

  const beforeUsers = Array.isArray(before.reminderUsers) ? before.reminderUsers : [];
  const afterUsers = Array.isArray(after.reminderUsers) ? after.reminderUsers : [];

  const newlyAdded = afterUsers.filter((uid) => !beforeUsers.includes(uid));
  if (newlyAdded.length === 0) {
    console.log('[Reminder Enrollment] No new reminder enrollments');
    return;
  }

  // Fetch tokens for just the newly added users
  const tokens = [];
  const notifyUserIds = [];
  for (const uid of newlyAdded) {
    const userDoc = await admin.firestore().collection('users').doc(uid).get();
    if (userDoc.exists && userDoc.data().fcmToken) {
      tokens.push(userDoc.data().fcmToken);
      notifyUserIds.push(uid);
    }
  }

  if (tokens.length === 0) return;

  const payload = {
    notification: {
      title: `⏰ Reminder enabled: ${after.title || 'Event'}`,
      body: 'We will notify you before it starts.',
    },
    data: {
      eventId: event.params.eventId,
      type: 'eventReminder',
      channel_id: 'fcm_default_channel',
    },
    android: {
      priority: 'high',
      notification: { channelId: 'fcm_default_channel' },
    },
  };

  try {
    await admin.messaging().sendToDevice(tokens, payload, { priority: 'high' });

    // Save to notification history
    const batch = admin.firestore().batch();
    for (const userId of notifyUserIds) {
      const notificationRef = admin.firestore().collection('notifications').doc();
      batch.set(notificationRef, {
        userId: userId,
        title: `Reminder enabled: ${after.title}`,
        body: 'We will notify you before it starts.',
        type: 'eventReminder',
        priority: 'normal',
        data: {
          eventId: event.params.eventId,
        },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        actionUrl: `/event/${event.params.eventId}`,
      });
    }
    await batch.commit();
  } catch (error) {
    console.error('[Reminder Enrollment] Error:', error);
  }
});

// Notify user on registration confirmation
exports.notifyOnRegistration = onDocumentWritten({ document: 'events/{eventId}', region: 'us-central1' }, async (event) => {
  // Skip if document was just created (no registrations yet)
  if (!event.data.before || !event.data.before.exists) {
    console.log('[Registration] Skipping - new event created');
    return;
  }

  // Skip if document was deleted
  if (!event.data.after || !event.data.after.exists) {
    console.log('[Registration] Skipping - event deleted');
    return;
  }

  const before = event.data.before.data() || {};
  const after = event.data.after.data() || {};

  const beforeRegistered = Array.isArray(before.registeredUserIds) ? before.registeredUserIds : [];
  const afterRegistered = Array.isArray(after.registeredUserIds) ? after.registeredUserIds : [];

  const newlyRegistered = afterRegistered.filter((uid) => !beforeRegistered.includes(uid));

  if (newlyRegistered.length === 0) {
    console.log('[Registration] No new registrations');
    return;
  }

  const eventId = event.params.eventId;

  for (const userId of newlyRegistered) {
    try {
      const userDoc = await admin.firestore().collection('users').doc(userId).get();
      const prefsDoc = await admin.firestore().collection('notification_preferences').doc(userId).get();

      if (!userDoc.exists || !userDoc.data().fcmToken) continue;

      const userData = userDoc.data();
      const userPrefs = prefsDoc.exists ? prefsDoc.data() : {};

      // Check if user wants registration confirmation
      const wantsNotification = !userPrefs || userPrefs.registrationConfirmed !== false;

      if (!wantsNotification) continue;

      const payload = {
        notification: {
          title: `✅ Registration Confirmed`,
          body: `You're registered for ${after.title}`,
        },
        data: {
          eventId: eventId,
          type: 'registrationConfirmed',
          actionUrl: `/event/${eventId}`,
          channel_id: 'fcm_default_channel',
        },
        android: {
          priority: 'high',
          notification: { channelId: 'fcm_default_channel' },
        },
      };

      await admin.messaging().send({
        token: userData.fcmToken,
        notification: payload.notification,
        data: payload.data,
        android: payload.android,
      });

      // Save to notification history
      await admin.firestore().collection('notifications').add({
        userId: userId,
        title: 'Registration Confirmed',
        body: `You're registered for ${after.title}`,
        type: 'registrationConfirmed',
        priority: 'normal',
        imageUrl: after.bannerUrl || null,
        data: {
          eventId: eventId,
        },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        actionUrl: `/event/${eventId}`,
      });

      console.log(`[Registration] Confirmed for user ${userId}`);
    } catch (error) {
      console.error(`[Registration] Error for user ${userId}:`, error);
    }
  }
});

// Trigger: when a note is created, call backend for moderation/analytics
exports.onNoteCreated = onDocumentCreated({ document: 'notes/{noteId}', region: 'us-central1' }, async (event) => {
  const snap = event.data;
  if (!snap) return;
  const data = snap.data();

  const backendConfig = functions.config().backend;
  const backendBaseUrl = process.env.BACKEND_BASE_URL || (backendConfig && backendConfig.base_url) || 'http://localhost:8080';

  // Dummy moderation call
  try {
    await fetch(`${backendBaseUrl}/moderateNotes`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        noteId: event.params.noteId,
        title: data.title,
        subject: data.subject,
        tags: data.tags || [],
        fileUrl: data.fileUrl,
        uploaderId: data.uploaderId,
        uploaderName: data.uploaderName,
      }),
    });
  } catch (e) {
    console.error('Moderation call failed', e);
  }

  // Notify analytics of new note
  try {
    await fetch(`${backendBaseUrl}/analytics`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        type: 'note_created',
        noteId: event.params.noteId,
        subject: data.subject,
        uploaderId: data.uploaderId,
        timestamp: Date.now(),
      }),
    });
  } catch (e) {
    console.error('Analytics call failed', e);
  }
});

// Scheduled cleanup: Mark expired events as completed
// Runs every day at 2 AM UTC
exports.updateExpiredEvents = onSchedule({ schedule: 'every day 02:00', timeZone: 'UTC' }, async () => {
  console.log('[Scheduled] Starting expired events cleanup...');

  const now = admin.firestore.Timestamp.now();

  try {
    // Find all events that are past but still marked as upcoming
    const expiredEventsSnapshot = await admin.firestore().collection('events')
      .where('dateTime', '<', now)
      .where('status', '==', 'upcoming')
      .get();

    console.log(`[Scheduled] Found ${expiredEventsSnapshot.size} expired events to update`);

    if (expiredEventsSnapshot.empty) {
      console.log('[Scheduled] No expired events found');
      return;
    }

    // Batch update for efficiency
    const batch = admin.firestore().batch();

    expiredEventsSnapshot.docs.forEach((doc) => {
      batch.update(doc.ref, {
        status: 'completed',
        completedAt: now,
        updatedAt: now,
      });
    });

    await batch.commit();
    console.log(`[Scheduled] Successfully marked ${expiredEventsSnapshot.size} events as completed`);
  } catch (error) {
    console.error('[Scheduled] Error updating expired events:', error);
  }
});

// ==================== CLUB POST NOTIFICATIONS ====================

// Notify club members when a new announcement is posted
exports.notifyOnClubAnnouncement = onDocumentCreated({ document: 'club_posts/{postId}', region: 'asia-south1' }, async (event) => {
  const postId = event.params.postId;
  const snap = event.data;
  if (!snap) return;
  const postData = snap.data();

  // Only notify for announcements (not general posts)
  if (postData.type !== 'announcement') {
    console.log(`[Club Post] Skipping notification for non-announcement post type: ${postData.type}`);
    return;
  }

  console.log(`[Club Post] Processing notifications for club announcement in club: ${postData.clubId}`);

  try {
    // Get club details
    const clubDoc = await admin.firestore().collection('clubs').doc(postData.clubId).get();
    if (!clubDoc.exists) {
      console.log(`[Club Post] Club not found: ${postData.clubId}`);
      return;
    }
    const clubData = clubDoc.data();
    const clubMembers = clubData.members || [];

    if (clubMembers.length === 0) {
      console.log('[Club Post] No members to notify');
      return;
    }

    // Get notification preferences for all members
    const prefsSnapshot = await admin.firestore().collection('notification_preferences').get();
    const userPrefsMap = {};
    prefsSnapshot.docs.forEach((doc) => {
      userPrefsMap[doc.id] = doc.data();
    });

    const tokens = [];
    const userIds = [];

    // Get FCM tokens for eligible members
    for (const memberId of clubMembers) {
      // Don't notify the post author
      if (memberId === postData.authorId) continue;

      const userDoc = await admin.firestore().collection('users').doc(memberId).get();
      if (!userDoc.exists) continue;

      const userData = userDoc.data();
      const userPrefs = userPrefsMap[memberId];

      // Check if user has FCM token and wants club announcements
      if (userData.fcmToken) {
        const wantsNotification = userPrefs && userPrefs.clubAnnouncement === true;

        // Check if in quiet hours
        const inQuietHours = userPrefs && userPrefs.quietHoursEnabled &&
          isInQuietHours(userPrefs.quietHoursStart, userPrefs.quietHoursEnd);

        if (wantsNotification && !inQuietHours) {
          tokens.push(userData.fcmToken);
          userIds.push(memberId);
        }
      }
    }

    if (tokens.length === 0) {
      console.log('[Club Post] No eligible users for notification');
      return;
    }

    // Prepare notification payload
    const title = `📢 ${clubData.name}: New Announcement`;
    const body = postData.content.length > 100 ?
      postData.content.substring(0, 100) + '...' :
      postData.content;

    const payload = {
      notification: {
        title: title,
        body: body,
        imageUrl: postData.imageUrls && postData.imageUrls.length > 0 ? postData.imageUrls[0] : undefined,
      },
      data: {
        postId: postId,
        clubId: postData.clubId,
        type: 'clubAnnouncement',
        actionUrl: `/club/${postData.clubId}/post/${postId}`,
        channel_id: 'fcm_default_channel',
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'fcm_default_channel',
          imageUrl: postData.imageUrls && postData.imageUrls.length > 0 ? postData.imageUrls[0] : undefined,
        },
      },
    };

    // Send push notifications
    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: payload.notification,
      data: payload.data,
      android: payload.android,
    });

    // Save to in-app notification history
    const batch = admin.firestore().batch();
    for (const userId of userIds) {
      const notificationRef = admin.firestore().collection('notifications').doc();
      batch.set(notificationRef, {
        userId: userId,
        title: title,
        body: body,
        type: 'clubAnnouncement',
        priority: 'normal',
        imageUrl: postData.imageUrls && postData.imageUrls.length > 0 ? postData.imageUrls[0] : null,
        data: {
          postId: postId,
          clubId: postData.clubId,
        },
        isRead: false,
        createdAt: admin.firestore.Timestamp.now(),
      });
    }
    await batch.commit();

    console.log(`[Club Post] Successfully sent notifications to ${tokens.length} members`);
  } catch (error) {
    console.error('[Club Post] Error sending notifications:', error);
  }
});

// Scheduled cleanup: Archive old completed events (older than 30 days)
// Runs every Sunday at 3 AM UTC
exports.archiveOldEvents = onSchedule({ schedule: 'every sunday 03:00', timeZone: 'UTC' }, async () => {
  console.log('[Scheduled] Starting old events archival...');

  const daysOld = 30;
  const cutoffDate = admin.firestore.Timestamp.fromMillis(
    Date.now() - (daysOld * 24 * 60 * 60 * 1000),
  );

  try {
    // Find completed events older than cutoff
    const oldEventsSnapshot = await admin.firestore().collection('events')
      .where('status', '==', 'completed')
      .where('completedAt', '<', cutoffDate)
      .get();

    console.log(`[Scheduled] Found ${oldEventsSnapshot.size} old events to archive`);

    if (oldEventsSnapshot.empty) {
      console.log('[Scheduled] No old events to archive');
      return;
    }

    const batch = admin.firestore().batch();
    const now = admin.firestore.Timestamp.now();

    oldEventsSnapshot.docs.forEach((doc) => {
      const data = doc.data();

      // Copy to archive collection
      const archiveRef = admin.firestore().collection('archived_events').doc(doc.id);
      batch.set(archiveRef, {
        ...data,
        archivedAt: now,
      });

      // Delete from main collection
      batch.delete(doc.ref);
    });

    await batch.commit();
    console.log(`[Scheduled] Successfully archived ${oldEventsSnapshot.size} events`);
  } catch (error) {
    console.error('[Scheduled] Error archiving old events:', error);
  }
});

// Optional: Hard delete very old archived events (older than 90 days)
// Runs on the 1st of every month at 4 AM UTC
exports.deleteOldArchivedEvents = onSchedule({ schedule: '0 4 1 * *', timeZone: 'UTC' }, async () => {
  console.log('[Scheduled] Starting permanent deletion of old archived events...');

  const daysOld = 90;
  const cutoffDate = admin.firestore.Timestamp.fromMillis(
    Date.now() - (daysOld * 24 * 60 * 60 * 1000),
  );

  try {
    const oldArchivedSnapshot = await admin.firestore().collection('archived_events')
      .where('archivedAt', '<', cutoffDate)
      .get();

    console.log(`[Scheduled] Found ${oldArchivedSnapshot.size} archived events to delete permanently`);

    if (oldArchivedSnapshot.empty) {
      console.log('[Scheduled] No old archived events to delete');
      return;
    }

    const batch = admin.firestore().batch();

    for (const doc of oldArchivedSnapshot.docs) {
      const data = doc.data();

      // Delete banner image from Storage if exists
      if (data.bannerUrl) {
        try {
          const bucket = admin.storage().bucket();
          const filePath = decodeURIComponent(data.bannerUrl.split('/o/')[1].split('?')[0]);
          await bucket.file(filePath).delete();
          console.log(`[Scheduled] Deleted banner: ${filePath}`);
        } catch (storageError) {
          console.error(`[Scheduled] Error deleting banner for ${doc.id}:`, storageError);
          // Continue with deletion even if banner deletion fails
        }
      }

      batch.delete(doc.ref);
    }

    await batch.commit();
    console.log(`[Scheduled] Permanently deleted ${oldArchivedSnapshot.size} archived events`);
  } catch (error) {
    console.error('[Scheduled] Error deleting archived events:', error);
  }
});
