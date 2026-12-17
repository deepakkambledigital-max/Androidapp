import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/property.dart';
import '../../../data/models/user_listing.dart';
import '../../../state/firebase_providers.dart';
import '../../../state/lead_providers.dart';

class AdminListingsScreen extends ConsumerStatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  ConsumerState<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends ConsumerState<AdminListingsScreen> {
  String _filter = 'all';

  Future<void> _review(UserListing listing, String action, {String note = ''}) async {
    try {
      await ref.read(adminRepositoryProvider).reviewListing(listingId: listing.id, action: action, note: note);
      if (!mounted) return;
      final message = switch (action) {
        'approve' => 'Listing approve zali aani app var live zali.',
        'reject' => 'Listing reject zali.',
        'request_info' => 'Customer kade aajhi mahiti magitli.',
        'add_note' => 'Admin note save zala.',
        _ => 'Listing update zali.',
      };
      showAppSnack(message, isSuccess: action != 'reject');
    } catch (error) {
      if (mounted) showAppSnack(friendlyError(error), isError: true);
    }
  }

  Future<void> _approve(UserListing listing) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Listing approve karaychi?',
      message: '"${listing.propertyDetails.title}" properties madhe live hoil aani customer la notification milel.',
      confirmLabel: 'Approve',
    );
    if (ok) await _review(listing, 'approve');
  }

  Future<void> _reject(UserListing listing) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(
        title: 'Listing reject kara',
        hint: 'Rejection reason (customer la disel)',
        confirmLabel: 'Reject',
        required: true,
        destructive: true,
      ),
    );
    if (note != null) await _review(listing, 'reject', note: note);
  }

  Future<void> _requestInfo(UserListing listing) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _NoteDialog(
        title: 'Aajhi mahiti magaa',
        hint: 'Customer kade kunshi mahiti pahije (message madhe disel)',
        confirmLabel: 'Request Info',
        required: true,
      ),
    );
    if (note != null) await _review(listing, 'request_info', note: note);
  }

  Future<void> _addNote(UserListing listing) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(
        title: 'Admin note',
        hint: 'Internal note (customer la disnar nahi)',
        confirmLabel: 'Save Note',
        required: false,
        initial: listing.adminNotes,
      ),
    );
    if (note != null) await _review(listing, 'add_note', note: note);
  }

  Future<void> _call(String phone) async {
    if (phone.trim().isEmpty) return;
    try {
      final opened = await launchUrl(Uri(scheme: 'tel', path: phone), mode: LaunchMode.externalApplication);
      if (!opened && mounted) showAppSnack('Dialer khul gela nahi.', isError: true);
    } catch (_) {
      if (mounted) showAppSnack('Dialer khul gela nahi.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allListingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Listings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(allListingsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              children: [
                _FilterChip(label: 'All', selected: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                _FilterChip(label: 'Pending', selected: _filter == ListingStatus.pending, onTap: () => setState(() => _filter = ListingStatus.pending)),
                _FilterChip(label: 'Needs Info', selected: _filter == ListingStatus.needsInfo, onTap: () => setState(() => _filter = ListingStatus.needsInfo)),
                _FilterChip(label: 'Approved', selected: _filter == ListingStatus.approved, onTap: () => setState(() => _filter = ListingStatus.approved)),
                _FilterChip(label: 'Rejected', selected: _filter == ListingStatus.rejected, onTap: () => setState(() => _filter = ListingStatus.rejected)),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 10), child: ListCardSkeleton(count: 3)),
              error: (error, _) => ErrorState(
                message: 'Listings load zali nahi. Firestore rules aani connection check kara.',
                onRetry: () => ref.invalidate(allListingsProvider),
              ),
              data: (all) {
                final items = _filter == 'all' ? all : all.where((l) => l.status == _filter).toList();
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: all.isEmpty ? 'Aata kunhi listing nahi' : 'Ya filter madhe listing nahi',
                    message: all.isEmpty ? 'Customer ne List Property madun listing submit keli ki ti ithe disel.' : 'Dusra filter nivda aani paha.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(allListingsProvider);
                    try {
                      await ref.read(allListingsProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final l = items[index];
                      return RepaintBoundary(
                        child: _AdminListingCard(
                        listing: l,
                        onApprove: () => _approve(l),
                        onReject: () => _reject(l),
                        onRequestInfo: () => _requestInfo(l),
                        onAddNote: () => _addNote(l),
                        onCall: () => _call(l.verifiedMobileNumber),
                      ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}

class _AdminListingCard extends StatelessWidget {
  const _AdminListingCard({
    required this.listing,
    required this.onApprove,
    required this.onReject,
    required this.onRequestInfo,
    required this.onAddNote,
    required this.onCall,
  });

  final UserListing listing;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onRequestInfo;
  final VoidCallback onAddNote;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final p = listing.propertyDetails;
    final cover = listing.images.isNotEmpty ? listing.images.first : p.primaryImage;
    final statusColor = switch (listing.status) {
      ListingStatus.approved => AppColors.success,
      ListingStatus.rejected => AppColors.danger,
      ListingStatus.needsInfo => AppColors.info,
      _ => AppColors.warning,
    };
    final canReview = listing.isPending || listing.needsInfo;

    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 88, height: 88, child: PropertyImage(url: cover)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.title.isEmpty ? 'Untitled Property' : p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy, height: 1.3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusPill(label: listing.statusLabel, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(p.displayLocation, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 5),
                    Text('${p.priceLabel} · ${PropertyType.label(p.propertyType)}', style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.goldDeep)),
                    const SizedBox(height: 3),
                    Text(
                      '${listing.displayId} · ${formatDateTime(listing.createdAt)}',
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFEEF1F6))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 15, color: AppColors.royal),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(listing.ownerName.trim().isEmpty ? 'Owner' : listing.ownerName, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.navy)),
                    ),
                    const StatusPill(label: 'Owner', color: AppColors.royal),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, size: 15, color: AppColors.success),
                    const SizedBox(width: 5),
                    Expanded(child: Text(formatPhoneDisplay(listing.verifiedMobileNumber), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onCall,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFEAF1FF), borderRadius: BorderRadius.circular(8)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.call_outlined, size: 13, color: AppColors.royal),
                            SizedBox(width: 3),
                            Text('Call', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.royal)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (listing.additionalContact.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text('Additional Contact: ${listing.additionalContact}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 5),
                Text(
                  '${listing.images.length} photos · ${p.bhk > 0 ? '${p.bhkLabel} · ' : ''}${formatIndianNumber(p.carpetArea)} sq.ft. · ${TransactionType.label(p.transactionType)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (listing.rejectionReason.trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            _NoteBox(icon: Icons.error_outline_rounded, color: AppColors.danger, background: const Color(0xFFFDECEC), text: 'Rejection reason: ${listing.rejectionReason.trim()}'),
          ],
          if (listing.adminNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            _NoteBox(icon: Icons.sticky_note_2_outlined, color: AppColors.warning, background: const Color(0xFFFFF7E6), text: 'Admin note: ${listing.adminNotes.trim()}'),
          ],
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (canReview) ...[
                FilledButton.icon(
                  onPressed: onApprove,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 15),
                  label: const Text('Approve'),
                ),
                OutlinedButton.icon(
                  onPressed: onRequestInfo,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                  icon: const Icon(Icons.help_outline_rounded, size: 15),
                  label: const Text('Request Info'),
                ),
                OutlinedButton.icon(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: Color(0xFFF6C9C9)),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 15),
                  label: const Text('Reject'),
                ),
              ],
              TextButton.icon(
                onPressed: onAddNote,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                ),
                icon: const Icon(Icons.edit_note_rounded, size: 16),
                label: Text(listing.adminNotes.trim().isEmpty ? 'Add Note' : 'Edit Note'),
              ),
              if (listing.isApproved && listing.approvedPropertyId.isNotEmpty)
                TextButton.icon(
                  onPressed: () => context.push('/property/${listing.approvedPropertyId}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('View Live Property'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoteBox extends StatelessWidget {
  const _NoteBox({required this.icon, required this.color, required this.background, required this.text});
  final IconData icon;
  final Color color;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color, height: 1.45, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
    required this.required,
    this.initial = '',
    this.destructive = false,
  });
  final String title;
  final String hint;
  final String confirmLabel;
  final bool required;
  final String initial;
  final bool destructive;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (widget.required && text.length < 3) {
      setState(() => _error = 'Kamit kami 3 akshare lihaa.');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 4,
        maxLength: 500,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: widget.hint, errorText: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: widget.destructive ? AppColors.danger : AppColors.navy,
            minimumSize: const Size(96, 44),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
