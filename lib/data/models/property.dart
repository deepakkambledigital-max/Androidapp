import '../../core/utils/formatters.dart';
import 'model_utils.dart';

abstract final class TransactionType {
  static const buy = 'buy';
  static const rent = 'rent';
  static const values = [buy, rent];
  static String label(String value) => value == rent ? 'Rent' : 'Buy';
}

abstract final class PropertyCategory {
  static const residential = 'residential';
  static const commercial = 'commercial';
  static const plot = 'plot';
  static const values = [residential, commercial, plot];
  static String label(String value) {
    switch (value) {
      case commercial:
        return 'Commercial';
      case plot:
        return 'Plot & Land';
      default:
        return 'Residential';
    }
  }
}

abstract final class PropertyType {
  static const flat = 'flat';
  static const bungalow = 'bungalow';
  static const shop = 'shop';
  static const office = 'office';
  static const warehouse = 'warehouse';
  static const plot = 'plot';
  static const values = [flat, bungalow, shop, office, warehouse, plot];

  static const Map<String, List<String>> byCategory = {
    PropertyCategory.residential: [flat, bungalow],
    PropertyCategory.commercial: [shop, office, warehouse],
    PropertyCategory.plot: [plot],
  };

  static List<String> forCategory(String category) =>
      byCategory[category] ?? const [flat];

  static String label(String value) {
    switch (value) {
      case flat:
        return 'Flat / Apartment';
      case bungalow:
        return 'Bungalow / Villa';
      case shop:
        return 'Shop';
      case office:
        return 'Office Space';
      case warehouse:
        return 'Warehouse';
      case plot:
        return 'Plot / Land';
      default:
        return 'Property';
    }
  }

  static String shortLabel(String value) {
    switch (value) {
      case flat:
        return 'Flat';
      case bungalow:
        return 'Bungalow';
      case shop:
        return 'Shop';
      case office:
        return 'Office';
      case warehouse:
        return 'Warehouse';
      case plot:
        return 'Plot';
      default:
        return 'Property';
    }
  }
}

abstract final class Furnishing {
  static const unfurnished = 'unfurnished';
  static const semiFurnished = 'semi_furnished';
  static const furnished = 'furnished';
  static const values = [unfurnished, semiFurnished, furnished];
  static String label(String value) {
    switch (value) {
      case semiFurnished:
        return 'Semi Furnished';
      case furnished:
        return 'Furnished';
      default:
        return 'Unfurnished';
    }
  }
}

abstract final class Parking {
  static const none = 'none';
  static const open = 'open';
  static const covered = 'covered';
  static const both = 'covered_and_open';
  static const values = [none, open, covered, both];
  static String label(String value) {
    switch (value) {
      case open:
        return 'Open Parking';
      case covered:
        return 'Covered Parking';
      case both:
        return 'Covered + Open';
      default:
        return 'No Parking';
    }
  }
}

abstract final class PossessionStatus {
  static const ready = 'ready';
  static const underConstruction = 'under_construction';
  static const values = [ready, underConstruction];
  static String label(String value) =>
      value == underConstruction ? 'Under Construction' : 'Ready Possession';
}

abstract final class VerificationStatus {
  static const ownerSubmitted = 'owner_submitted';
  static const agentVerified = 'agent_verified';
  static const documentsReviewed = 'documents_reviewed';
  static const reraRegistered = 'rera_registered';
  static const values = [ownerSubmitted, agentVerified, documentsReviewed, reraRegistered];

  static String label(String value) {
    switch (value) {
      case agentVerified:
        return 'Agent Verified';
      case documentsReviewed:
        return 'Documents Reviewed';
      case reraRegistered:
        return 'MahaRERA Registered';
      default:
        return 'Owner Submitted';
    }
  }

  /// A public trust badge is shown only for recorded verification states.
  /// Owner-submitted listings never get a verification tick.
  static bool isVerified(String value) => value != ownerSubmitted && values.contains(value);
}

abstract final class AvailabilityStatus {
  static const available = 'available';
  static const underOffer = 'under_offer';
  static const sold = 'sold';
  static const rented = 'rented';
  static const inactive = 'inactive';
  static const values = [available, underOffer, sold, rented, inactive];

