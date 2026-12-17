import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/lead_csv.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/lead.dart';
import '../../../state/firebase_providers.dart';
import '../../../state/lead_providers.dart';

class AdminLeadsScreen extends ConsumerStatefulWidget {
  const AdminLeadsScreen({super.key});

  @override
  ConsumerState<AdminLeadsScreen> createState() => _AdminLeadsScreenState();
}

class _AdminLeadsScreenState extends ConsumerState<AdminLeadsScreen> {
  final _searchController = TextEditingController();
  String _typeFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Lead> _applyFilters(List<Lead> all) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((l) {
      if (_typeFilter != 'all' && l.leadType != _typeFilter) return false;
      if (query.isEmpty) return true;
      return [l.name, l.verifiedMobileNumber, l.propertyTitle, l.location, l.displayId, l.adminNotes, l.typeLabel].join(' ').toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _exportCsv(List<Lead> leads) async {
    if (leads.isEmpty) {
      showAppSnack('Export sathi kunhi lead nahi aahe.');
      return;
    }
    try {
      final csv = buildLeadsCsv(leads);
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/rohit_leads_$stamp.csv');
      await file.writeAsString(csv, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'Rohit Properties Leads Export',
          text: '${leads.length} leads export',
        ),
      );
    } catch (error) {
      if (mounted) showAppSnack('CSV export zala nahi: ${friendlyError(error)}', isError: true);
    }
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

  Future<void> _whatsapp(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    try {
      final opened = await launchUrl(Uri.parse('https://wa.me/$digits'), mode: LaunchMode.externalApplication);
      if (!opened && mounted) showAppSnack('WhatsApp khul gela nahi.', isError: true);
    } catch (_) {
      if (mounted) showAppSnack('WhatsApp khul gela nahi.', isError: true);
    }
  }

  Future<void> _updateLead(Lead lead) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _LeadUpdateSheet(lead: lead),
    );
    if (saved == true && mounted) showAppSnack('Lead update zala.', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allLeadsProvider);
    final all = async.value ?? const <Lead>[];
    final filtered = _applyFilters(all);
    final typeFilters = <(String, String)>[
      ('all', 'All'),
      (LeadType.buyProperty, 'Buy'),
      (LeadType.rentProperty, 'Rent'),
      (LeadType.redevelopment, 'Redevelopment'),
      (LeadType.jointVenture, 'Joint Venture'),
      (LeadType.listProperty, 'List Property'),
      (LeadType.general, 'General'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leads & Enquiries'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: async.hasValue ? () => _exportCsv(filtered) : null,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(allLeadsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Naav, mobile kiva property search kara',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: typeFilters
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(f.$2),
                        selected: _typeFilter == f.$1,
                        onSelected: (_) => setState(() => _typeFilter = f.$1),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    async.hasValue ? '${filtered.length} of ${all.length} leads' : 'Leads load hot aahet…',
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.navy),
                  ),
                ),
                if (filtered.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _exportCsv(filtered),
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(40, 34)),
                    icon: const Icon(Icons.share_rounded, size: 15, color: AppColors.royal),
                    label: const Text('Export CSV', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 10), child: ListCardSkeleton(count: 4)),
              error: (error, _) => ErrorState(
                message: 'Leads load zale nahi. Firestore rules aani connection check kara.',
                onRetry: () => ref.invalidate(allLeadsProvider),
              ),
              data: (_) {
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_alt_outlined,
                    title: all.isEmpty ? 'Aata kunhi lead nahi' : 'Kunhi matching lead nahi',
                    message: all.isEmpty ? 'Customer ne enquiry pathavli ki ti ithe disel.' : 'Search kiva type filter badalun paha.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(allLeadsProvider);
                    try {
                      await ref.read(allLeadsProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 11),
                    itemBuilder: (context, index) {
                      final lead = filtered[index];
                      return RepaintBoundary(
                        child: _LeadCard(
                        lead: lead,
                        onCall: () => _call(lead.verifiedMobileNumber),
                        onWhatsApp: () => _whatsapp(lead.verifiedMobileNumber),
                        onUpdate: () => _updateLead(lead),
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

class _LeadCard extends StatelessWidget {
  const _LeadCard({required this.lead, required this.onCall, required this.onWhatsApp, required this.onUpdate});
  final Lead lead;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (lead.status) {
      LeadStatus.converted => AppColors.success,
      LeadStatus.interested => AppColors.info,
      LeadStatus.contacted || LeadStatus.followUp => AppColors.warning,
      LeadStatus.closed => AppColors.textSecondary,
      _ => AppColors.royal,
    };
    final typeColor = switch (lead.leadType) {
      LeadType.redevelopment => const Color(0xFF0F766E),
      LeadType.jointVenture => const Color(0xFF7C3AED),
      LeadType.listProperty => AppColors.goldDeep,
      LeadType.rentProperty => AppColors.info,
      _ => AppColors.navy,
    };

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lead.name.trim().isEmpty ? 'Customer' : lead.name, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.navy)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 14, color: AppColors.success),
                        const SizedBox(width: 4),
                        Text(formatPhoneDisplay(lead.verifiedMobileNumber), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(label: lead.statusLabel, color: statusColor),
                  const SizedBox(height: 5),
                  StatusPill(label: lead.typeLabel, color: typeColor),
                ],
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (lead.propertyTitle.trim().isNotEmpty) ...[
            Text(lead.propertyTitle, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 12.5, color: AppColors.textPrimary, height: 1.35)),
            const SizedBox(height: 2),
          ],
          if (lead.location.trim().isNotEmpty)
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Expanded(child: Text(lead.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
              ],
            ),
          if (lead.message.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFEEF1F6))),
              child: Text(lead.message.trim(), maxLines: 5, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, height: 1.45, color: AppColors.textSecondary)),
            ),
          ],
          if (lead.adminNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(10)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 15, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Note: ${lead.adminNotes.trim()}', style: const TextStyle(fontSize: 12, color: AppColors.warning, height: 1.45, fontWeight: FontWeight.w500))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Text(lead.displayId, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              if (lead.whatsappHandoffInitiated) const StatusPill(label: 'WhatsApp opened', color: AppColors.whatsappDark, icon: Icons.chat_rounded),
              const Spacer(),
              Text(timeAgo(lead.createdAt), style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              _ActionButton(icon: Icons.call_outlined, label: 'Call', color: AppColors.royal, background: const Color(0xFFEAF1FF), onTap: onCall),
              const SizedBox(width: 7),
              _ActionButton(icon: Icons.chat_bubble_outline_rounded, label: 'WhatsApp', color: AppColors.whatsappDark, background: const Color(0xFFE6F7EE), onTap: onWhatsApp),
              const Spacer(),
              FilledButton.icon(
                onPressed: onUpdate,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5),
                ),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text('Update'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.color, required this.background, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11.5, color: color)),
          ],
        ),
      ),
    );
  }
}

class _LeadUpdateSheet extends ConsumerStatefulWidget {
  const _LeadUpdateSheet({required this.lead});
  final Lead lead;

  @override
  ConsumerState<_LeadUpdateSheet> createState() => _LeadUpdateSheetState();
}

class _LeadUpdateSheetState extends ConsumerState<_LeadUpdateSheet> {
  late String _status = widget.lead.status;
  late final TextEditingController _notes = TextEditingController(text: widget.lead.adminNotes);
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(leadRepositoryProvider).updateLead(
            widget.lead.id,
            status: _status,
            adminNotes: _notes.text.trim(),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        showAppSnack(friendlyError(error), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 16),
            Text('Lead Update Kara', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.navy)),
            const SizedBox(height: 4),
            Text('${widget.lead.name} · ${widget.lead.typeLabel} · ${formatPhoneDisplay(widget.lead.verifiedMobileNumber)}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            const Text('Status', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.navy)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: LeadStatus.values.map((s) {
                return ChoiceChip(
                  label: Text(LeadStatus.label(s)),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text('Admin Notes', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.navy)),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              maxLines: 4,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Follow-up details, customer response, next step…'),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Save Changes',
              icon: Icons.save_rounded,
              isLoading: _saving,
              height: 50,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
