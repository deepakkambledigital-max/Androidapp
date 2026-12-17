import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/phone_utils.dart';
import '../data/models/support_models.dart';
import 'firebase_providers.dart';

/// Firebase auth state. Browsing works without a value here; sensitive actions
/// call the OTP sheet through auth_actions.dart.
final authStateChangesProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges,
);

final currentUserProvider = Provider<User?>(
  (ref) => ref.watch(authStateChangesProvider).value,
);

final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider)?.uid,
);

/// Live customer profile for the signed-in user.
final userProfileProvider = StreamProvider.family<AppUser?, String>(
  (ref, uid) => ref.watch(userRepositoryProvider).watchUser(uid),
);

final currentUserProfileProvider = Provider<AsyncValue<AppUser?>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return const AsyncData(null);
  return ref.watch(userProfileProvider(uid));
});

/// Server-verified admin status. Admin UI is shown only when the ID token
/// carries the `admin: true` custom claim. A matching phone number alone is
/// never enough. The first admin claim is assigned by the `bootstrapAdmin`
/// Cloud Function, which checks the verified phone claim on the server.
class AdminStatusNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return false;
    final token = await user.getIdTokenResult(true);
    if (token.claims?['admin'] == true) return true;
    if (!isOwnerNumber(user.phoneNumber)) return false;

    // The authorised owner number may bootstrap the first admin claim.
    final activated = await ref.read(adminRepositoryProvider).activateAdminClaim();
    if (!activated) return false;
    final refreshed = await user.getIdTokenResult(true);
    return refreshed.claims?['admin'] == true;
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The UI reads the AsyncError state and offers a retry.
    }
  }
}

final adminStatusProvider = AsyncNotifierProvider<AdminStatusNotifier, bool>(
  AdminStatusNotifier.new,
);
