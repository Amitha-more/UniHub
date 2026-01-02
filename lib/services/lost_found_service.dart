import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/lost_found_item.dart';
import '../models/match.dart';
import '../models/claim.dart';

/// Result class for item creation with matching information
class ItemCreationResult {
  final String itemId;
  final List<ItemMatch> matches;
  final bool hasMatches;

  ItemCreationResult({
    required this.itemId,
    required this.matches,
  }) : hasMatches = matches.isNotEmpty;
}

class LostFoundService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Collections
  static const String lostItemsCollection = 'lost_items';
  static const String foundItemsCollection = 'found_items';
  static const String matchesCollection = 'matches';
  static const String claimsCollection = 'claims';

  // =================== ITEMS CRUD ===================

  /// Create a new lost or found item
  Future<ItemCreationResult> createItem(LostFoundItem item, File? imageFile) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      String? imageUrl;
      
      // Upload image if provided
      if (imageFile != null) {
        imageUrl = await _uploadImage(imageFile, item.type);
      }

      final itemWithImage = item.copyWith(
        imageUrl: imageUrl,
        userId: user.uid,
        userEmail: user.email ?? '',
        userName: user.displayName ?? 'Anonymous',
      );

      // Add to appropriate collection
      final collection = item.type == ItemType.lost 
        ? lostItemsCollection 
        : foundItemsCollection;
      
      final docRef = await _firestore
          .collection(collection)
          .add(itemWithImage.toJson());

      // Update the item with the generated ID
      final finalItem = itemWithImage.copyWith(id: docRef.id);
      await docRef.update({'id': docRef.id});

      // Find potential matches
      final matches = await _findAndCreateMatches(finalItem);

      return ItemCreationResult(
        itemId: docRef.id,
        matches: matches,
      );
    } catch (e) {
      print('Error creating item: $e');
      rethrow;
    }
  }

  /// Get all active lost items
  Stream<List<LostFoundItem>> getLostItems() {
    return _firestore
        .collection(lostItemsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LostFoundItem.fromJson(doc.data()))
            .where((item) => item.status == ItemStatus.active)
            .toList());
  }

  /// Get all active found items
  Stream<List<LostFoundItem>> getFoundItems() {
    return _firestore
        .collection(foundItemsCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LostFoundItem.fromJson(doc.data()))
            .where((item) => item.status == ItemStatus.active)
            .toList());
  }

  /// Get user's own posts
  Stream<List<LostFoundItem>> getUserItems() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get both lost and found items
    return Stream.periodic(const Duration(seconds: 1)).asyncMap((_) async {
      final futures = await Future.wait([
        _firestore
            .collection(lostItemsCollection)
            .where('userId', isEqualTo: user.uid)
            .get(),
        _firestore
            .collection(foundItemsCollection)
            .where('userId', isEqualTo: user.uid)
            .get(),
      ]);

      final allItems = <LostFoundItem>[];
      for (var snapshot in futures) {
        allItems.addAll(snapshot.docs
            .map((doc) => LostFoundItem.fromJson(doc.data())));
      }
      allItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return allItems;
    });
  }

  /// Get a specific item by ID and type
  Future<LostFoundItem?> getItemById(String id, ItemType type) async {
    try {
      final collection = type == ItemType.lost 
        ? lostItemsCollection 
        : foundItemsCollection;
      
      final doc = await _firestore.collection(collection).doc(id).get();
      
      if (doc.exists) {
        return LostFoundItem.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting item: $e');
      return null;
    }
  }

  /// Update item status
  Future<void> updateItemStatus(String id, ItemType type, ItemStatus status) async {
    try {
      final collection = type == ItemType.lost 
        ? lostItemsCollection 
        : foundItemsCollection;
      
      await _firestore.collection(collection).doc(id).update({
        'status': status.name,
        'resolvedAt': status == ItemStatus.resolved 
          ? Timestamp.fromDate(DateTime.now()) 
          : null,
      });
    } catch (e) {
      print('Error updating item status: $e');
      rethrow;
    }
  }

  // =================== MATCHES ===================

  /// Find potential matches for a new item
  Future<List<ItemMatch>> _findAndCreateMatches(LostFoundItem newItem) async {
    final matches = <ItemMatch>[];
    
    try {
      // Get opposite type items (if lost, search found and vice versa)
      final oppositeType = newItem.type == ItemType.lost 
        ? ItemType.found 
        : ItemType.lost;
      
      final oppositeCollection = oppositeType == ItemType.lost 
        ? lostItemsCollection 
        : foundItemsCollection;

      final oppositeItems = await _firestore
          .collection(oppositeCollection)
          .get();

      for (var doc in oppositeItems.docs) {
        final item = LostFoundItem.fromJson(doc.data());
        
        // Skip items from the same user or inactive items
        if (item.userId == newItem.userId || item.status != ItemStatus.active) continue;

        // Calculate similarity
        final similarity = _calculateSimilarity(newItem, item);
        
        // If similarity is above threshold, create a match
        if (similarity.score >= 0.6) { // 60% threshold
          final match = await _createMatch(newItem, item, similarity);
          matches.add(match);
        }
      }
    } catch (e) {
      print('Error finding matches: $e');
    }
    
    return matches;
  }

  /// Create a match record
  Future<ItemMatch> _createMatch(
    LostFoundItem item1, 
    LostFoundItem item2, 
    MatchSimilarity similarity
  ) async {
    try {
      // Ensure we have lost item first, found item second
      final lostItem = item1.type == ItemType.lost ? item1 : item2;
      final foundItem = item1.type == ItemType.found ? item1 : item2;

      final match = ItemMatch(
        id: '',
        lostItemId: lostItem.id,
        foundItemId: foundItem.id,
        similarityScore: similarity.score,
        matchFactors: similarity.factors,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection(matchesCollection)
          .add(match.toJson());

      await docRef.update({'id': docRef.id});
      
      // Return the match with the generated ID
      final finalMatch = ItemMatch(
        id: docRef.id,
        lostItemId: lostItem.id,
        foundItemId: foundItem.id,
        similarityScore: similarity.score,
        matchFactors: similarity.factors,
        createdAt: match.createdAt,
      );
      
      return finalMatch;
    } catch (e) {
      print('Error creating match: $e');
      rethrow;
    }
  }

  /// Get matches for a specific item
  Stream<List<ItemMatch>> getMatchesForItem(String itemId, ItemType type) {
    final field = type == ItemType.lost ? 'lostItemId' : 'foundItemId';
    
    return _firestore
        .collection(matchesCollection)
        .where(field, isEqualTo: itemId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ItemMatch.fromJson(doc.data()))
            .where((match) => match.status == MatchStatus.pending)
            .toList()
            ..sort((a, b) => b.similarityScore.compareTo(a.similarityScore)));
  }

  // =================== CLAIMS ===================

  /// Create a claim request
  Future<String> createClaim(
    String lostItemId, 
    String foundItemId, 
    String? message
  ) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      // Get both items to get user details
      final lostItem = await getItemById(lostItemId, ItemType.lost);
      final foundItem = await getItemById(foundItemId, ItemType.found);

      if (lostItem == null || foundItem == null) {
        throw Exception('Items not found');
      }

      // Ensure the claimer is the owner of the lost item
      if (lostItem.userId != user.uid) {
        throw Exception('You can only claim your own lost items');
      }

      final claim = Claim(
        id: '',
        lostItemId: lostItemId,
        foundItemId: foundItemId,
        claimerId: user.uid,
        finderId: foundItem.userId,
        claimerEmail: user.email ?? '',
        finderEmail: foundItem.userEmail,
        claimerName: user.displayName ?? 'Anonymous',
        finderName: foundItem.userName,
        claimMessage: message,
        createdAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection(claimsCollection)
          .add(claim.toJson());

      await docRef.update({'id': docRef.id});

      // Update match status if exists
      await _updateMatchStatus(lostItemId, foundItemId, MatchStatus.claimed);

      return docRef.id;
    } catch (e) {
      print('Error creating claim: $e');
      rethrow;
    }
  }

  /// Get claims for a user (both as claimer and finder)
  Stream<List<Claim>> getUserClaims() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    return Stream.periodic(const Duration(seconds: 1)).asyncMap((_) async {
      final futures = await Future.wait([
        // Claims where user is the claimer
        _firestore
            .collection(claimsCollection)
            .where('claimerId', isEqualTo: user.uid)
            .get(),
        // Claims where user is the finder
        _firestore
            .collection(claimsCollection)
            .where('finderId', isEqualTo: user.uid)
            .get(),
      ]);

      final allClaims = <Claim>[];
      for (var snapshot in futures) {
        allClaims.addAll(snapshot.docs
            .map((doc) => Claim.fromJson(doc.data())));
      }
      allClaims.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return allClaims;
    });
  }

  /// Get a specific claim by ID
  Future<Claim?> getClaimById(String claimId) async {
    try {
      final doc = await _firestore
          .collection(claimsCollection)
          .doc(claimId)
          .get();
      
      if (doc.exists) {
        return Claim.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting claim: $e');
      return null;
    }
  }

  /// Respond to a claim (approve/reject)
  Future<void> respondToClaim(
    String claimId, 
    bool approve, 
    String? finderMessage
  ) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      final claimDoc = await _firestore
          .collection(claimsCollection)
          .doc(claimId)
          .get();

      if (!claimDoc.exists) {
        throw Exception('Claim not found');
      }

      final claim = Claim.fromJson(claimDoc.data()!);

      // Ensure the current user is the finder
      if (claim.finderId != user.uid) {
        throw Exception('You can only respond to claims for your items');
      }

      final newStatus = approve ? ClaimStatus.approved : ClaimStatus.rejected;

      await _firestore.collection(claimsCollection).doc(claimId).update({
        'status': newStatus.name,
        'finderMessage': approve ? finderMessage : null,
        'respondedAt': Timestamp.fromDate(DateTime.now()),
      });

      // If approved, update both items to claimed status
      if (approve) {
        await updateItemStatus(claim.lostItemId, ItemType.lost, ItemStatus.claimed);
        await updateItemStatus(claim.foundItemId, ItemType.found, ItemStatus.claimed);
      }
    } catch (e) {
      print('Error responding to claim: $e');
      rethrow;
    }
  }

  /// Mark a claim as resolved (item collected)
  Future<void> resolveClaim(String claimId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      final claimDoc = await _firestore
          .collection(claimsCollection)
          .doc(claimId)
          .get();

      if (!claimDoc.exists) {
        throw Exception('Claim not found');
      }

      final claim = Claim.fromJson(claimDoc.data()!);

      // Either claimer or finder can mark as resolved
      if (claim.claimerId != user.uid && claim.finderId != user.uid) {
        throw Exception('You are not authorized to resolve this claim');
      }

      await _firestore.collection(claimsCollection).doc(claimId).update({
        'status': ClaimStatus.resolved.name,
        'resolvedAt': Timestamp.fromDate(DateTime.now()),
      });

      // Update both items to resolved status
      await updateItemStatus(claim.lostItemId, ItemType.lost, ItemStatus.resolved);
      await updateItemStatus(claim.foundItemId, ItemType.found, ItemStatus.resolved);
    } catch (e) {
      print('Error resolving claim: $e');
      rethrow;
    }
  }

  // =================== HELPER METHODS ===================

  /// Upload image to Firebase Storage
  Future<String> _uploadImage(File imageFile, ItemType type) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    try {
      final fileName = '${type.name}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = 'lost_found/${user.uid}/$fileName';
      
      final ref = _storage.ref().child(path);
      await ref.putFile(imageFile);
      
      return await ref.getDownloadURL();
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  /// Update match status
  Future<void> _updateMatchStatus(
    String lostItemId, 
    String foundItemId, 
    MatchStatus status
  ) async {
    try {
      final matches = await _firestore
          .collection(matchesCollection)
          .where('lostItemId', isEqualTo: lostItemId)
          .where('foundItemId', isEqualTo: foundItemId)
          .get();

      for (var doc in matches.docs) {
        await doc.reference.update({'status': status.name});
      }
    } catch (e) {
      print('Error updating match status: $e');
    }
  }

  /// Calculate similarity between two items
  MatchSimilarity _calculateSimilarity(LostFoundItem item1, LostFoundItem item2) {
    final factors = <String, double>{};
    double totalScore = 0.0;

    // Category match (high weight)
    if (item1.category == item2.category) {
      factors['category'] = 1.0;
      totalScore += 0.3; // 30% weight
    }

    // Color similarity (medium weight)
    final colorSimilarity = _calculateTextSimilarity(item1.color, item2.color);
    factors['color'] = colorSimilarity;
    totalScore += colorSimilarity * 0.25; // 25% weight

    // Description similarity (medium weight)
    final descriptionSimilarity = _calculateTextSimilarity(
      item1.description, 
      item2.description
    );
    factors['description'] = descriptionSimilarity;
    totalScore += descriptionSimilarity * 0.25; // 25% weight

    // Location similarity (medium weight)
    final locationSimilarity = _calculateTextSimilarity(
      item1.location, 
      item2.location
    );
    factors['location'] = locationSimilarity;
    totalScore += locationSimilarity * 0.2; // 20% weight

    return MatchSimilarity(
      score: totalScore, 
      factors: factors
    );
  }

  /// Calculate text similarity using simple word matching
  double _calculateTextSimilarity(String text1, String text2) {
    if (text1.isEmpty || text2.isEmpty) return 0.0;

    final words1 = text1.toLowerCase().split(RegExp(r'\W+'));
    final words2 = text2.toLowerCase().split(RegExp(r'\W+'));

    final set1 = words1.toSet();
    final set2 = words2.toSet();

    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    return union > 0 ? intersection / union : 0.0;
  }
}

/// Helper class for similarity calculation results
class MatchSimilarity {
  final double score;
  final Map<String, double> factors;

  MatchSimilarity({required this.score, required this.factors});
}