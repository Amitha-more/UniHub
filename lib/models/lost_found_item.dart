import 'package:cloud_firestore/cloud_firestore.dart';

enum ItemType { lost, found }
enum ItemCategory { 
  electronics, 
  clothing, 
  accessories, 
  books, 
  keys, 
  documents, 
  sports, 
  jewelry, 
  bags, 
  other 
}

enum ItemStatus { active, claimed, resolved, expired }

class LostFoundItem {
  final String id;
  final String itemName;
  final ItemCategory category;
  final ItemType type; // lost or found
  final String color;
  final String description;
  final String location;
  final DateTime dateTime;
  final String? imageUrl;
  final String userId;
  final String userEmail;
  final String userName;
  final ItemStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final List<String> tags; // For better matching

  const LostFoundItem({
    required this.id,
    required this.itemName,
    required this.category,
    required this.type,
    required this.color,
    required this.description,
    required this.location,
    required this.dateTime,
    this.imageUrl,
    required this.userId,
    required this.userEmail,
    required this.userName,
    this.status = ItemStatus.active,
    required this.createdAt,
    this.resolvedAt,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'itemName': itemName,
      'category': category.name,
      'type': type.name,
      'color': color,
      'description': description,
      'location': location,
      'dateTime': Timestamp.fromDate(dateTime),
      'imageUrl': imageUrl,
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'tags': tags,
    };
  }

  factory LostFoundItem.fromJson(Map<String, dynamic> json) {
    return LostFoundItem(
      id: json['id'] ?? '',
      itemName: json['itemName'] ?? '',
      category: ItemCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => ItemCategory.other,
      ),
      type: ItemType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ItemType.lost,
      ),
      color: json['color'] ?? '',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      dateTime: (json['dateTime'] as Timestamp).toDate(),
      imageUrl: json['imageUrl'],
      userId: json['userId'] ?? '',
      userEmail: json['userEmail'] ?? '',
      userName: json['userName'] ?? '',
      status: ItemStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ItemStatus.active,
      ),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      resolvedAt: json['resolvedAt'] != null 
        ? (json['resolvedAt'] as Timestamp).toDate() 
        : null,
      tags: List<String>.from(json['tags'] ?? []),
    );
  }

  LostFoundItem copyWith({
    String? id,
    String? itemName,
    ItemCategory? category,
    ItemType? type,
    String? color,
    String? description,
    String? location,
    DateTime? dateTime,
    String? imageUrl,
    String? userId,
    String? userEmail,
    String? userName,
    ItemStatus? status,
    DateTime? createdAt,
    DateTime? resolvedAt,
    List<String>? tags,
  }) {
    return LostFoundItem(
      id: id ?? this.id,
      itemName: itemName ?? this.itemName,
      category: category ?? this.category,
      type: type ?? this.type,
      color: color ?? this.color,
      description: description ?? this.description,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      imageUrl: imageUrl ?? this.imageUrl,
      userId: userId ?? this.userId,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      tags: tags ?? this.tags,
    );
  }

  String get categoryDisplayName {
    switch (category) {
      case ItemCategory.electronics:
        return 'Electronics';
      case ItemCategory.clothing:
        return 'Clothing';
      case ItemCategory.accessories:
        return 'Accessories';
      case ItemCategory.books:
        return 'Books';
      case ItemCategory.keys:
        return 'Keys';
      case ItemCategory.documents:
        return 'Documents';
      case ItemCategory.sports:
        return 'Sports Equipment';
      case ItemCategory.jewelry:
        return 'Jewelry';
      case ItemCategory.bags:
        return 'Bags';
      case ItemCategory.other:
        return 'Other';
    }
  }

  String get statusDisplayName {
    switch (status) {
      case ItemStatus.active:
        return 'Active';
      case ItemStatus.claimed:
        return 'Claimed';
      case ItemStatus.resolved:
        return 'Resolved';
      case ItemStatus.expired:
        return 'Expired';
    }
  }

  String get typeDisplayName {
    return type == ItemType.lost ? 'Lost' : 'Found';
  }

  bool get isActive => status == ItemStatus.active;
  bool get isResolved => status == ItemStatus.resolved;
}