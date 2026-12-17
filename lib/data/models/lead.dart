import 'model_utils.dart';

abstract final class LeadType {
  static const buyProperty = 'buy_property';
  static const rentProperty = 'rent_property';
  static const redevelopment = 'redevelopment';
  static const jointVenture = 'joint_venture';
  static const listProperty = 'list_property';
  static const general = 'general';
  static const values = [buyProperty, rentProperty, redevelopment, jointVenture, listProperty, general];

  static String label(String value) {
    switch (value) {
      case rentProperty:
        return 'Rent Property';
      case redevelopment:
        return 'Redevelopment';
      case jointVenture:
        return 'Joint Venture';
      case listProperty:
        return 'List Property';
      case general:
        return 'General Enquiry';
      default:
        return 'Buy Property';
    }
  }
}

abstract final class LeadStatus {
  static const fresh = 'new';
  static const contacted = 'contacted';
  static const followUp = 'follow_up';
  static const interested = 'interested';
  static const converted = 'converted';
  static const closed = 'closed';
  static const values = [fresh, contacted, followUp, interested, converted, closed];

  static String label(String value) {
    switch (value) {
      case contacted:
        return 'Contacted';
      case followUp:
        return 'Follow-up';
      case interested:
        return 'Interested';
      case converted:
        return 'Converted';
      case closed:
        return 'Closed';
      default:
        return 'New';
    }
  }
}

/// Firestore `leads/{leadId}`. Lead IDs are auto-generated document IDs.
class Lead {
  const Lead({
    required this.id,
    required this.userId,
    required this.name,
    required this.verifiedMobileNumber,
    required this.leadType,
    this.propertyId = '',
    this.propertyTitle = '',
    this.location = '',
    this.message = '',
    this.status = LeadStatus.fresh,
    this.adminNotes = '',
    this.whatsappHandoffInitiated = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String verifiedMobileNumber;
  final String leadType;
  final String propertyId;
  final String propertyTitle;
  final String location;
  final String message;
  final String status;
  final String adminNotes;
  final bool whatsappHandoffInitiated;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPropertyEnquiry =>
      leadType == LeadType.buyProperty || leadType == LeadType.rentProperty;

  String get displayId {
    final raw = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (raw.isEmpty) return 'LEAD';
    return 'LD${raw.length > 8 ? raw.substring(raw.length - 8) : raw}';
  }

  String get typeLabel => LeadType.label(leadType);
  String get statusLabel => LeadStatus.label(status);

  factory Lead.fromDoc(String id, Map<String, dynamic> data) {
    return Lead(
      id: id,
      userId: asString(data['userId']),
      name: asString(data['name']),
      verifiedMobileNumber: asString(data['verifiedMobileNumber']),
      leadType: asString(data['leadType'], fallback: LeadType.general),
      propertyId: asString(data['propertyId']),
      propertyTitle: asString(data['propertyTitle']),
      location: asString(data['location']),
      message: asString(data['message']),
      status: asString(data['status'], fallback: LeadStatus.fresh),
      adminNotes: asString(data['adminNotes']),
      whatsappHandoffInitiated: asBool(data['whatsappHandoffInitiated']),
      createdAt: asDate(data['createdAt']),
      updatedAt: asDate(data['updatedAt']),
    );
  }

  /// Used when creating a lead. The repository adds server timestamps.
  Map<String, dynamic> toCreateMap() => {
        'leadId': id,
        'userId': userId,
        'name': name,
        'verifiedMobileNumber': verifiedMobileNumber,
        'leadType': leadType,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'location': location,
        'message': message,
        'status': status,
        'adminNotes': adminNotes,
        'whatsappHandoffInitiated': whatsappHandoffInitiated,
      };

  Lead copyWith({String? status, String? adminNotes, bool? whatsappHandoffInitiated}) {
    return Lead(
      id: id,
      userId: userId,
      name: name,
      verifiedMobileNumber: verifiedMobileNumber,
      leadType: leadType,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      location: location,
      message: message,
      status: status ?? this.status,
      adminNotes: adminNotes ?? this.adminNotes,
      whatsappHandoffInitiated: whatsappHandoffInitiated ?? this.whatsappHandoffInitiated,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
