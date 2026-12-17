import '../../data/models/lead.dart';
import 'formatters.dart';

/// Escapes one CSV field according to RFC 4180 and neutralises formula injection
/// so exported lead data cannot execute inside spreadsheet apps.
String csvField(dynamic value) {
  var text = value == null ? '' : value.toString();
  if (text.isNotEmpty && '=+-@\t\r'.contains(text[0])) {
    text = "'$text";
  }
  if (text.contains(',') || text.contains('"') || text.contains('\n') || text.contains('\r')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

/// Lead export CSV. Only admins can read the leads collection, and the file is
/// created locally on the admin's device and shared via the Android share sheet.
String buildLeadsCsv(List<Lead> leads) {
  final rows = <String>[
    ['Lead ID', 'Name', 'Verified Mobile', 'Type', 'Interested Property', 'Location', 'Status', 'Admin Notes', 'WhatsApp Handoff', 'Created At', 'Updated At']
        .map(csvField)
        .join(','),
  ];
  for (final l in leads) {
    rows.add([
      l.displayId,
      l.name,
      l.verifiedMobileNumber,
      l.typeLabel,
      l.propertyTitle,
      l.location,
      l.statusLabel,
      l.adminNotes,
      l.whatsappHandoffInitiated ? 'Yes' : 'No',
      formatDateTime(l.createdAt),
      formatDateTime(l.updatedAt),
    ].map(csvField).join(','));
  }
  return rows.join('\r\n');
}