  static String label(String value) {
    switch (value) {
      case underOffer:
        return 'Under Offer';
      case sold:
        return 'Sold';
      case rented:
        return 'Rented Out';
      case inactive:
        return 'Inactive';
      default:
        return 'Available';
    }
  }
}

/// Firestore `properties/{propertyId}` document.
class Property {
  const Property({
    required this.id,
    required this.title,
    required this.description,
    required this.propertyType,
    required this.category,
    required this.transactionType,
    required this.price,
    required this.location,
    required this.region,
    required this.address,
    this.latitude,
    this.longitude,
    this.bhk = 0,
    required this.carpetArea,
    this.builtUpArea,
    this.floor,
    this.totalFloors,
    this.facing = '',
    this.furnishing = Furnishing.unfurnished,
    this.parking = Parking.none,
    this.amenities = const [],
    this.possessionStatus = PossessionStatus.ready,
    this.projectName = '',
    this.images = const [],
    this.mahaReraNumber = '',
    this.verificationStatus = VerificationStatus.ownerSubmitted,
    this.isFeatured = false,
    this.availabilityStatus = AvailabilityStatus.available,
    this.createdAt,
    this.updatedAt,
    this.createdBy = '',
    this.ownerId = '',
    this.sourceListingId = '',
  });

  final String id;
  final String title;
  final String description;
  final String propertyType; // flat/bungalow/shop/office/warehouse/plot
  final String category; // residential/commercial/plot
  final String transactionType; // buy/rent
  final int price; // total price for buy, monthly rent for rent
  final String location; // locality
  final String region; // PCMC/PMC
  final String address;
  final double? latitude;
  final double? longitude;
  final int bhk; // 0 = not applicable
  final int carpetArea;
  final int? builtUpArea;
  final int? floor;
  final int? totalFloors;
  final String facing;
  final String furnishing;
  final String parking;
  final List<String> amenities;
  final String possessionStatus;
  final String projectName;
  final List<String> images;
  final String mahaReraNumber;
  final String verificationStatus;
  final bool isFeatured;
  final String availabilityStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String createdBy;
  final String ownerId;
  final String sourceListingId;

  bool get isRent => transactionType == TransactionType.rent;
  bool get isVerified => VerificationStatus.isVerified(verificationStatus);
  bool get isAvailable => availabilityStatus == AvailabilityStatus.available;
  bool get hasCoordinates => latitude != null && longitude != null;
  bool get hasParking => parking.isNotEmpty && parking != Parking.none;
  bool get hasRera => mahaReraNumber.trim().isNotEmpty;

  String get bhkLabel => bhk > 0 ? '$bhk BHK' : '';

  String get primaryImage => images.isNotEmpty ? images.first : '';

  String get displayLocation => region.isEmpty ? '$location, Pune' : '$location, $region, Pune';

  String get priceLabel => isRent ? '${formatINR(price)}/month' : formatINR(price);

  String get categoryLabel => PropertyCategory.label(category);

  String get typeLabel => PropertyType.shortLabel(propertyType);

  /// Short human-friendly ID shown to customers/admin.
  String get displayId {
    final raw = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (raw.isEmpty) return 'RP';
    return 'RP${raw.length > 6 ? raw.substring(raw.length - 6) : raw}';
  }

  factory Property.fromDoc(String id, Map<String, dynamic> data) => Property.fromMap(data, id: id);

