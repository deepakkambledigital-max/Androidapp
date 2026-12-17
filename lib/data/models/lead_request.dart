/// Form data for a redevelopment proposal request.
class RedevelopmentRequest {
  const RedevelopmentRequest({
    required this.societyName,
    required this.location,
    required this.fullAddress,
    required this.totalFlats,
    required this.plotArea,
    this.buildingAge,
    required this.numberOfBuildings,
    required this.contactName,
    required this.mobile,
    this.additionalRequirements = '',
  });

  final String societyName;
  final String location;
  final String fullAddress;
  final int totalFlats;
  final int plotArea;
  final int? buildingAge;
  final int numberOfBuildings;
  final String contactName;
  final String mobile;
  final String additionalRequirements;

  Map<String, dynamic> toDetailsMap() => {
        'societyName': societyName,
        'location': location,
        'fullAddress': fullAddress,
        'totalFlats': totalFlats,
        'plotArea': plotArea,
        'buildingAge': buildingAge,
        'numberOfBuildings': numberOfBuildings,
        'contactName': contactName,
        'verifiedMobileNumber': mobile,
        'additionalRequirements': additionalRequirements,
      };
}

/// Form data for a joint-venture proposal request.
class JointVentureRequest {
  const JointVentureRequest({
    required this.plotLocation,
    required this.fullAddress,
    required this.plotArea,
    required this.roadWidth,
    required this.landType,
    required this.ownershipStatus,
    required this.existingStructures,
    required this.contactName,
    required this.mobile,
    this.additionalInformation = '',
  });

  final String plotLocation;
  final String fullAddress;
  final int plotArea;
  final String roadWidth;
  final String landType;
  final String ownershipStatus;
  final String existingStructures;
  final String contactName;
  final String mobile;
  final String additionalInformation;

  Map<String, dynamic> toDetailsMap() => {
        'plotLocation': plotLocation,
        'fullAddress': fullAddress,
        'plotArea': plotArea,
        'roadWidth': roadWidth,
        'landType': landType,
        'ownershipStatus': ownershipStatus,
        'existingStructures': existingStructures,
        'contactName': contactName,
        'verifiedMobileNumber': mobile,
        'additionalInformation': additionalInformation,
      };
}
