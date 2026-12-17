import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/property.dart';
import '../../../state/admin_providers.dart';
import '../../../state/firebase_providers.dart';

class AdminPropertiesScreen extends ConsumerStatefulWidget {
  const AdminPropertiesScreen({super.key});

  @override
  ConsumerState<AdminPropertiesScreen> createState() => _AdminPropertiesScreenState();
}

class _AdminPropertiesScreenState extends ConsumerState<AdminPropertiesScreen> {
  final _searchController = TextEditingController();
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleFeatured(Property p) async {
    try {
      await ref.read(propertyRepositoryProvider).updateFields(p.id, {'isFeatured': !p.isFeatured});
      showAppSnack(p.isFeatured ? 'Property la Featured madun hataya gela.' : 'Property ab Featured aahe.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }

  Future<void> _delete(Property p) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Property delete kara?',
      message: '"${p.title}" la permanently delete karne aahe? Tyachi photos sudhha Storage madun hat jayengi. He action parat nahi ho shakto.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await ref.read(propertyRepositoryProvider).deleteProperty(p);
      showAppSnack('Property delete zali.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allPropertiesAdminProvider);
    final query = _searchController.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Properties'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(allPropertiesAdminProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/properties/edit'),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.goldBright,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Property', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Title, location kiva property ID madun search kara',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: query.isEmpty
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
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChip(label: 'All', selected: _statusFilter == 'all', onTap: () => setState(() => _statusFilter = 'all')),
                _FilterChip(label: 'Available', selected: _statusFilter == 'available', onTap: () => setState(() => _statusFilter = 'available')),
                _FilterChip(label: 'Featured', selected: _statusFilter == 'featured', onTap: () => setState(() => _statusFilter = 'featured')),
                _FilterChip(label: 'Not Available', selected: _statusFilter == 'other', onTap: () => setState(() => _statusFilter = 'other')),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 12), child: ListCardSkeleton(count: 4)),
              error: (error, _) => ErrorState(
                message: 'Properties load hou shakli nahi. Firestore rules aani connection check kara.',
                onRetry: () => ref.invalidate(allPropertiesAdminProvider),
              ),
              data: (all) {
                final items = all.where((p) {
                  final matchesStatus = _statusFilter == 'all' ||
                      (_statusFilter == 'available' && p.isAvailable) ||
                      (_statusFilter == 'featured' && p.isFeatured) ||
                      (_statusFilter == 'other' && !p.isAvailable);
                  if (!matchesStatus) return false;
                  if (query.isEmpty) return true;
                  return [p.title, p.location, p.region, p.projectName, p.displayId, p.propertyType].join(' ').toLowerCase().contains(query);
                }).toList();
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.home_work_outlined,
                    title: all.isEmpty ? 'Aata kuthlihi property nahi' : 'Kuthlihi matching property nahi',
                    message: all.isEmpty ? 'Pehli property add kara mhanun to app var live dikhe.' : 'Search kiva filter badal kar dobara try kara.',
                    actionLabel: all.isEmpty ? 'Add Property' : null,
                    onAction: all.isEmpty ? () => context.push('/admin/properties/edit') : null,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(allPropertiesAdminProvider);
                    try {
                      await ref.read(allPropertiesAdminProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 11),
                    itemBuilder: (context, index) {
                      final p = items[index];
                      return RepaintBoundary(
                        child: _AdminPropertyCard(
                        property: p,
                        onEdit: () => context.push('/admin/properties/edit', extra: p),
                        onToggleFeatured: () => _toggleFeatured(p),
                        onDelete: () => _delete(p),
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
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _AdminPropertyCard extends StatelessWidget {
  const _AdminPropertyCard({required this.property, required this.onEdit, required this.onToggleFeatured, required this.onDelete});
  final Property property;
  final VoidCallback onEdit;
  final VoidCallback onToggleFeatured;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = property;
    final statusColor = p.isAvailable ? AppColors.success : AppColors.textSecondary;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(11),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 86, height: 86, child: PropertyImage(url: p.primaryImage)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy, height: 1.3)),
                    const SizedBox(height: 4),
                    Text(p.displayLocation, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 5),
                    Text(p.priceLabel, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.goldDeep)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        StatusPill(label: AvailabilityStatus.label(p.availabilityStatus), color: statusColor),
                        if (p.isFeatured) const StatusPill(label: 'Featured', color: AppColors.goldDeep, icon: Icons.star_rounded),
                        if (p.isVerified) StatusPill(label: 'Verified', color: AppColors.royal, icon: Icons.verified_rounded),
                        StatusPill(label: p.isRent ? 'Rent' : 'Sale', color: AppColors.navy),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const Divider(height: 1),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(p.displayId, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              const Spacer(),
              TextButton.icon(
                onPressed: onToggleFeatured,
                style: TextButton.styleFrom(minimumSize: const Size(40, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
                icon: Icon(p.isFeatured ? Icons.star_rounded : Icons.star_border_rounded, size: 17, color: AppColors.goldDeep),
                label: Text(p.isFeatured ? 'Unfeature' : 'Feature', style: const TextStyle(fontSize: 11.5, color: AppColors.goldDeep)),
              ),
              TextButton.icon(
                onPressed: onEdit,
                style: TextButton.styleFrom(minimumSize: const Size(40, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
                icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.royal),
                label: const Text('Edit', style: TextStyle(fontSize: 11.5)),
              ),
              IconButton(
                tooltip: 'Delete property',
                onPressed: onDelete,
                style: IconButton.styleFrom(minimumSize: const Size(36, 36), foregroundColor: AppColors.danger),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
