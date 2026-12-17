import '../../data/models/app_config.dart';
import '../../data/models/lead_request.dart';
import '../../data/models/property.dart';
import '../../data/models/support_models.dart';
import '../../data/models/user_listing.dart';

/// Builders for WhatsApp Click-to-Chat messages. Messages are prefilled only;
/// the customer always presses Send inside WhatsApp.
class WhatsAppMessages {
  WhatsAppMessages._();

  static String _digits(String number) => number.replaceAll(RegExp(r'[^0-9]'), '');

  /// Official Click-to-Chat URL with a URL-encoded message.
  static Uri clickToChat(String whatsappNumber, String message) {
    final number = _digits(whatsappNumber);
    return Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
  }

  /// App deep link used first on Android so we can detect if WhatsApp is installed.
  static Uri appLink(String whatsappNumber, String message) {
    final number = _digits(whatsappNumber);
    return Uri.parse('whatsapp://send?phone=$number&text=${Uri.encodeComponent(message)}');
  }

  static Uri callLink(String phone) => Uri(scheme: 'tel', path: phone.startsWith('+') ? phone : '+$phone');

  static String propertyEnquiry(Property p, AppUser user) {
    final lines = <String>[
      'Hello ${'Rohit'},',
      '',
      'I am interested in the following property:',
      '',
      'Property: ${p.title}',
      'Location: ${p.displayLocation}',
      'Property ID: ${p.displayId}',
      'Listed Price: ${p.priceLabel}',
      if (p.bhk > 0) 'Configuration: ${p.bhkLabel}',
      if (p.carpetArea > 0) 'Carpet Area: ${p.carpetArea} sq.ft.',
      '',
      'Customer Name: ${user.name}',
      'Verified Mobile: ${user.phoneNumber}',
      '',
      'Please contact me with more details.',
      '',
      'Thank you.',
    ];
    return lines.join('\n');
  }

  static String redevelopment(
    RedevelopmentRequest r,
    AppUser user,
    String leadId,
  ) {
    return [
      'Hello Rohit,',
      '',
      'I want a FREE redevelopment proposal for our society.',
      '',
      'Lead ID: $leadId',
      'Society Name: ${r.societyName}',
      'Location: ${r.location}',
      'Full Address: ${r.fullAddress}',
      'Total Flats: ${r.totalFlats}',
      'Plot Area: ${r.plotArea} sq.ft.',
      'Number of Buildings: ${r.numberOfBuildings}',
      if (r.buildingAge != null) 'Building Age: ${r.buildingAge} years',
      if (r.additionalRequirements.trim().isNotEmpty) 'Additional Requirements: ${r.additionalRequirements.trim()}',
      '',
      'Contact Person: ${user.name}',
      'Verified Mobile: ${user.phoneNumber}',
      '',
      'Please share the next steps.',
      '',
      'Thank you.',
    ].join('\n');
  }

  static String jointVenture(JointVentureRequest r, AppUser user, String leadId) {
    return [
      'Hello Rohit,',
      '',
      'I want to discuss a Joint Venture proposal for my land.',
      '',
      'Lead ID: $leadId',
      'Plot Location: ${r.plotLocation}',
      'Full Address: ${r.fullAddress}',
      'Plot Area: ${r.plotArea} sq.ft.',
      'Road Width: ${r.roadWidth}',
      'Land Type: ${r.landType}',
      'Ownership Status: ${r.ownershipStatus}',
      'Existing Structures: ${r.existingStructures}',
      if (r.additionalInformation.trim().isNotEmpty) 'Additional Information: ${r.additionalInformation.trim()}',
      '',
      'Owner Name: ${user.name}',
      'Verified Mobile: ${user.phoneNumber}',
      '',
      'Please contact me to evaluate the development potential.',
      '',
      'Thank you.',
    ].join('\n');
  }

  static String listingSubmission(UserListing listing, AppUser user) {
    final p = listing.propertyDetails;
    return [
      'Hello Rohit,',
      '',
      'I have submitted my property for FREE listing on the Rohit Properties app.',
      '',
      'Listing ID: ${listing.displayId}',
      'Property: ${p.title}',
      'Location: ${p.displayLocation}',
      'Type: ${PropertyType.label(p.propertyType)} | ${TransactionType.label(p.transactionType)}',
      'Price: ${p.priceLabel}',
      if (p.bhk > 0) 'Configuration: ${p.bhkLabel}',
      'Carpet Area: ${p.carpetArea} sq.ft.',
      if (p.mahaReraNumber.isNotEmpty) 'MahaRERA: ${p.mahaReraNumber}',
      '',
      'Owner Name: ${user.name}',
      'Verified Mobile: ${user.phoneNumber}',
      '',
      'Please review my listing for approval.',
      '',
      'Thank you.',
    ].join('\n');
  }

  static String shareProperty(Property p, AppConfig config) {
    final buffer = StringBuffer()
      ..writeln('*${p.title}*')
      ..writeln('${p.displayLocation}')
      ..writeln('💰 ${p.priceLabel}');
    if (p.bhk > 0) buffer.writeln('🛏 ${p.bhkLabel}  •  📐 ${p.carpetArea} sq.ft.');
    buffer
      ..writeln('Property ID: ${p.displayId}')
      ..writeln()
      ..writeln('Shared from Rohit Properties - PMC & PCMC');
    if (config.playStoreUrl.trim().isNotEmpty) {
      buffer.writeln(config.playStoreUrl.trim());
    }
    return buffer.toString().trim();
  }

  static String generalEnquiry(String name, String phone, String message) {
    return [
      'Hello Rohit,',
      '',
      'I have a general enquiry.',
      '',
      'Message: $message',
      '',
      'Name: $name',
      'Verified Mobile: $phone',
    ].join('\n');
  }
}
