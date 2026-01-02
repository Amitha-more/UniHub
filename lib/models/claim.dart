import 'package:cloud_firestore/cloud_firestore.dart';

enum ClaimStatus { pending, approved, rejected, resolved }

class Claim {
  final String id;
  final String lostItemId;
  final String foundItemId;
  final String claimerId; // User who lost the item
  final String finderId; // User who found the item
  final String claimerEmail;
  final String finderEmail;
  final String claimerName;
  final String finderName;
  final String? claimMessage; // Message from claimer
  final String? finderMessage; // Contact/pickup info from finder
  final ClaimStatus status;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final DateTime? resolvedAt;

  const Claim({
    required this.id,
    required this.lostItemId,
    required this.foundItemId,
    required this.claimerId,
    required this.finderId,
    required this.claimerEmail,
    required this.finderEmail,
    required this.claimerName,
    required this.finderName,
    this.claimMessage,
    this.finderMessage,
    this.status = ClaimStatus.pending,
    required this.createdAt,
    this.respondedAt,
    this.resolvedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lostItemId': lostItemId,
      'foundItemId': foundItemId,
      'claimerId': claimerId,
      'finderId': finderId,
      'claimerEmail': claimerEmail,
      'finderEmail': finderEmail,
      'claimerName': claimerName,
      'finderName': finderName,
      'claimMessage': claimMessage,
      'finderMessage': finderMessage,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'respondedAt': respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  factory Claim.fromJson(Map<String, dynamic> json) {
    return Claim(
      id: json['id'] ?? '',
      lostItemId: json['lostItemId'] ?? '',
      foundItemId: json['foundItemId'] ?? '',
      claimerId: json['claimerId'] ?? '',
      finderId: json['finderId'] ?? '',
      claimerEmail: json['claimerEmail'] ?? '',
      finderEmail: json['finderEmail'] ?? '',
      claimerName: json['claimerName'] ?? '',
      finderName: json['finderName'] ?? '',
      claimMessage: json['claimMessage'],
      finderMessage: json['finderMessage'],
      status: ClaimStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ClaimStatus.pending,
      ),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      respondedAt: json['respondedAt'] != null 
        ? (json['respondedAt'] as Timestamp).toDate() 
        : null,
      resolvedAt: json['resolvedAt'] != null 
        ? (json['resolvedAt'] as Timestamp).toDate() 
        : null,
    );
  }

  Claim copyWith({
    String? id,
    String? lostItemId,
    String? foundItemId,
    String? claimerId,
    String? finderId,
    String? claimerEmail,
    String? finderEmail,
    String? claimerName,
    String? finderName,
    String? claimMessage,
    String? finderMessage,
    ClaimStatus? status,
    DateTime? createdAt,
    DateTime? respondedAt,
    DateTime? resolvedAt,
  }) {
    return Claim(
      id: id ?? this.id,
      lostItemId: lostItemId ?? this.lostItemId,
      foundItemId: foundItemId ?? this.foundItemId,
      claimerId: claimerId ?? this.claimerId,
      finderId: finderId ?? this.finderId,
      claimerEmail: claimerEmail ?? this.claimerEmail,
      finderEmail: finderEmail ?? this.finderEmail,
      claimerName: claimerName ?? this.claimerName,
      finderName: finderName ?? this.finderName,
      claimMessage: claimMessage ?? this.claimMessage,
      finderMessage: finderMessage ?? this.finderMessage,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      respondedAt: respondedAt ?? this.respondedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  String get statusDisplayName {
    switch (status) {
      case ClaimStatus.pending:
        return 'Pending';
      case ClaimStatus.approved:
        return 'Approved';
      case ClaimStatus.rejected:
        return 'Rejected';
      case ClaimStatus.resolved:
        return 'Resolved';
    }
  }

  bool get isPending => status == ClaimStatus.pending;
  bool get isApproved => status == ClaimStatus.approved;
  bool get isRejected => status == ClaimStatus.rejected;
  bool get isResolved => status == ClaimStatus.resolved;
  bool get isActive => isPending || isApproved;
}