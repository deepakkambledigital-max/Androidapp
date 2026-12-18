import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/property_math.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_card.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/property.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../auth/application/auth_actions.dart';
import '../../contact/application/contact_actions.dart';

class PropertyDetailScreen extends ConsumerStatefulWidget {
  const PropertyDetailScreen({super.key, required this.propertyId});
  final String propertyId;

  @override
  ConsumerState<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  final _pageController = PageController();
  int _imageIndex = 0;
  bool _loggedView = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(propertyDetailProvider(widget.propertyId));
    final favoriteIds = ref.watch(favoriteIdsProvider);

    ref.listen<AsyncValue<Property?>>(propertyDetailProvider(widget.propertyId), (previous, next) {
      final property = next.value;
      if (property != null && !_loggedView) {
        _loggedView = true;
        ref.read(analyticsServiceProvider).logPropertyView(property.category, property.transactionType);
      }
    });

    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Property Details')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Property Details')),
        body: ErrorState(
          message: 'Property details load hou shakli nahi. Internet connection check karun dobara try kara.',
          onRetry: () => ref.invalidate(propertyDetailProvider(widget.propertyId)),
        ),
      ),
      data: (property) {
        if (property == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Property Details')),
            body: EmptyState(
              icon: Icons.home_work_outlined,
              title: 'Property nahi mili',
              message: 'He property kadhun takli aahe kiva link chook aahe. Doosri properties Home var paha.',
              actionLabel: 'Home var jayein',
              onAction: () => context.go('/home'),
            ),
          );
        }
        return _buildDetail(context, property, favoriteIds.contains(property.id));
      },
    );
  }

  Widget _buildDetail(BuildContext context, Property p, bool isFavorite) {
    final config = ref.watch(effectiveConfigProvider);
    final images = p.images.where((e) => e.trim().isNotEmpty).toList();
    final breakdown = computePriceBreakdown(p, config);

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.08), blurRadius: 22, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Call Rohit',
                    icon: Icons.call_outlined,
                    variant: AppButtonVariant.outline,
                    height: 50,
                    fontSize: 13.5,
                    onPressed: () => propertyEnquiryAction(context, ref, p, whatsapp: false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'WhatsApp Enquiry',
                    icon: Icons.chat_bubble_outline_rounded,
                    variant: AppButtonVariant.whatsapp,
                    height: 50,
                    fontSize: 13.5,
                    onPressed: () => propertyEnquiryAction(context, ref, p, whatsapp: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            leadingWidth: 60,
            leading: Center(
              child: _CircleAction(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => context.canPop() ? context.pop() : context.go('/home'),
              ),
            ),
            actions: [
              _CircleAction(
                icon: Icons.share_rounded,
                tooltip: 'Share property',
                onTap: () => sharePropertyAction(context, ref, p),
              ),
              const SizedBox(width: 8),
              _CircleAction(
                icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                iconColor: isFavorite ? const Color(0xFFFF6B7A) : Colors.white,
                tooltip: isFavorite ? 'Remove from favourites' : 'Save to favourites',
                onTap: () => toggleFavoriteAction(context, ref, p),
              ),
              const SizedBox(width: 14),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (images.isEmpty)
                    const PropertyImage(url: '')
                  else
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (i) => setState(() => _imageIndex = i),
                      itemBuilder: (context, i) => PropertyImage(url: images[i]),
                    ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66060F1F), Colors.transparent, Color(0x99060F1F)],
                          stops: [0, 0.4, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              _GalleryBadge(label: p.isFeatured ? 'Featured' : (p.isRent ? 'For Rent' : 'For Sale'), gold: p.isFeatured),
                              if (p.isVerified) VerifiedBadge(verificationStatus: p.verificationStatus, compact: true),
                              if (!p.isAvailable) _GalleryBadge(label: AvailabilityStatus.label(p.availabilityStatus)),
                            ],
                          ),
                        ),
                        if (images.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: const Color(0xB3060F1F), borderRadius: BorderRadius.circular(20)),
                            child: Text('${_imageIndex + 1} / ${images.length}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!p.isAvailable) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF6C9C9))),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(child: Text('He property aata ${AvailabilityStatus.label(p.availabilityStatus).toLowerCase()} aahe. Similar options sathi enquiry kara.', style: const TextStyle(fontSize: 12.5, color: Color(0xFF991B1B), fontWeight: FontWeight.w500))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(p.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19, color: AppColors.navy, height: 1.3)),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(formatINR(p.price), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 21, color: AppColors.goldDeep, height: 1.15)),
                                Text(p.isRent ? 'per month' : 'Total price', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary)),
                            const SizedBox(width: 4),
                            Expanded(child: Text(p.displayLocation, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500, height: 1.4))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            StatusPill(label: p.isRent ? 'For Rent' : 'For Sale', color: AppColors.royal, icon: Icons.sell_outlined),
                            StatusPill(label: PropertyType.label(p.propertyType), color: AppColors.navy, icon: Icons.home_work_outlined),
                            StatusPill(label: PossessionStatus.label(p.possessionStatus), color: AppColors.success, icon: Icons.event_available_outlined),
                            if (p.isVerified) VerifiedBadge(verificationStatus: p.verificationStatus),
                            if (!p.isVerified) VerifiedBadge(verificationStatus: p.verificationStatus, showOwnerLabel: true),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.tag_rounded, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text('Property ID: ${p.displayId}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                            const Spacer(),
                            if (p.createdAt != null)
                              Text('Listed ${formatDate(p.createdAt)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Property Details',
                    icon: Icons.fact_check_outlined,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final facts = <(IconData, String, String)>[
                          if (p.bhk > 0) (Icons.bed_outlined, 'Configuration', p.bhkLabel),
                          if (p.carpetArea > 0) (Icons.square_foot_rounded, 'Carpet Area', '${formatIndianNumber(p.carpetArea)} sq.ft.'),
                          if (p.builtUpArea != null && p.builtUpArea! > 0) (Icons.aspect_ratio_rounded, 'Built-up Area', '${formatIndianNumber(p.builtUpArea)} sq.ft.'),
                          if (p.floor != null) (Icons.stairs_rounded, 'Floor', p.totalFloors != null ? '${p.floor} of ${p.totalFloors}' : '${p.floor}'),
                          if (p.facing.trim().isNotEmpty) (Icons.explore_outlined, 'Facing', p.facing),
                          (Icons.chair_outlined, 'Furnishing', Furnishing.label(p.furnishing)),
                          (Icons.local_parking_rounded, 'Parking', Parking.label(p.parking)),
                          (Icons.event_available_outlined, 'Possession', PossessionStatus.label(p.possessionStatus)),
                          (Icons.category_outlined, 'Category', PropertyCategory.label(p.category)),
                          if (p.projectName.trim().isNotEmpty) (Icons.apartment_rounded, 'Project', p.projectName),
                          if (p.hasRera) (Icons.verified_outlined, 'MahaRERA', p.mahaReraNumber),
                        ];
                        final width = (constraints.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: facts
                              .map((f) => SizedBox(width: width, child: _FactTile(icon: f.$1, label: f.$2, value: f.$3)))
                              .toList(),
                        );
                      },
                    ),
                  ),
                  if (p.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'About this Property',
                      icon: Icons.description_outlined,
                      child: Text(p.description.trim(), style: const TextStyle(fontSize: 13.5, height: 1.65, color: AppColors.textSecondary)),
                    ),
                  ],
                  if (p.amenities.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Amenities',
                      icon: Icons.auto_awesome_outlined,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: p.amenities
                            .map(
                              (a) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.goldDeep),
                                    const SizedBox(width: 5),
                                    Text(a, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF3D4A60))),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: 'Location',
                    icon: Icons.location_on_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.address.trim().isEmpty ? p.displayLocation : p.address.trim(), style: const TextStyle(fontSize: 13.5, height: 1.55, color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Text('${p.location} · ${p.region.isEmpty ? 'Pune' : p.region} · Maharashtra', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                        if (!p.hasCoordinates) ...[
                          const SizedBox(height: 8),
                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, size: 14, color: AppColors.textSecondary),
                              SizedBox(width: 5),
                              Expanded(child: Text('Exact map pin aata verify nahi zala aahe. Google Maps madhe address search hoil.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4))),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'Open in Maps',
                                icon: Icons.map_outlined,
                                variant: AppButtonVariant.outline,
                                height: 46,
                                fontSize: 12.5,
                                onPressed: () => openMapAction(context, p, directions: false),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: AppButton(
                                label: 'Get Directions',
                                icon: Icons.directions_outlined,
                                variant: AppButtonVariant.soft,
                                height: 46,
                                fontSize: 12.5,
                                onPressed: () => openMapAction(context, p, directions: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!p.isRent) ...[
                    const SizedBox(height: 14),
                    _EmiCalculator(price: p.price),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Estimated Price Break-up',
                      icon: Icons.receipt_long_outlined,
                      child: Column(
                        children: [
                          _AmountRow(label: 'Agreement Value', value: formatINR(breakdown.agreementValue)),
                          _AmountRow(label: 'Stamp Duty (${_trim(breakdown.stampDutyPercent)}%)', value: formatINR(breakdown.stampDuty)),
                          _AmountRow(label: 'Registration (${_trim(breakdown.registrationPercent)}%)', value: formatINR(breakdown.registration)),
                          if (breakdown.gst > 0) _AmountRow(label: 'GST (${_trim(config.gstPercent)}%)', value: formatINR(breakdown.gst)),
                          const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider()),
                          _AmountRow(label: 'Estimated Total', value: formatINR(breakdown.total), emphasize: true),
                          const SizedBox(height: 8),
                          const Text(
                            'He fakt indicative estimate aahe. Actual stamp duty, registration aani GST government notifications che hisaab madun badal shakta.',
                            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _SimilarProperties(propertyId: p.id),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Rohit Properties · तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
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

  static String _trim(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.tooltip, required this.onTap, this.iconColor = Colors.white});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0x66060F1F),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: iconColor)),
        ),
      ),
    );
  }
}

