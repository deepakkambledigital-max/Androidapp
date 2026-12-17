import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/lead.dart';
import '../../../state/auth_providers.dart';
import '../../../state/lead_providers.dart';
import '../../auth/application/auth_actions.dart';

class MyEnquiriesScreen extends ConsumerWidget {
  const MyEnquiriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUidProvider);
    final leadsAsync = ref.watch(myLeadsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Enquiries')),
      body: uid == null
          ? EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Login karun enquiries paha',
              message: 'Tumchi pathavli zali enquiries cha status dekhne sathi mobile OTP madun login kara.',
              actionLabel: 'Mobile OTP madun Login',
              onAction: () => openLoginAction(context, ref, reason: 'Tumchi enquiries dekhne sathi mobile verify kara.'),
            )
          : leadsAsync.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 16), child: ListCardSkeleton(count: 3)),
              error: (error, _) => ErrorState(
                message: 'Enquiries load hou shakli nahi. Internet connection check karun dobara try kara.',
                onRetry: () => ref.invalidate(myLeadsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Aata kuthlihi enquiry nahi pathavli',
                    message: 'Kisi sudhha property var WhatsApp Enquiry kiva Call Rohit dabane var tumchi enquiry ithe disel.',
                    actionLabel: 'Properties Paha',
                    onAction: () => context.go('/home'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(myLeadsProvider);
                    try {
                      await ref.read(myLeadsProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => RepaintBoundary(child: _EnquiryCard(lead: items[index])),
                  ),
                );
              },
            ),
    );
  }
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({required this.lead});
  final Lead lead;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(lead.status);
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      onTap: lead.propertyId.isNotEmpty && lead.isPropertyEnquiry ? () => context.push('/property/${lead.propertyId}') : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(label: lead.typeLabel, color: AppColors.royal, icon: _typeIcon(lead.leadType)),
              const Spacer(),
              StatusPill(label: lead.statusLabel, color: color),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            lead.propertyTitle.trim().isEmpty ? lead.typeLabel : lead.propertyTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.navy, height: 1.3),
          ),
          if (lead.location.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Expanded(child: Text(lead.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
              ],
            ),
          ],
          if (lead.message.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFEEF1F6))),
              child: Text(
                lead.message.trim(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.45, color: AppColors.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: 9),
          Row(
            children: [
              Text(lead.displayId, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(formatDateTime(lead.createdAt), style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status) {
      case LeadStatus.converted:
        return AppColors.success;
      case LeadStatus.interested:
        return AppColors.info;
      case LeadStatus.contacted:
      case LeadStatus.followUp:
        return AppColors.warning;
      case LeadStatus.closed:
        return AppColors.textSecondary;
      default:
        return AppColors.royal;
    }
  }

  static IconData _typeIcon(String type) {
    switch (type) {
      case LeadType.redevelopment:
        return Icons.autorenew_rounded;
      case LeadType.jointVenture:
        return Icons.handshake_rounded;
      case LeadType.listProperty:
        return Icons.home_work_outlined;
      case LeadType.rentProperty:
        return Icons.vpn_key_rounded;
      default:
        return Icons.home_rounded;
    }
  }
}
