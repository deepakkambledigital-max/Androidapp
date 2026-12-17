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

const _roadWidthOptions = ['Less than 30 ft', '30–40 ft', '40–60 ft', '60–80 ft', '80+ ft'];
const _landTypeOptions = ['Residential (NA)', 'Agricultural', 'Commercial', 'Mixed Use', 'Industrial'];
const _ownershipOptions = ['Single Owner', 'Joint Family Ownership', 'Partnership / Firm', 'Company', 'Society / Trust', 'Under Transfer'];
const _structuresOptions = ['Vacant Land', 'Old Residential Building', 'Old Bungalow', 'Commercial Structure', 'Other'];

class JointVentureScreen extends ConsumerStatefulWidget {
  const JointVentureScreen({super.key});

  @override
  ConsumerState<JointVentureScreen> createState() => _JointVentureScreenState();
}

class _JointVentureScreenState extends ConsumerState<JointVentureScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullAddress = TextEditingController();
  final _plotArea = TextEditingController();
  final _contactName = TextEditingController();
  final _additional = TextEditingController();
  String? _plotLocation;
  String _roadWidth = _roadWidthOptions[1];
  String _landType = _landTypeOptions[0];
  String _ownership = _ownershipOptions[0];
  String _structures = _structuresOptions[0];
  bool _submitting = false;
  bool _prefilled = false;

  @override
  void dispose() {
    for (final c in [_fullAddress, _plotArea, _contactName, _additional]) {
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
    if (_plotLocation == null || _plotLocation!.trim().isEmpty) {
      showAppSnack('Plot cha location select kara.', isError: true);
      return;
    }
    final profile = await requireVerifiedUser(
      context,
      ref,
      reason: 'Joint Venture proposal submit karne sathi mobile verify kara.',
    );
    if (profile == null || !mounted) return;

    final request = JointVentureRequest(
      plotLocation: _plotLocation!.trim(),
      fullAddress: _fullAddress.text.trim(),
      plotArea: parseIntOrNull(_plotArea.text) ?? 0,
      roadWidth: _roadWidth,
      landType: _landType,
      ownershipStatus: _ownership,
      existingStructures: _structures,
      contactName: _contactName.text.trim(),
      mobile: profile.phoneNumber,
      additionalInformation: _additional.text.trim(),
    );
    final leadRepo = ref.read(leadRepositoryProvider);
    final leadId = leadRepo.newLeadId();
    final message = WhatsAppMessages.jointVenture(request, profile, leadId);

    setState(() => _submitting = true);
    try {
      await leadRepo.createJointVentureLead(user: profile, request: request, message: message, leadIdOverride: leadId);
      ref.read(analyticsServiceProvider).logLeadStarted(LeadType.jointVenture);
      if (!mounted) return;
      setState(() => _submitting = false);
      await showEnquiryResultSheet(
        context,
        title: 'Joint Venture Proposal Submit Zala',
        message: message,
        leadId: leadId,
        launched: false,
        note: 'Tumchi Joint Venture proposal request save zali aahe. Rohit ki team tumchi zameen cha development potential evaluate karun aapse contact karegi. Pahijel tar WhatsApp var details pathavu shakta.',
      );
      if (!mounted) return;
      _resetForm(profile.name);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnack('Proposal submit nahi zala: ${friendlyError(error)}', isError: true);
    }
  }

  void _resetForm(String name) {
    _formKey.currentState?.reset();
    for (final c in [_fullAddress, _plotArea, _additional]) {
      c.clear();
    }
    _contactName.text = name;
    setState(() {
      _plotLocation = null;
      _roadWidth = _roadWidthOptions[1];
      _landType = _landTypeOptions[0];
      _ownership = _ownershipOptions[0];
      _structures = _structuresOptions[0];
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final config = ref.watch(effectiveConfigProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Joint Venture')),
        body: EmptyState(
          icon: Icons.handshake_rounded,
          title: 'Joint Venture Proposal',
          message: 'Tumchi zameen che development sathi proposal submit karne sathi mobile OTP madun verify kara.',
          actionLabel: 'Mobile OTP madun Login',
          onAction: () => openLoginAction(context, ref, reason: 'Joint Venture proposal submit karne sathi mobile verify kara.'),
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
      appBar: AppBar(title: const Text('Joint Venture')),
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
              label: 'Submit Joint Venture Proposal',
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
                      child: const Text('JOINT VENTURE PROPOSAL', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 9.5, letterSpacing: 1.1, color: Color(0xFFFFE27A))),
                    ),
                    const SizedBox(height: 10),
                    const Text('Tumchi zameen, hamari development expertise', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 19, color: Colors.white, height: 1.28)),
                    const SizedBox(height: 6),
                    Text(
                      'Tumche plot ki details share kara. Rohit ki team location, road access aani development potential evaluate karun aapse contact karegi.',
                      style: TextStyle(fontSize: 12.5, height: 1.55, color: Colors.white.withValues(alpha: 0.76)),
                    ),
                    const SizedBox(height: 12),
                    const _JvPoint(icon: Icons.landscape_rounded, text: 'Residential, commercial kiva agricultural land'),
                    const _JvPoint(icon: Icons.handshake_rounded, text: 'Transparent joint development discussion'),
                    const _JvPoint(icon: Icons.support_agent_rounded, text: 'Pratyek proposal ki personal review'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Land Details',
                icon: Icons.landscape_outlined,
                children: [
                  AppDropdown<String>(
                    label: 'Plot Location *',
                    value: _plotLocation,
                    hint: 'Select locality',
                    prefixIcon: Icons.location_on_outlined,
                    items: config.locationNames.map((l) => DropdownMenuItem(value: l, child: Text('$l (${config.regionFor(l)})'))).toList(),
                    onChanged: (v) => setState(() => _plotLocation = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _fullAddress,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    maxLength: 250,
                    validator: (v) => Validators.required(v, field: 'Full address'),
                    decoration: const InputDecoration(labelText: 'Full Address *', hintText: 'Survey / gat number, village, landmark, Pune', alignLabelWithHint: true, prefixIcon: Icon(Icons.map_outlined, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _plotArea,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                    validator: (v) => Validators.positiveInt(v, field: 'Plot area', min: 500, max: 10000000),
                    decoration: const InputDecoration(labelText: 'Plot Area (sq.ft.) *', hintText: 'e.g. 20000', prefixIcon: Icon(Icons.square_foot_rounded, size: 20)),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Road Width',
                    value: _roadWidth,
                    prefixIcon: Icons.add_road_rounded,
                    items: _roadWidthOptions.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (v) => setState(() => _roadWidth = v ?? _roadWidthOptions[1]),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Land Type',
                    value: _landType,
                    prefixIcon: Icons.terrain_rounded,
                    items: _landTypeOptions.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() => _landType = v ?? _landTypeOptions[0]),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Ownership Status',
                    value: _ownership,
                    prefixIcon: Icons.gavel_rounded,
                    items: _ownershipOptions.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                    onChanged: (v) => setState(() => _ownership = v ?? _ownershipOptions[0]),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Existing Structures',
                    value: _structures,
                    prefixIcon: Icons.home_outlined,
                    items: _structuresOptions.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => _structures = v ?? _structuresOptions[0]),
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
                    decoration: const InputDecoration(labelText: 'Owner / Contact Name *', prefixIcon: Icon(Icons.person_outline_rounded, size: 20), counterText: ''),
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
                    decoration: const InputDecoration(labelText: 'Additional Information (optional)', hintText: 'e.g. clear title status, expected terms, timeline…', alignLabelWithHint: true),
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
                      'Proposal submit karne FREE aahe aani kuthlihi obligation nahi banata. Final terms hamesha written agreement madun tay hotil.',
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

class _JvPoint extends StatelessWidget {
  const _JvPoint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.goldBright),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.86), fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
