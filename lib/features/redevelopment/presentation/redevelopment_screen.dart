import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/whatsapp_messages.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../data/models/lead.dart';
import '../../../data/models/lead_request.dart';
import '../../../state/auth_providers.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../auth/application/auth_actions.dart';
import '../../contact/application/contact_actions.dart';

class RedevelopmentScreen extends ConsumerStatefulWidget {
  const RedevelopmentScreen({super.key});

  @override
  ConsumerState<RedevelopmentScreen> createState() => _RedevelopmentScreenState();
}

class _RedevelopmentScreenState extends ConsumerState<RedevelopmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _societyName = TextEditingController();
  final _fullAddress = TextEditingController();
  final _totalFlats = TextEditingController();
  final _plotArea = TextEditingController();
  final _buildingAge = TextEditingController();
  final _numberOfBuildings = TextEditingController();
  final _contactName = TextEditingController();
  final _additional = TextEditingController();
  String? _location;
  bool _submitting = false;
  bool _prefilled = false;

  @override
  void dispose() {
    for (final c in [_societyName, _fullAddress, _totalFlats, _plotArea, _buildingAge, _numberOfBuildings, _contactName, _additional]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAppSnack('Form madhe highlighted fields check kara.', isError: true);
      return;
    }
    if (_location == null || _location!.trim().isEmpty) {
      showAppSnack('Society cha location select kara.', isError: true);
      return;
    }
    final profile = await requireVerifiedUser(
      context,
      ref,
      reason: 'FREE redevelopment proposal request pathavne sathi mobile verify kara.',
    );
    if (profile == null || !mounted) return;

    final request = RedevelopmentRequest(
      societyName: _societyName.text.trim(),
      location: _location!.trim(),
      fullAddress: _fullAddress.text.trim(),
      totalFlats: parseIntOrNull(_totalFlats.text) ?? 0,
      plotArea: parseIntOrNull(_plotArea.text) ?? 0,
      buildingAge: parseIntOrNull(_buildingAge.text),
      numberOfBuildings: parseIntOrNull(_numberOfBuildings.text) ?? 1,
      contactName: _contactName.text.trim(),
      mobile: profile.phoneNumber,
      additionalRequirements: _additional.text.trim(),
    );
    final leadRepo = ref.read(leadRepositoryProvider);
    final leadId = leadRepo.newLeadId();
    final message = WhatsAppMessages.redevelopment(request, profile, leadId);

    setState(() => _submitting = true);
    try {
      await leadRepo.createRedevelopmentLead(user: profile, request: request, message: message, leadIdOverride: leadId);
      ref.read(analyticsServiceProvider).logLeadStarted(LeadType.redevelopment);
      if (!mounted) return;
      setState(() => _submitting = false);
      await showEnquiryResultSheet(
        context,
        title: 'Redevelopment Request Submit Zali',
        message: message,
        leadId: leadId,
        launched: false,
        note: 'Tumchi FREE redevelopment proposal request save zali aahe. Rohit ki team aapse contact karegi. Pahijel tar WhatsApp var details pathavu shakta.',
      );
      if (!mounted) return;
      _resetForm(profile.name);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack('Request submit nahi zali: ${friendlyError(error)}', isError: true);
    }
  }

  void _resetForm(String name) {
    _formKey.currentState?.reset();
    for (final c in [_societyName, _fullAddress, _totalFlats, _plotArea, _buildingAge, _numberOfBuildings, _additional]) {
      c.clear();
    }
    _contactName.text = name;
    setState(() => _location = null);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final config = ref.watch(effectiveConfigProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Redevelopment')),
        body: EmptyState(
          icon: Icons.autorenew_rounded,
          title: 'FREE Redevelopment Proposal',
          message: 'Tumchi society che redevelopment sathi proposal request pathavne sathi mobile OTP madun verify kara.',
          actionLabel: 'Mobile OTP madun Login',
          onAction: () => openLoginAction(context, ref, reason: 'Redevelopment proposal request pathavne sathi mobile verify kara.'),
        ),
      );
    }

    if (!_prefilled && profile != null) {
      _prefilled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_contactName.text.trim().isEmpty && profile.name.trim().isNotEmpty) {
          _contactName.text = profile.name.trim();
        }
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Redevelopment')),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: AppButton(
              label: 'Request FREE Proposal',
              icon: Icons.send_rounded,
              isLoading: _submitting,
              height: 52,
              onPressed: _submitting ? null : _submit,
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(context.horizontalPadding, 14, context.horizontalPadding, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(30), border: Border.all(color: AppColors.gold.withValues(alpha: 0.35))),
                      child: const Text('FREE REDEVELOPMENT PROPOSAL', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 9.5, letterSpacing: 1.1, color: Color(0xFFFFE27A))),
                    ),
                    const SizedBox(height: 10),
                    const Text('Juni society la nava jeevan dya', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 19, color: Colors.white, height: 1.28)),
                    const SizedBox(height: 6),
                    Text(
                      'Tumchi society chi basic details share kara. Rohit ki team feasibility review karun tumhala FREE proposal var discuss karegi.',
                      style: TextStyle(fontSize: 12.5, height: 1.55, color: Colors.white.withValues(alpha: 0.76)),
                    ),
                    const SizedBox(height: 12),
                    const _StepRow(number: '1', text: 'Society details share kara'),
                    const _StepRow(number: '2', text: 'Feasibility aani redevelopment potential review'),
                    const _StepRow(number: '3', text: 'FREE proposal var discussion'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Society Details',
                icon: Icons.apartment_rounded,
                children: [
                  TextFormField(
                    controller: _societyName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    validator: (v) => Validators.required(v, field: 'Society name'),
                    decoration: const InputDecoration(labelText: 'Society Name *', hintText: 'e.g. Shree Ganesh CHS', prefixIcon: Icon(Icons.apartment_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Location *',
                    value: _location,
                    hint: 'Select locality',
                    prefixIcon: Icons.location_on_outlined,
                    items: config.locationNames.map((l) => DropdownMenuItem(value: l, child: Text('$l (${config.regionFor(l)})'))).toList(),
                    onChanged: (v) => setState(() => _location = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _fullAddress,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    maxLength: 250,
                    validator: (v) => Validators.required(v, field: 'Full address'),
                    decoration: const InputDecoration(labelText: 'Full Address *', hintText: 'Society address, landmark, Pune', alignLabelWithHint: true, prefixIcon: Icon(Icons.map_outlined, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _totalFlats,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                          validator: (v) => Validators.positiveInt(v, field: 'Total flats', min: 4, max: 1000),
                          decoration: const InputDecoration(labelText: 'Total Flats *', hintText: 'e.g. 24', prefixIcon: Icon(Icons.door_front_door_outlined, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _numberOfBuildings,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                          validator: (v) => Validators.positiveInt(v, field: 'Buildings', min: 1, max: 50),
                          decoration: const InputDecoration(labelText: 'Buildings *', hintText: 'e.g. 2', prefixIcon: Icon(Icons.business_rounded, size: 20)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _plotArea,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                          validator: (v) => Validators.positiveInt(v, field: 'Plot area', min: 500, max: 1000000),
                          decoration: const InputDecoration(labelText: 'Plot Area (sq.ft.) *', hintText: 'e.g. 12000', prefixIcon: Icon(Icons.square_foot_rounded, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _buildingAge,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                          validator: (v) => Validators.optionalPositiveInt(v, field: 'Building age', max: 150),
                          decoration: const InputDecoration(labelText: 'Building Age (yrs)', hintText: 'e.g. 35', prefixIcon: Icon(Icons.history_rounded, size: 20)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Contact Details',
                icon: Icons.person_outline_rounded,
                children: [
                  TextFormField(
                    controller: _contactName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 60,
                    validator: Validators.name,
                    decoration: const InputDecoration(labelText: 'Contact Person Name *', prefixIcon: Icon(Icons.person_outline_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  VerifiedMobileBox(phoneE164: user.phoneNumber),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _additional,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 3,
                    maxLength: 500,
                    validator: (v) => Validators.optionalText(v, max: 500),
                    decoration: const InputDecoration(labelText: 'Additional Requirements (optional)', hintText: 'e.g. desired carpet area, parking, timeline…', alignLabelWithHint: true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 15, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Proposal request bilkul FREE aahe. Kuthlihi final decision lene madun pehle tumhi tumche society members aani legal advisor madun discuss karu shakta.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: context.sp(20),
            height: context.sp(20),
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
            child: Text(number, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 10, color: AppColors.navy)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.86), fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
