import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/utils/lead_csv.dart';
import 'package:rohit_property/data/models/lead.dart';

void main() {
  group('csvField', () {
    test('quotes fields with commas, quotes and newlines', () {
      expect(csvField('Hello, Rohit'), '"Hello, Rohit"');
      expect(csvField('He said "Hi"'), '"He said ""Hi"""');
      expect(csvField('Line 1\nLine 2'), '"Line 1\nLine 2"');
      expect(csvField(null), '');
      expect(csvField('Plain'), 'Plain');
    });

    test('neutralises spreadsheet formula injection', () {
      expect(csvField('=SUM(A1:A2)'), "'=SUM(A1:A2)");
      expect(csvField('+91 98765 43210'), "'+91 98765 43210");
      expect(csvField('-1'), "'-1");
      expect(csvField('@cmd'), "'@cmd");
    });
  });

  test('buildLeadsCsv has header and escaped rows', () {
    const lead = Lead(
      id: 'lead_abcdef123456',
      userId: 'u1',
      name: 'Rahul, Sharma',
      verifiedMobileNumber: '+919876543210',
      leadType: LeadType.buyProperty,
      propertyTitle: '3 BHK Flat in Wakad',
      location: 'Wakad, PCMC, Pune',
      message: '=HYPERLINK("bad")',
      status: LeadStatus.contacted,
      adminNotes: 'Called "today"',
      whatsappHandoffInitiated: true,
    );
    final csv = buildLeadsCsv([lead]);
    final lines = csv.split('\r\n');
    expect(lines.length, 2);
    expect(lines.first, startsWith('Lead ID,Name,Verified Mobile,Type,Interested Property,Location,Status,Admin Notes,WhatsApp Handoff,Created At,Updated At'));
    expect(lines[1], contains(lead.displayId));
    expect(lines[1], contains('"Rahul, Sharma"'));
    expect(lines[1], contains("'+919876543210"));
    expect(lines[1], contains('"Called ""today"""'));
    expect(lines[1], contains('Yes'));
    expect(lines[1], contains('Contacted'));
  });
}
