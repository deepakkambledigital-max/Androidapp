import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/constants/app_constants.dart';
import 'package:rohit_property/core/utils/whatsapp_messages.dart';
import 'package:rohit_property/data/models/app_config.dart';
import 'package:rohit_property/data/models/lead_request.dart';
import 'package:rohit_property/data/models/property.dart';
import 'package:rohit_property/data/models/support_models.dart';
import 'package:rohit_property/data/models/user_listing.dart';

void main() {
  const ownerNumber = AppConstants.ownerWhatsAppNumber; // 918390439957
  const ownerE164 = AppConstants.ownerPhoneE164; // +918390439957

  const user = AppUser(uid: 'u1', name: 'Rahul Sharma', phoneNumber: '+919876543210', phoneVerified: true);

  const property = Property(
    id: 'property_abc123',
    title: '3 BHK Flat in Wakad',
    description: 'Spacious flat near Datta Mandir Road.',
    propertyType: PropertyType.flat,
    category: PropertyCategory.residential,
    transactionType: TransactionType.buy,
    price: 8500000,
    location: 'Wakad',
    region: 'PCMC',
    address: 'Datta Mandir Road, Wakad, Pune',
    bhk: 3,
    carpetArea: 1150,
  );

  group('click to chat links', () {
    test('wa.me URL is encoded correctly', () {
      final uri = WhatsAppMessages.clickToChat(ownerNumber, 'Hello Rohit & team');
      expect(uri.toString(), 'https://wa.me/918390439957?text=Hello%20Rohit%20%26%20team');
    });

    test('app deep link targets owner WhatsApp number', () {
      final uri = WhatsAppMessages.appLink(ownerNumber, 'Hi');
      expect(uri.scheme, 'whatsapp');
      expect(uri.host, 'send');
      expect(uri.queryParameters['phone'], '918390439957');
      expect(uri.queryParameters['text'], 'Hi');
    });

    test('call link dials owner number', () {
      expect(WhatsAppMessages.callLink(ownerE164).toString(), 'tel:+918390439957');
    });
  });

  group('message builders', () {
    test('property enquiry has property and verified customer details', () {
      final message = WhatsAppMessages.propertyEnquiry(property, user);
      expect(message, contains('3 BHK Flat in Wakad'));
      expect(message, contains('Wakad, PCMC, Pune'));
      expect(message, contains(property.displayId));
      expect(message, contains('₹85,00,000'));
      expect(message, contains('Rahul Sharma'));
      expect(message, contains('+919876543210'));
    });

    test('redevelopment message includes lead id and society details', () {
      const request = RedevelopmentRequest(
        societyName: 'Shree Ganesh CHS',
        location: 'Wakad',
        fullAddress: 'Lane 5, Wakad, Pune',
        totalFlats: 24,
        plotArea: 12000,
        buildingAge: 35,
        numberOfBuildings: 2,
        contactName: 'Rahul Sharma',
        mobile: '+919876543210',
      );
      final message = WhatsAppMessages.redevelopment(request, user, 'lead_123');
      expect(message, contains('Lead ID: lead_123'));
      expect(message, contains('Society Name: Shree Ganesh CHS'));
      expect(message, contains('24'));
      expect(message, contains('Contact Person: Rahul Sharma'));
    });

    test('joint venture message includes land details', () {
      const request = JointVentureRequest(
        plotLocation: 'Ravet',
        fullAddress: 'Survey 12, Ravet, Pune',
        plotArea: 20000,
        roadWidth: '40–60 ft',
        landType: 'Residential (NA)',
        ownershipStatus: 'Single Owner',
        existingStructures: 'Vacant Land',
        contactName: 'Rahul Sharma',
        mobile: '+919876543210',
      );
      final message = WhatsAppMessages.jointVenture(request, user, 'lead_456');
      expect(message, contains('Lead ID: lead_456'));
      expect(message, contains('Plot Area: 20000 sq.ft.'));
      expect(message, contains('Residential (NA)'));
    });

    test('listing message includes listing id and price', () {
      const listing = UserListing(
        id: 'listing_xyz',
        userId: 'u1',
        ownerName: 'Rahul Sharma',
        verifiedMobileNumber: '+919876543210',
        propertyDetails: property,
        images: [],
      );
      final message = WhatsAppMessages.listingSubmission(listing, user);
      expect(message, contains('Listing ID: ${listing.displayId}'));
      expect(message, contains('3 BHK Flat in Wakad'));
      expect(message, contains('₹85,00,000'));
    });

    test('share property text never exposes contact numbers', () {
      const config = AppConfig(playStoreUrl: 'https://play.google.com/store/apps/details?id=com.rohitproperty.pcmcpmc');
      final text = WhatsAppMessages.shareProperty(property, config);
      expect(text, contains('3 BHK Flat in Wakad'));
      expect(text, contains(property.displayId));
      expect(text, contains('https://play.google.com/store/apps/details?id=com.rohitproperty.pcmcpmc'));
      expect(text, isNot(contains('8390439957')));
      expect(text, isNot(contains('918390439957')));
      expect(text, isNot(contains('+91')));
      expect(RegExp(r'\d{10}').hasMatch(text), isFalse);
    });

    test('general enquiry includes customer details', () {
      final message = WhatsAppMessages.generalEnquiry('Rahul Sharma', '+919876543210', 'Need help');
      expect(message, contains('Need help'));
      expect(message, contains('Rahul Sharma'));
    });
  });
}
