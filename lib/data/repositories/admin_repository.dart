import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/constants/app_constants.dart';
import '../models/lead.dart';
import '../models/property.dart';
import '../models/support_models.dart';
import '../models/user_listing.dart';

/// Privileged administrative operations. Every callable verifies the `admin`
/// custom claim on the server; no client-side flag grants privileges.
class AdminRepository {
  AdminRepository(this._firestore, this._functions);
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Future<Map<String, dynamic>> reviewListing({
    required String listingId,
    required String action, // approve / reject / request_info / add_note
    String note = '',
  }) async {
    final callable = _functions.httpsCallable('reviewUserListing');
    final result = await callable.call<Map<String, dynamic>>({
      'listingId': listingId,
      'action': action,
      'note': note.trim(),
    });
    return Map<String, dynamic>.from(result.data);
  }

  Future<void> sendBroadcast({required String title, required String body}) async {
    final callable = _functions.httpsCallable('sendBroadcastNotification');
    await callable.call<Map<String, dynamic>>({'title': title.trim(), 'body': body.trim()});
  }

  Future<void> requestAccountDeletion() async {
    final callable = _functions.httpsCallable('requestAccountDeletion');
    await callable.call<Map<String, dynamic>>();
  }

  /// First-admin bootstrap: succeeds only when the verified phone claim belongs
  /// to the authorised owner number. The claim itself is set by the server.
  Future<bool> activateAdminClaim() async {
    final callable = _functions.httpsCallable('bootstrapAdmin');
    final result = await callable.call<Map<String, dynamic>>();
    return result.data['admin'] == true;
  }

  Future<int> _count(Query<Map<String, dynamic>> query) async {
    final snap = await query.count().get();
    return snap.count ?? 0;
  }

  Future<AdminStats> fetchStats() async {
    final properties = _firestore.collection(AppConstants.colProperties);
    final listings = _firestore.collection(AppConstants.colUserListings);
    final leads = _firestore.collection(AppConstants.colLeads);
    final now = DateTime.now();
    final startOfDay = Timestamp.fromDate(DateTime(now.year, now.month, now.day));

    final results = await Future.wait<int>([
      _count(properties.where('availabilityStatus', isEqualTo: AvailabilityStatus.available)),
      _count(listings.where('status', isEqualTo: ListingStatus.pending)),
      _count(listings.where('status', isEqualTo: ListingStatus.approved)),
      _count(listings.where('status', isEqualTo: ListingStatus.rejected)),
      _count(leads),
      _count(leads.where('leadType', isEqualTo: LeadType.redevelopment)),
      _count(leads.where('leadType', isEqualTo: LeadType.jointVenture)),
      _count(leads.where('createdAt', isGreaterThanOrEqualTo: startOfDay)),
    ]);
    return AdminStats(
      activeProperties: results[0],
      pendingListings: results[1],
      approvedListings: results[2],
      rejectedListings: results[3],
      totalEnquiries: results[4],
      redevelopmentLeads: results[5],
      jointVentureLeads: results[6],
      newLeadsToday: results[7],
    );
  }
}
