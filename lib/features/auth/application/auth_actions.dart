import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/property.dart';
import '../../../data/models/support_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/firebase_providers.dart';
import '../presentation/widgets/otp_flow.dart';

/// Ensures the customer is OTP-verified and has a name before a protected action.
/// Returns null when the customer cancels or verification fails.
Future<AppUser?> requireVerifiedUser(
  BuildContext context,
  WidgetRef ref, {
  String reason = '',
}) async {
  final auth = ref.read(authServiceProvider);
  final userRepo = ref.read(userRepositoryProvider);

  var user = auth.currentUser;
  if (user == null) {
    final verified = await showOtpSheet(context, mode: OtpMode.signIn, reason: reason.isEmpty ? null : reason);
    if (!verified) return null;
    user = auth.currentUser;
    if (user == null) return null;
  }

  var profile = await userRepo.getUser(user.uid);
  if (profile == null) {
    // The profile document is created during sign-in; allow one short retry.
    await Future<void>.delayed(const Duration(milliseconds: 450));
    profile = await userRepo.getUser(user.uid);
  }
  if (profile == null) {
    showAppSnack('Profile load nahi zala. Internet check karun dobara try kara.', isError: true);
    return null;
  }

  if (profile.name.trim().isEmpty) {
    if (!context.mounted) return null;
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _NameDialog(initial: profile!.name),
    );
    if (name == null || name.trim().isEmpty) return null;
    try {
      await userRepo.updateName(profile.uid, name.trim());
      profile = profile.copyWith(name: name.trim());
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
      return null;
    }
  }
  return profile;
}

/// Opens the login sheet from a button. Returns true when the customer is signed in.
Future<bool> openLoginAction(BuildContext context, WidgetRef ref, {String reason = ''}) async {
  final verified = await showOtpSheet(context, mode: OtpMode.signIn, reason: reason.isEmpty ? null : reason);
  if (verified) ref.invalidate(adminStatusProvider);
  return verified;
}

/// Changing the verified mobile always requires a fresh OTP on the new number.
Future<void> changePhoneNumberAction(BuildContext context, WidgetRef ref) async {
  if (ref.read(authServiceProvider).currentUser == null) {
    showAppSnack('Pehle mobile OTP madun login kara.');
    return;
  }
  final changed = await showOtpSheet(
    context,
    mode: OtpMode.changeNumber,
    reason: 'Nava mobile number OTP madun verify hone nantar hi account madhe update hoil.',
  );
  if (changed) {
    showAppSnack('Mobile number successfully update zala.', isSuccess: true);
  }
}

/// Favourites are cloud-synced per user. Guests are asked to verify first.
Future<void> toggleFavoriteAction(BuildContext context, WidgetRef ref, Property property) async {
  final profile = await requireVerifiedUser(
    context,
    ref,
    reason: 'Property save karun tumche sagle devices var dekhne sathi mobile verify kara.',
  );
  if (profile == null) return;
  final repo = ref.read(favoritesRepositoryProvider);
  final isSaved = ref.read(favoriteIdsProvider).contains(property.id);
  try {
    if (isSaved) {
      await repo.removeFavorite(profile.uid, property.id);
      showAppSnack('Property favourites madun kadhun takli.');
    } else {
      await repo.addFavorite(profile.uid, property);
      showAppSnack('Property favourites madhe save zali.', isSuccess: true);
    }
  } catch (error) {
    showAppSnack(friendlyError(error), isError: true);
  }
}

Future<void> signOutAction(BuildContext context, WidgetRef ref) async {
  final confirmed = await showConfirmDialog(
    context,
    title: 'Logout kara?',
    message: 'Tumche saved properties aani listings account madun linked rahtat. Punha login karne var parat miltil.',
    confirmLabel: 'Logout',
    destructive: true,
  );
  if (!confirmed) return;
  try {
    await ref.read(authRepositoryProvider).signOut();
    ref.invalidate(adminStatusProvider);
    showAppSnack('Tumhi logout zale aahet.');
  } catch (error) {
    showAppSnack(friendlyError(error), isError: true);
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tumcha naam kay aahe?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enquiry aani WhatsApp message madhe yahi naam use hoil.'),
            const SizedBox(height: 14),
            TextFormField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: 60,
              validator: Validators.name,
              decoration: const InputDecoration(hintText: 'e.g. Rahul Sharma', prefixIcon: Icon(Icons.person_outline_rounded, size: 20), counterText: ''),
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }
}
