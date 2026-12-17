import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/lead.dart';
import '../models/lead_request.dart';
import '../models/property.dart';
import '../models/support_models.dart';

/// Lead storage. Public customers can create validated leads for themselves;
/// only admins with the custom claim can read or update them.
class LeadRepository {
  LeadRepository(this._firestore);
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _leads => _firestore.collection(AppConstants.colLeads);

  String newLeadId() => _leads.doc().id;

  Future<String> createPropertyEnquiry({
    required AppUser user,
    required Property property,
    required String message,
    required bool whatsappHandoffInitiated,
  }) async {
    final ref = _leads.doc();
    final leadType = property.isRent ? LeadType.rentProperty : LeadType.buyProperty;
    await ref.set({
      'leadId': ref.id,
      'userId': user.uid,
      'name': user.name,
      'verifiedMobileNumber': user.phoneNumber,
      'leadType': leadType,
      'propertyId': property.id,
      'propertyTitle': property.title,
      'location': property.displayLocation,
      'message': message,
      'status': LeadStatus.fresh,
      'adminNotes': '',
      'whatsappHandoffInitiated': whatsappHandoffInitiated,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> markWhatsappHandoff(String leadId) {
    return _leads.doc(leadId).update({
      'whatsappHandoffInitiated': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Saves a redevelopment lead to BOTH `leads` (unified admin inbox) and
  /// `redevelopment_leads` (full society details) in one atomic batch.
  Future<String> createRedevelopmentLead({
    required AppUser user,
    required RedevelopmentRequest request,
    required String message,
    String? leadIdOverride,
  }) async {
    final leadRef = leadIdOverride == null ? _leads.doc() : _leads.doc(leadIdOverride);
    final detailRef = _firestore.collection(AppConstants.colRedevelopmentLeads).doc(leadRef.id);
    final batch = _firestore.batch();
    batch.set(leadRef, {
      'leadId': leadRef.id,
      'userId': user.uid,
      'name': request.contactName,
      'verifiedMobileNumber': user.phoneNumber,
      'leadType': LeadType.redevelopment,
      'propertyId': '',
      'propertyTitle': 'Society: ${request.societyName}',
      'location': request.location,
      'message': message,
      'status': LeadStatus.fresh,
      'adminNotes': '',
      'whatsappHandoffInitiated': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(detailRef, {
      ...request.toDetailsMap(),
      'leadId': leadRef.id,
      'userId': user.uid,
      'contactName': request.contactName,
      'verifiedMobileNumber': user.phoneNumber,
      'status': LeadStatus.fresh,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return leadRef.id;
  }

  Future<String> createJointVentureLead({
    required AppUser user,
    required JointVentureRequest request,
    required String message,
    String? leadIdOverride,
  }) async {
    final leadRef = leadIdOverride == null ? _leads.doc() : _leads.doc(leadIdOverride);
    final detailRef = _firestore.collection(AppConstants.colJointVentureLeads).doc(leadRef.id);
    final batch = _firestore.batch();
    batch.set(leadRef, {
      'leadId': leadRef.id,
      'userId': user.uid,
      'name': request.contactName,
      'verifiedMobileNumber': user.phoneNumber,
      'leadType': LeadType.jointVenture,
      'propertyId': '',
      'propertyTitle': 'Land at ${request.plotLocation}',
      'location': request.plotLocation,
      'message': message,
      'status': LeadStatus.fresh,
      'adminNotes': '',
      'whatsappHandoffInitiated': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(detailRef, {
      ...request.toDetailsMap(),
      'leadId': leadRef.id,
      'userId': user.uid,
      'contactName': request.contactName,
      'verifiedMobileNumber': user.phoneNumber,
      'status': LeadStatus.fresh,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return leadRef.id;
  }

  /// Customer's own enquiry history for the profile screen.
  Stream<List<Lead>> watchMyLeads(String uid) {
    return _leads
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Lead.fromDoc(d.id, d.data())).toList());
  }

  /// Admin-only real-time inbox. Rules reject this query for non-admin users.
  Stream<List<Lead>> watchAllLeads() {
    return _leads
        .orderBy('createdAt', descending: true)
        .limit(500)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Lead.fromDoc(d.id, d.data())).toList());
  }

  Future<void> updateLead(String leadId, {String? status, String? adminNotes}) {
    final data = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (status != null) data['status'] = status;
    if (adminNotes != null) data['adminNotes'] = adminNotes;
    return _leads.doc(leadId).update(data);
  }
}
