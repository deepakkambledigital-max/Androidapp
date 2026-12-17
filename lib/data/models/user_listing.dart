import 'property.dart';
import 'model_utils.dart';

abstract final class ListingStatus {
  static const pending = 'pending';
  static const needsInfo = 'needs_info';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const values = [pending, needsInfo, approved, rejected];

  static String label(String value) {
    switch (value) {
      case needsInfo:
        return 'Needs Information';
      case approved:
        return 'Approved';
      case rejected:
        return 'Rejected';
      default:
        return 'Pending Approval';
    }
  }
}

/// Firestore `user_listings/{listingId}` submitted by a customer.
class UserListing {
  const UserListing({
    required this.id,
    required this.userId,
    required this.ownerName,
    required this.verifiedMobileNumber,
    this.additionalContact = '',
    required this.propertyDetails,
    required this.images,
    this.status = ListingStatus.pending,
    this.rejectionReason = '',
    this.adminNotes = '',
    this.createdAt,
    this.updatedAt,
    this.reviewedAt,
    this.reviewedBy = '',
    this.approvedPropertyId = '',
  });

  final String id;
  final String userId;
  final String ownerName;
  final String verifiedMobileNumber;
  final String additionalContact;
  final Property propertyDetails;
  final List<String> images;
  final String status; // pending / needs_info / approved / rejected
  final String rejectionReason;
  final String adminNotes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? reviewedAt;
  final String reviewedBy;
  final String approvedPropertyId;

  String get statusLabel => ListingStatus.label(status);
  bool get isPending => status == ListingStatus.pending;
  bool get isApproved => status == ListingStatus.approved;
  bool get needsInfo => status == ListingStatus.needsInfo;
  bool get isRejected => status == ListingStatus.rejected;

  String get displayId {
    final raw = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (raw.isEmpty) return 'LISTING';
    return 'UL${raw.length > 8 ? raw.substring(raw.length - 8) : raw}';
  }

  factory UserListing.fromDoc(String id, Map<String, dynamic> data) {
    final details = asMap(data['propertyDetails']);
    return UserListing(
      id: id,
      userId: asString(data['userId']),
      ownerName: asString(data['ownerName']),
      verifiedMobileNumber: asString(data['verifiedMobileNumber']),
      additionalContact: asString(data['additionalContact']),
      propertyDetails: Property.fromMap(details),
      images: asStringList(data['images']),
      status: asString(data['status'], fallback: ListingStatus.pending),
      rejectionReason: asString(data['rejectionReason']),
      adminNotes: asString(data['adminNotes']),
      createdAt: asDate(data['createdAt']),
      updatedAt: asDate(data['updatedAt']),
      reviewedAt: asDate(data['reviewedAt']),
      reviewedBy: asString(data['reviewedBy']),
      approvedPropertyId: asString(data['approvedPropertyId']),
    );
  }

  /// Customer-side create payload. Internal review fields are never client-writable.
  Map<String, dynamic> toCreateMap() => {
        'listingId': id,
        'userId': userId,
        'ownerName': ownerName,
        'verifiedMobileNumber': verifiedMobileNumber,
        'additionalContact': additionalContact,
        'propertyDetails': propertyDetails.toMap(includeId: false),
        'images': images,
        'status': ListingStatus.pending,
      };
}
