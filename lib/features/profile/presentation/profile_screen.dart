import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/lead.dart';
import '../../../data/models/support_models.dart';
import '../../../data/models/user_listing.dart';
import '../../../state/auth_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../../state/lead_providers.dart';
import '../../../state/prefs_providers.dart';
import '../../auth/application/auth_actions.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _uploadingPhoto = false;
  bool _deletingAccount = false;

  Future<void> _editName(AppUser profile) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initial: profile.name),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    try {
      await ref.read(userRepositoryProvider).updateName(profile.uid, name.trim());
      showAppSnack('Naam update zala.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }

  Future<void> _pickPhoto(AppUser profile) async {
    if (_uploadingPhoto) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Text('Profile photo', style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(color: AppColors.navy)),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.royal),
                title: const Text('Gallery madun nivda', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 14)),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_camera_outlined, color: AppColors.royal),
                title: const Text('Camera madun photo lein', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 14)),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 75);
      if (picked == null || !mounted) return;
      setState(() => _uploadingPhoto = true);
      await ref.read(userRepositoryProvider).uploadProfileImage(profile.uid, picked);
      if (mounted) showAppSnack('Profile photo update zali.', isSuccess: true);
    } catch (error) {
      if (mounted) showAppSnack(friendlyError(error), isError: true);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _deleteAccount() async {
    if (_deletingAccount) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Account delete kara?',
      message: 'Tumchi profile, favourites, listings aani photos delete karne chi request submit hoil. Request 7 working days madhe process hoti aahe aani he action parat nahi ho shakto.',
      confirmLabel: 'Delete Account',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deletingAccount = true);
    try {
      await ref.read(adminRepositoryProvider).requestAccountDeletion();
      await ref.read(authRepositoryProvider).signOut();
      ref.invalidate(adminStatusProvider);
      showAppSnack('Account deletion request submit zali. 7 working days madhe process hoil.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  Future<void> _setNewProperties(bool value) async {
    await ref.read(localPrefsProvider.notifier).setNewProperties(value);
    final prefs = ref.read(localPrefsProvider);
    await ref.read(notificationServiceProvider).syncPreferences(newProperties: prefs.newProperties, announcements: prefs.announcements);
  }

  Future<void> _setAnnouncements(bool value) async {
    await ref.read(localPrefsProvider.notifier).setAnnouncements(value);
    final prefs = ref.read(localPrefsProvider);
    await ref.read(notificationServiceProvider).syncPreferences(newProperties: prefs.newProperties, announcements: prefs.announcements);
  }

  Future<void> _setAnalytics(bool value) async {
    await ref.read(localPrefsProvider.notifier).setAnalytics(value);
    await ref.read(analyticsServiceProvider).setEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final adminAsync = ref.watch(adminStatusProvider);
    final prefs = ref.watch(localPrefsProvider);
    final profile = profileAsync.value;
    final favoritesCount = ref.watch(favoritesProvider).value?.length ?? 0;
    final listings = ref.watch(myListingsProvider).value ?? const <UserListing>[];
    final leads = ref.watch(myLeadsProvider).value ?? const <Lead>[];
    final isAdmin = adminAsync.value == true;
    final ownerCheckFailed = adminAsync.hasError && user != null && isOwnerNumber(user.phoneNumber);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.navyGradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
              ),
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 12, left: context.horizontalPadding, right: context.horizontalPadding, bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandWordmark(onDark: true, compact: true),
                  const SizedBox(height: 18),
                  if (user == null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Profile', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontSize: 24)),
                        const SizedBox(height: 5),
                        Text(
                          'Mobile OTP madun login karun tumchi favourites, listings aani enquiries ekach thikani paha.',
                          style: TextStyle(fontSize: 13, height: 1.5, color: Colors.white.withValues(alpha: 0.72)),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        _Avatar(profile: profile, uploading: _uploadingPhoto, onTap: profile == null ? null : () => _pickPhoto(profile)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (profile?.name.trim().isNotEmpty ?? false) ? profile!.name : 'Tumcha naam set kara',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: 19),
                                    ),
                                  ),
                                  if (profile != null)
                                    IconButton(
                                      tooltip: 'Edit name',
                                      onPressed: () => _editName(profile),
                                      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.1), foregroundColor: Colors.white, minimumSize: const Size(36, 36)),
                                      icon: const Icon(Icons.edit_outlined, size: 17),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatPhoneDisplay(profile?.phoneNumber ?? user.phoneNumber),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.82)),
                              ),
                              const SizedBox(height: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(30), border: Border.all(color: AppColors.gold.withValues(alpha: 0.35))),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.verified_rounded, size: 13, color: AppColors.goldBright),
                                    SizedBox(width: 4),
                                    Text('Mobile Verified', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFFFFE27A))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (user == null) ...[
                    AppCard(
                      radius: 22,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Login che fayde', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.navy)),
                          const SizedBox(height: 10),
                          const _Benefit(icon: Icons.favorite_border_rounded, text: 'Pasand ki properties cloud var save kara'),
                          const _Benefit(icon: Icons.chat_bubble_outline_rounded, text: 'Rohit la seedha WhatsApp enquiry pathva'),
                          const _Benefit(icon: Icons.home_work_outlined, text: 'Tumchi property FREE list kara'),
                          const _Benefit(icon: Icons.receipt_long_outlined, text: 'Tumchi enquiries aani listings cha status paha'),
                          const SizedBox(height: 14),
                          AppButton(
                            label: 'Mobile OTP madun Login',
                            icon: Icons.lock_open_rounded,
                            onPressed: () => openLoginAction(
                              context,
                              ref,
                              reason: 'Tumchi profile, favourites aani listings dekhne sathi mobile verify kara.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    AppCard(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Column(
                        children: [
                          _MenuTile(icon: Icons.favorite_border_rounded, title: 'Saved Properties', subtitle: 'Cloud-synced favourites', badge: favoritesCount > 0 ? '$favoritesCount' : null, onTap: () => context.push('/favourites')),
                          const Divider(height: 1),
                          _MenuTile(icon: Icons.home_work_outlined, title: 'My Listings', subtitle: 'Submitted properties aani tyancha status', badge: listings.isNotEmpty ? '${listings.length}' : null, onTap: () => context.push('/my-listings')),
                          const Divider(height: 1),
                          _MenuTile(icon: Icons.receipt_long_outlined, title: 'My Enquiries', subtitle: 'Tumchi pathavli zali enquiries', badge: leads.isNotEmpty ? '${leads.length}' : null, onTap: () => context.push('/my-enquiries')),
                          const Divider(height: 1),
                          _MenuTile(icon: Icons.notifications_none_rounded, title: 'Notifications', subtitle: 'Updates aani announcements', onTap: () => context.push('/notifications')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      radius: 22,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _CardTitle(icon: Icons.tune_rounded, title: 'Preferences'),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: prefs.newProperties,
                            onChanged: _setNewProperties,
                            title: const Text('New Property Alerts', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                            subtitle: const Text('Navi properties add hone var notification', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: prefs.announcements,
                            onChanged: _setAnnouncements,
                            title: const Text('Announcements', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                            subtitle: const Text('Important updates aani offers', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: prefs.analytics,
                            onChanged: _setAnalytics,
                            title: const Text('Share Usage Analytics', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                            subtitle: const Text('Anonymous usage madun app improve kara (default off)', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Column(
                        children: [
                          _MenuTile(icon: Icons.edit_outlined, title: 'Edit Name', subtitle: profile?.name.trim().isNotEmpty == true ? profile!.name : 'Naam set kara', onTap: profile == null ? null : () => _editName(profile)),
                          const Divider(height: 1),
                          _MenuTile(icon: Icons.phone_iphone_rounded, title: 'Change Mobile Number', subtitle: 'Nava number OTP madun verify hoil', onTap: () => changePhoneNumberAction(context, ref)),
                          const Divider(height: 1),
                          _MenuTile(icon: Icons.logout_rounded, title: 'Logout', subtitle: 'Is device madun sign out kara', onTap: () => signOutAction(context, ref)),
                          const Divider(height: 1),
                          _MenuTile(
                            icon: Icons.delete_outline_rounded,
                            title: _deletingAccount ? 'Request pathavli jaat aahe…' : 'Delete My Account',
                            subtitle: 'Profile aani data delete request',
                            danger: true,
                            onTap: _deletingAccount ? null : _deleteAccount,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Column(
                      children: [
                        _MenuTile(icon: Icons.description_outlined, title: 'Terms of Use', onTap: () => context.push('/legal/terms')),
                        const Divider(height: 1),
                        _MenuTile(icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', onTap: () => context.push('/legal/privacy')),
                        const Divider(height: 1),
                        _MenuTile(icon: Icons.delete_sweep_outlined, title: 'Data Deletion', onTap: () => context.push('/legal/data-deletion')),
                      ],
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 14),
                    AppCard(
                      radius: 22,
                      padding: EdgeInsets.zero,
                      borderColor: const Color(0xFFE7CF8B),
                      onTap: () => context.push('/admin'),
                      child: Container(
                        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0A1931), Color(0xFF153E75)])),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.navy, size: 24),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Admin Panel', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 15, color: Colors.white)),
                                  SizedBox(height: 2),
                                  Text('Properties, leads, listings, banners aani settings manage kara', style: TextStyle(fontSize: 11.5, height: 1.4, color: Color(0xFFC7D2E4))),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: AppColors.goldBright, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (ownerCheckFailed) ...[
                    const SizedBox(height: 14),
                    AppCard(
                      radius: 20,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(Icons.admin_panel_settings_outlined, color: AppColors.goldDeep),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text('Admin access verify hou shakla nahi. Cloud Functions deploy aani internet connection check kara.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45)),
                          ),
                          TextButton(
                            onPressed: () => ref.read(adminStatusProvider.notifier).reload(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Center(
                    child: Column(
                      children: [
                        const BrandMark(width: 54),
                        const SizedBox(height: 6),
                        Text('Rohit Properties · v1.0.0', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy)),
                        const SizedBox(height: 2),
                        Text('तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile, required this.uploading, this.onTap});
  final AppUser? profile;
  final bool uploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final image = profile?.profileImage.trim() ?? '';
    final name = profile?.name.trim() ?? '';
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFD4AF37)]),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.5),
            ),
            padding: const EdgeInsets.all(3),
            child: ClipOval(
              child: Container(
                color: const Color(0xFF153E75),
                alignment: Alignment.center,
                child: uploading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                    : image.isNotEmpty
                        ? Image.network(
                            image,
                            fit: BoxFit.cover,
                            width: 70,
                            height: 70,
                            errorBuilder: (_, __, ___) => Text(initialsOf(name), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 24, color: Colors.white)),
                          )
                        : Text(initialsOf(name), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 24, color: Colors.white)),
              ),
            ),
          ),
          if (onTap != null)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFD4AF37), width: 1.5)),
                child: const Icon(Icons.camera_alt_rounded, size: 13, color: AppColors.navy),
              ),
            ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: const Color(0xFFFFF6DD), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 16, color: AppColors.goldDeep),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.goldDeep),
        const SizedBox(width: 7),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15, color: AppColors.navy)),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.title, this.subtitle, this.badge, this.onTap, this.danger = false});
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badge;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.navy;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: danger ? const Color(0xFFFDECEC) : const Color(0xFFF1F5FB), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 19, color: danger ? AppColors.danger : AppColors.royal),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: color)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFFFF3C4), borderRadius: BorderRadius.circular(20)),
                child: Text(badge!, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11, color: Color(0xFF7A5B00))),
              ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 21, color: danger ? AppColors.danger : const Color(0xFF9AA3B2)),
          ],
        ),
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initial});
  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Naam edit kara'),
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
}