  factory Property.fromMap(Map<String, dynamic> map, {String id = ''}) {
    return Property(
      id: id.isNotEmpty ? id : asString(map['propertyId']),
      title: asString(map['title']),
      description: asString(map['description']),
      propertyType: asString(map['propertyType'], fallback: PropertyType.flat),
      category: asString(map['category'], fallback: PropertyCategory.residential),
      transactionType: asString(map['transactionType'], fallback: TransactionType.buy),
      price: asInt(map['price']),
      location: asString(map['location']),
      region: asString(map['region']),
      address: asString(map['address']),
      latitude: asDoubleOrNull(map['latitude']),
      longitude: asDoubleOrNull(map['longitude']),
      bhk: asInt(map['bhk']),
      carpetArea: asInt(map['carpetArea']),
      builtUpArea: asIntOrNull(map['builtUpArea']),
      floor: asIntOrNull(map['floor']),
      totalFloors: asIntOrNull(map['totalFloors']),
      facing: asString(map['facing']),
      furnishing: asString(map['furnishing'], fallback: Furnishing.unfurnished),
      parking: asString(map['parking'], fallback: Parking.none),
      amenities: asStringList(map['amenities']),
      possessionStatus: asString(map['possessionStatus'], fallback: PossessionStatus.ready),
      projectName: asString(map['projectName']),
      images: asStringList(map['images']),
      mahaReraNumber: asString(map['mahaReraNumber']),
      verificationStatus: asString(map['verificationStatus'], fallback: VerificationStatus.ownerSubmitted),
      isFeatured: asBool(map['isFeatured']),
      availabilityStatus: asString(map['availabilityStatus'], fallback: AvailabilityStatus.available),
      createdAt: asDate(map['createdAt']),
      updatedAt: asDate(map['updatedAt']),
      createdBy: asString(map['createdBy']),
      ownerId: asString(map['ownerId']),
      sourceListingId: asString(map['sourceListingId']),
    );
  }

  /// Used for both Firestore writes and the nested user_listings.propertyDetails.
  Map<String, dynamic> toMap({bool includeId = true}) => {
        if (includeId) 'propertyId': id,
        'title': title,
        'description': description,
        'propertyType': propertyType,
        'category': category,
        'transactionType': transactionType,
        'price': price,
        'location': location,
        'region': region,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'bhk': bhk,
        'carpetArea': carpetArea,
        'builtUpArea': builtUpArea,
        'floor': floor,
        'totalFloors': totalFloors,
        'facing': facing,
        'furnishing': furnishing,
        'parking': parking,
        'amenities': amenities,
        'possessionStatus': possessionStatus,
        'projectName': projectName,
        'images': images,
        'mahaReraNumber': mahaReraNumber,
        'verificationStatus': verificationStatus,
        'isFeatured': isFeatured,
        'availabilityStatus': availabilityStatus,
        'createdBy': createdBy,
        'ownerId': ownerId,
        'sourceListingId': sourceListingId,
      };

  Property copyWith({
    String? id,
    String? title,
    String? description,
    String? propertyType,
    String? category,
    String? transactionType,
    int? price,
    String? location,
    String? region,
    String? address,
    double? latitude,
    double? longitude,
    int? bhk,
    int? carpetArea,
    int? builtUpArea,
    int? floor,
    int? totalFloors,
    String? facing,
    String? furnishing,
    String? parking,
    List<String>? amenities,
    String? possessionStatus,
    String? projectName,
    List<String>? images,
    String? mahaReraNumber,
    String? verificationStatus,
    bool? isFeatured,
    String? availabilityStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? ownerId,
    String? sourceListingId,
  }) {
    return Property(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      propertyType: propertyType ?? this.propertyType,
      category: category ?? this.category,
      transactionType: transactionType ?? this.transactionType,
      price: price ?? this.price,
      location: location ?? this.location,
      region: region ?? this.region,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      bhk: bhk ?? this.bhk,
      carpetArea: carpetArea ?? this.carpetArea,
      builtUpArea: builtUpArea ?? this.builtUpArea,
      floor: floor ?? this.floor,
      totalFloors: totalFloors ?? this.totalFloors,
      facing: facing ?? this.facing,
      furnishing: furnishing ?? this.furnishing,
      parking: parking ?? this.parking,
      amenities: amenities ?? this.amenities,
      possessionStatus: possessionStatus ?? this.possessionStatus,
      projectName: projectName ?? this.projectName,
      images: images ?? this.images,
      mahaReraNumber: mahaReraNumber ?? this.mahaReraNumber,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      isFeatured: isFeatured ?? this.isFeatured,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      ownerId: ownerId ?? this.ownerId,
      sourceListingId: sourceListingId ?? this.sourceListingId,
    );
  }
}
