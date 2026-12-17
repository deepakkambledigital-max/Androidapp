import 'model_utils.dart';
import 'property.dart';

/// Firestore `users/{uid}`.
class AppUser {
  const AppUser({
    required this.uid,
    this.name = '',
    this.phoneNumber = '',
    this.phoneVerified = false,
    this.profileImage = '',
    this.createdAt,
    this.updatedAt,
    this.lastLoginAt,
  });

  final String uid;
  final String name;
  final String phoneNumber;
  final bool phoneVerified;
  final String profileImage;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLoginAt;

  factory AppUser.fromDoc(String uid, Map<String, dynamic> data) => AppUser(
        uid: uid,
        name: asString(data['name']),
        phoneNumber: asString(data['phoneNumber']),
        phoneVerified: asBool(data['phoneVerified']),
        profileImage: asString(data['profileImage']),
        createdAt: asDate(data['createdAt']),
        updatedAt: asDate(data['updatedAt']),
        lastLoginAt: asDate(data['lastLoginAt']),
      );

  AppUser copyWith({String? name, String? phoneNumber, String? profileImage}) => AppUser(
        uid: uid,
        name: name ?? this.name,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        phoneVerified: phoneVerified,
        profileImage: profileImage ?? this.profileImage,
        createdAt: createdAt,
        updatedAt: updatedAt,
        lastLoginAt: lastLoginAt,
      );
}

/// Firestore `users/{uid}/favorites/{propertyId}` snapshot for quick offline display.
class FavoriteProperty {
  const FavoriteProperty({
    required this.propertyId,
    required this.title,
    required this.price,
    required this.location,
    required this.image,
    required this.transactionType,
    this.addedAt,
  });

  final String propertyId;
  final String title;
  final int price;
  final String location;
  final String image;
  final String transactionType;
  final DateTime? addedAt;

  factory FavoriteProperty.fromDoc(String id, Map<String, dynamic> data) => FavoriteProperty(
        propertyId: id,
        title: asString(data['title']),
        price: asInt(data['price']),
        location: asString(data['location']),
        image: asString(data['image']),
        transactionType: asString(data['transactionType'], fallback: TransactionType.buy),
        addedAt: asDate(data['addedAt']),
      );

  factory FavoriteProperty.fromProperty(Property p) => FavoriteProperty(
        propertyId: p.id,
        title: p.title,
        price: p.price,
        location: p.displayLocation,
        image: p.primaryImage,
        transactionType: p.transactionType,
      );

  Map<String, dynamic> toMap() => {
        'propertyId': propertyId,
        'title': title,
        'price': price,
        'location': location,
        'image': image,
        'transactionType': transactionType,
      };
}

/// State for paginated property lists.
class PagedProperties {
  const PagedProperties({
    this.items = const [],
    this.hasMore = true,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Property> items;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreError;

  PagedProperties copyWith({
    List<Property>? items,
    bool? hasMore,
    bool? isLoadingMore,
    String? loadMoreError,
    bool clearError = false,
  }) =>
      PagedProperties(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        loadMoreError: clearError ? null : (loadMoreError ?? this.loadMoreError),
      );
}

/// Dashboard counters fetched with Firestore count aggregations.
class AdminStats {
  const AdminStats({
    this.activeProperties = 0,
    this.pendingListings = 0,
    this.approvedListings = 0,
    this.rejectedListings = 0,
    this.totalEnquiries = 0,
    this.redevelopmentLeads = 0,
    this.jointVentureLeads = 0,
    this.newLeadsToday = 0,
  });

  final int activeProperties;
  final int pendingListings;
  final int approvedListings;
  final int rejectedListings;
  final int totalEnquiries;
  final int redevelopmentLeads;
  final int jointVentureLeads;
  final int newLeadsToday;
}

/// FCM registration document (`fcm_registrations/{fid}`).
class FcmRegistration {
  const FcmRegistration({
    required this.installationId,
    this.userId = '',
    this.platform = 'android',
    this.appVersion = '',
  });

  final String installationId;
  final String userId;
  final String platform;
  final String appVersion;

  Map<String, dynamic> toMap() => {
        'installationId': installationId,
        'userId': userId,
        'platform': platform,
        'appVersion': appVersion,
      };
}