class _GalleryBadge extends StatelessWidget {
  const _GalleryBadge({required this.label, this.gold = false});
  final String label;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: gold ? AppColors.gold : const Color(0xB30A1931), borderRadius: BorderRadius.circular(30)),
      child: Text(label, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 10.5, height: 1.1, color: gold ? AppColors.navy : Colors.white)),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: const Color(0xFFFFF6DD), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: AppColors.goldDeep),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15, color: AppColors.navy))),
            ],
          ),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFEEF1F6))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.royal),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.navy, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value, this.emphasize = false});
  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: emphasize ? 13.5 : 13, fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400, color: emphasize ? AppColors.navy : AppColors.textSecondary))),
          Text(value, style: TextStyle(fontFamily: 'Poppins', fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600, fontSize: emphasize ? 15 : 13, color: emphasize ? AppColors.goldDeep : AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _EmiCalculator extends StatefulWidget {
  const _EmiCalculator({required this.price});
  final int price;

  @override
  State<_EmiCalculator> createState() => _EmiCalculatorState();
}

class _EmiCalculatorState extends State<_EmiCalculator> {
  double _downPaymentPercent = 20;
  double _interestRate = 8.5;
  double _tenureYears = 20;

  @override
  Widget build(BuildContext context) {
    final downPayment = widget.price * _downPaymentPercent / 100;
    final principal = widget.price - downPayment;
    final tenure = _tenureYears.round();
    final emi = calculateEmi(principal: principal, annualInterestPercent: _interestRate, tenureYears: tenure);
    final totalPayable = emi * tenure * 12;
    final totalInterest = totalPayable - principal;

    return _SectionCard(
      title: 'EMI Calculator',
      icon: Icons.calculate_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estimated Monthly EMI', style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.72), fontWeight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(formatINR(emi), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 24, color: AppColors.goldBright, height: 1.2)),
                const SizedBox(height: 2),
                Text('${_trim(_interestRate)}% interest · $tenure years', style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.65))),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _sliderLabel('Down Payment', '${_downPaymentPercent.round()}%  ·  ${formatCompactINR(downPayment)}'),
          Slider(
            value: _downPaymentPercent,
            min: 10,
            max: 60,
            divisions: 10,
            label: '${_downPaymentPercent.round()}%',
            onChanged: (v) => setState(() => _downPaymentPercent = v),
          ),
          _sliderLabel('Interest Rate', '${_trim(_interestRate)}% p.a.'),
          Slider(
            value: _interestRate,
            min: 7,
            max: 14,
            divisions: 28,
            label: '${_trim(_interestRate)}%',
            onChanged: (v) => setState(() => _interestRate = (v * 2).round() / 2),
          ),
          _sliderLabel('Loan Tenure', '$tenure years'),
          Slider(
            value: _tenureYears,
            min: 5,
            max: 30,
            divisions: 25,
            label: '$tenure yrs',
            onChanged: (v) => setState(() => _tenureYears = v.roundToDouble()),
          ),
          const SizedBox(height: 6),
          _AmountRow(label: 'Loan Amount', value: formatINR(principal)),
          _AmountRow(label: 'Total Interest', value: formatINR(totalInterest)),
          _AmountRow(label: 'Total Payable', value: formatINR(totalPayable), emphasize: true),
          const SizedBox(height: 8),
          const Text(
            'He EMI fakt estimate aahe. Actual EMI bank chi interest rate, processing fee aani eligibility var depend aste.',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _sliderLabel(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.navy))),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.goldDeep)),
        ],
      ),
    );
  }

  static String _trim(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

class _SimilarProperties extends ConsumerWidget {
  const _SimilarProperties({required this.propertyId});
  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(similarPropertiesProvider(propertyId));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Similar Properties', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17, color: AppColors.navy))),
                Text('${items.length} options', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 11),
            SizedBox(
              height: 228,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return RepaintBoundary(
                    child: CompactPropertyCard(
                    property: item,
                    width: context.isTablet ? 260.0 : 220.0,
                    imageHeight: 114,
                    onTap: () => context.push('/property/${item.id}'),
                  ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
