import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/whatsapp_messages.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/property.dart';
import '../../../data/models/user_listing.dart';
import '../../../state/auth_providers.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../auth/application/auth_actions.dart';
import '../../contact/application/contact_actions.dart';

const _amenityOptions = [
  'Lift',
  'Covered Parking',
  '24x7 Security',
  'Power Backup',
  'Gym',
  'Swimming Pool',
  'Clubhouse',
  'Garden / Park',
  'Kids Play Area',
  'CCTV',
  'Gated Society',
  'Water Supply',
  'Visitor Parking',
  'Fire Safety',
];

const _facingOptions = ['East', 'West', 'North', 'South', 'North-East', 'North-West', 'South-East', 'South-West'];

class ListPropertyScreen extends ConsumerStatefulWidget {
  const ListPropertyScreen({super.key});

  @override
  ConsumerState<ListPropertyScreen> createState() => _ListPropertyScreenState();
}

class _ListPropertyScreenState extends ConsumerState<ListPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ownerName = TextEditingController();
  final _additionalContact = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _projectName = TextEditingController();
  final _address = TextEditingController();
  final _carpetArea = TextEditingController();
  final _builtUpArea = TextEditingController();
  final _floor = TextEditingController();
  final _totalFloors = TextEditingController();
  final _price = TextEditingController();
  final _rera = TextEditingController();

  String _transactionType = TransactionType.buy;
  String _category = PropertyCategory.residential;
  String _propertyType = PropertyType.flat;
  String? _location;
  int _bhk = 2;
  String _facing = 'East';
  String _furnishing = Furnishing.unfurnished;
  String _parking = Parking.open;
  String _possession = PossessionStatus.ready;
  final Set<String> _amenities = {};
  final List<XFile> _images = [];
  bool _submitting = false;
  double _progress = 0;
  bool _prefilled = false;

  @override
  void dispose() {
    for (final c in [_ownerName, _additionalContact, _title, _description, _projectName, _address, _carpetArea, _builtUpArea, _floor, _totalFloors, _price, _rera]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages({required bool camera}) async {
    final remaining = AppConstants.maxListingImages - _images.length;
    if (remaining <= 0) {
      showAppSnack('Maximum ${AppConstants.maxListingImages} photos add karu shakta.');
      return;
    }
    try {
      final picker = ImagePicker();
      final List<XFile> picked;
      if (camera) {
        final shot = await picker.pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 80);
        picked = shot == null ? const [] : [shot];
      } else {
        picked = await picker.pickMultiImage(maxWidth: 1600, imageQuality: 80);
      }
      if (picked.isEmpty || !mounted) return;
      final accepted = <XFile>[];
      var tooLarge = false;
      for (final file in picked) {
        if (accepted.length >= remaining) break;
        final size = await file.length();
        if (size > AppConstants.maxImageBytes) {
          tooLarge = true;
          continue;
        }
        accepted.add(file);
      }
      setState(() => _images.addAll(accepted));
      if (tooLarge) showAppSnack('5 MB madun badi photos skip kelya aahet.', isError: true);
    } catch (error) {
      if (mounted) showAppSnack('Photo pick hou shakli nahi: ${friendlyError(error)}', isError: true);
    }
  }

  String? _optionalNonNegative(String? value, {required String field, int? max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = int.tryParse(v);
    if (parsed == null) return '$field madhe fakt numbers takva.';
    if (parsed < 0) return '$field negative nahi ho shakto.';
    if (max != null && parsed > max) return '$field $max madun jasta nahi ho shakto.';
    return null;
  }

  String? _optionalContact(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (!RegExp(r'^[0-9+\-\s]{10,16}$').hasMatch(v)) return 'Barobar contact number takva.';
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAppSnack('Form madhe highlighted fields check kara.', isError: true);
      return;
    }
    if (_location == null || _location!.trim().isEmpty) {
      showAppSnack('Location select kara.', isError: true);
      return;
    }
    if (_images.isEmpty) {
      showAppSnack('Kamit kami 1 property photo add kara.', isError: true);
      return;
    }
    final profile = await requireVerifiedUser(
      context,
      ref,
      reason: 'Property list karne sathi mobile verify kara. Tumcha verified number hi owner contact hoil.',
    );
    if (profile == null || !mounted) return;

    final config = ref.read(effectiveConfigProvider);
    final region = config.regionFor(_location!);
    final listingId = ref.read(listingRepositoryProvider).newListingId();
    final property = Property(
      id: '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      propertyType: _propertyType,
      category: _category,
      transactionType: _transactionType,
      price: parseIntOrNull(_price.text) ?? 0,
      location: _location!.trim(),
      region: region,
      address: _address.text.trim(),
      bhk: _category == PropertyCategory.plot ? 0 : _bhk,
      carpetArea: parseIntOrNull(_carpetArea.text) ?? 0,
      builtUpArea: parseIntOrNull(_builtUpArea.text),
      floor: parseIntOrNull(_floor.text),
      totalFloors: parseIntOrNull(_totalFloors.text),
      facing: _facing,
      furnishing: _furnishing,
      parking: _parking,
      amenities: _amenities.toList(),
      possessionStatus: _possession,
      projectName: _projectName.text.trim(),
      mahaReraNumber: _rera.text.trim(),
      verificationStatus: VerificationStatus.ownerSubmitted,
      availabilityStatus: AvailabilityStatus.available,
      ownerId: profile.uid,
      createdBy: profile.uid,
    );
    final ownerName = _ownerName.text.trim().isEmpty ? profile.name : _ownerName.text.trim();
    final tempListing = UserListing(
      id: listingId,
      userId: profile.uid,
      ownerName: ownerName,
      verifiedMobileNumber: profile.phoneNumber,
      additionalContact: _additionalContact.text.trim(),
      propertyDetails: property,
      images: const [],
    );
    final message = WhatsAppMessages.listingSubmission(tempListing, profile);

    setState(() {
      _submitting = true;
      _progress = 0;
    });
    try {
      final listing = await ref.read(listingRepositoryProvider).submitListing(
            user: profile,
            ownerName: ownerName,
            verifiedMobileNumber: profile.phoneNumber,
            additionalContact: _additionalContact.text.trim(),
            propertyDetails: property,
            images: List<XFile>.from(_images),
            leadMessage: message,
            listingIdOverride: listingId,
            onProgress: (p) {
              if (mounted) setState(() => _progress = p.clamp(0.0, 1.0));
            },
          );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _progress = 0;
      });
      await showEnquiryResultSheet(
        context,
        title: 'Listing Submit Zali',
        message: message,
        leadId: listing.id,
        launched: false,
        note: 'Tumchi property admin review sathi pathav di geli aahe. Approve hone var to app var live hoil aani tumhala notification milel. Pahijel tar WhatsApp var details pathavu shakta.',
      );
      if (!mounted) return;
      _resetForm();
      context.push('/my-listings');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _progress = 0;
      });
      showAppSnack('Listing submit nahi zali: ${friendlyError(error)}', isError: true);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    for (final c in [_title, _description, _projectName, _address, _carpetArea, _builtUpArea, _floor, _totalFloors, _price, _rera, _additionalContact]) {
      c.clear();
    }
    setState(() {
      _transactionType = TransactionType.buy;
      _category = PropertyCategory.residential;
      _propertyType = PropertyType.flat;
      _location = null;
      _bhk = 2;
      _facing = 'East';
      _furnishing = Furnishing.unfurnished;
      _parking = Parking.open;
      _possession = PossessionStatus.ready;
      _amenities.clear();
      _images.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentUserProfileProvider).value;
    final config = ref.watch(effectiveConfigProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('List Property')),
        body: EmptyState(
          icon: Icons.add_home_outlined,
          title: 'Tumchi property FREE list kara',
          message: 'Property list karne sathi pehle mobile OTP madun verify kara. Tumcha verified number hi owner contact hoil.',
          actionLabel: 'Mobile OTP madun Login',
          onAction: () => openLoginAction(context, ref, reason: 'Property list karne sathi mobile verify kara.'),
        ),
      );
    }

    if (!_prefilled && profile != null) {
      _prefilled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_ownerName.text.trim().isEmpty && profile.name.trim().isNotEmpty) {
          _ownerName.text = profile.name.trim();
        }
      });
    }

    final categories = config.activeCategories;
    if (!categories.any((c) => c.id == _category) && categories.isNotEmpty) {
      _category = categories.first.id;
      final types = PropertyType.forCategory(_category);
      if (!types.contains(_propertyType)) _propertyType = types.first;
    }
    final types = PropertyType.forCategory(_category);
    final isPlot = _category == PropertyCategory.plot;
    final isRent = _transactionType == TransactionType.rent;

    return Scaffold(
      appBar: AppBar(title: const Text('List Property')),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_submitting) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: _progress, minHeight: 5, backgroundColor: const Color(0xFFE6EAF1)),
                  ),
                  const SizedBox(height: 8),
                ],
                AppButton(
                  label: _submitting ? 'Upload hot aahe… ${(_progress * 100).round()}%' : 'Submit Listing for Review',
                  icon: Icons.cloud_upload_outlined,
                  isLoading: _submitting,
                  height: 52,
                  onPressed: _submitting ? null : _submit,
                ),
              ],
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
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded, size: 18, color: AppColors.goldBright),
                        SizedBox(width: 6),
                        Text('100% FREE LISTING', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11, letterSpacing: 1.1, color: AppColors.goldBright)),
                      ],
                    ),
                    const SizedBox(height: 7),
                    const Text('Tumchi property Rohit Properties var list kara', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 17, color: Colors.white, height: 1.3)),
                    const SizedBox(height: 5),
                    Text(
                      'Admin review nantar listing app var live hoil. Tumcha verified mobile number hi owner contact hoil — kuthlihi extra number chi garaj nahi.',
                      style: TextStyle(fontSize: 12, height: 1.5, color: Colors.white.withValues(alpha: 0.74)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _FormSection(
                title: 'Owner Details',
                icon: Icons.person_outline_rounded,
                children: [
                  TextFormField(
                    controller: _ownerName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 60,
                    validator: Validators.name,
                    decoration: const InputDecoration(labelText: 'Owner Name *', prefixIcon: Icon(Icons.person_outline_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(color: const Color(0xFFF1F5FB), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded, size: 19, color: AppColors.success),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Verified Mobile Number', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 1),
                              Text(formatPhoneDisplay(user.phoneNumber), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                            ],
                          ),
                        ),
                        const StatusPill(label: 'Verified', color: AppColors.success, icon: Icons.check_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _additionalContact,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: _optionalContact,
                    decoration: const InputDecoration(labelText: 'Additional Contact (optional)', hintText: 'e.g. 9876543210', prefixIcon: Icon(Icons.phone_outlined, size: 20)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _FormSection(
                title: 'Property Details',
                icon: Icons.home_work_outlined,
                children: [
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    validator: Validators.title,
                    decoration: const InputDecoration(labelText: 'Property Title *', hintText: 'e.g. 3 BHK Premium Flat in Wakad', prefixIcon: Icon(Icons.title_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 4,
                    maxLength: 1500,
                    validator: (v) => Validators.description(v, min: 20),
                    decoration: const InputDecoration(labelText: 'Description *', hintText: 'Property ki highlights, condition, nearby landmarks…', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 4),
                  const _FieldLabel('I want to'),
                  Row(
                    children: [
                      Expanded(child: _ChoiceBox(label: 'Sell', selected: !isRent, onTap: () => setState(() => _transactionType = TransactionType.buy))),
                      const SizedBox(width: 10),
                      Expanded(child: _ChoiceBox(label: 'Rent Out', selected: isRent, onTap: () => setState(() => _transactionType = TransactionType.rent))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Property Category *',
                    value: _category,
                    prefixIcon: Icons.category_outlined,
                    items: categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.label))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _category = v;
                        final nextTypes = PropertyType.forCategory(v);
                        if (!nextTypes.contains(_propertyType)) _propertyType = nextTypes.first;
                        if (v == PropertyCategory.plot) _bhk = 0;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Property Type *',
                    value: _propertyType,
                    prefixIcon: Icons.apartment_outlined,
                    items: types.map((t) => DropdownMenuItem(value: t, child: Text(PropertyType.label(t)))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _propertyType = v);
                    },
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
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    maxLength: 250,
                    validator: (v) => Validators.required(v, field: 'Full address'),
                    decoration: const InputDecoration(labelText: 'Full Address *', hintText: 'Building, street, landmark, Pune', alignLabelWithHint: true, prefixIcon: Icon(Icons.map_outlined, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _projectName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 80,
                    validator: (v) => Validators.optionalText(v, max: 80),
                    decoration: const InputDecoration(labelText: 'Project / Society Name (optional)', prefixIcon: Icon(Icons.apartment_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  if (!isPlot) ...[
                    AppDropdown<int>(
                      label: 'BHK Configuration',
                      value: _bhk,
                      prefixIcon: Icons.bed_outlined,
                      items: const [1, 2, 3, 4, 5].map((b) => DropdownMenuItem(value: b, child: Text('$b BHK'))).toList(),
                      onChanged: (v) => setState(() => _bhk = v ?? 2),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _carpetArea,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                          validator: (v) => Validators.positiveInt(v, field: 'Carpet area', min: 50, max: 200000),
                          decoration: const InputDecoration(labelText: 'Carpet Area (sq.ft.) *', prefixIcon: Icon(Icons.square_foot_rounded, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _builtUpArea,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                          validator: (v) => Validators.optionalPositiveInt(v, field: 'Built-up area', max: 300000),
                          decoration: const InputDecoration(labelText: 'Built-up (sq.ft.)', prefixIcon: Icon(Icons.aspect_ratio_rounded, size: 20)),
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
                          controller: _floor,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                          validator: (v) => _optionalNonNegative(v, field: 'Floor', max: 200),
                          decoration: const InputDecoration(labelText: 'Floor (0 = Ground)', prefixIcon: Icon(Icons.stairs_rounded, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _totalFloors,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                          validator: (v) => Validators.optionalPositiveInt(v, field: 'Total floors', max: 200),
                          decoration: const InputDecoration(labelText: 'Total Floors', prefixIcon: Icon(Icons.layers_outlined, size: 20)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Facing',
                    value: _facing,
                    prefixIcon: Icons.explore_outlined,
                    items: _facingOptions.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                    onChanged: (v) => setState(() => _facing = v ?? 'East'),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Furnishing',
                    value: _furnishing,
                    prefixIcon: Icons.chair_outlined,
                    items: Furnishing.values.map((f) => DropdownMenuItem(value: f, child: Text(Furnishing.label(f)))).toList(),
                    onChanged: (v) => setState(() => _furnishing = v ?? Furnishing.unfurnished),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Parking',
                    value: _parking,
                    prefixIcon: Icons.local_parking_rounded,
                    items: Parking.values.map((p) => DropdownMenuItem(value: p, child: Text(Parking.label(p)))).toList(),
                    onChanged: (v) => setState(() => _parking = v ?? Parking.none),
                  ),
                  const SizedBox(height: 12),
                  const _FieldLabel('Possession Status'),
                  Row(
                    children: [
                      Expanded(child: _ChoiceBox(label: 'Ready', selected: _possession == PossessionStatus.ready, onTap: () => setState(() => _possession = PossessionStatus.ready))),
                      const SizedBox(width: 10),
                      Expanded(child: _ChoiceBox(label: 'Under Construction', selected: _possession == PossessionStatus.underConstruction, onTap: () => setState(() => _possession = PossessionStatus.underConstruction))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    validator: isRent ? Validators.monthlyRent : Validators.price,
                    decoration: InputDecoration(
                      labelText: isRent ? 'Monthly Rent (₹) *' : 'Expected Price (₹) *',
                      hintText: isRent ? 'e.g. 25000' : 'e.g. 8500000',
                      prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 20),
                      helperText: parseIntOrNull(_price.text) != null ? formatINR(parseIntOrNull(_price.text)) : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rera,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    validator: Validators.rera,
                    decoration: const InputDecoration(labelText: 'MahaRERA Number (optional)', hintText: 'e.g. P52100012345', prefixIcon: Icon(Icons.verified_outlined, size: 20)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _FormSection(
                title: 'Amenities',
                icon: Icons.auto_awesome_outlined,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _amenityOptions.map((a) {
                      final selected = _amenities.contains(a);
                      return FilterChip(
                        label: Text(a),
                        selected: selected,
                        onSelected: (_) => setState(() => selected ? _amenities.remove(a) : _amenities.add(a)),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _FormSection(
                title: 'Property Photos *',
                icon: Icons.photo_library_outlined,
                children: [
                  Text(
                    '${_images.length}/${AppConstants.maxListingImages} photos added. Pehli photo cover photo hoil. Pratyek photo 5 MB madun chhoti honi pahije.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      ..._images.asMap().entries.map(
                            (entry) => Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.file(File(entry.value.path), width: context.sp(88), height: context.sp(88), fit: BoxFit.cover),
                                ),
                                if (entry.key == 0)
                                  Positioned(
                                    left: 5,
                                    bottom: 5,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(6)),
                                      child: const Text('Cover', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.navy)),
                                    ),
                                  ),
                                Positioned(
                                  top: -7,
                                  right: -7,
                                  child: Semantics(
                                    button: true,
                                    label: 'Remove photo',
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: _submitting ? null : () => setState(() => _images.removeAt(entry.key)),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                                        child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      if (_images.length < AppConstants.maxListingImages) ...[
                        _AddPhotoTile(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: _submitting ? null : () => _pickImages(camera: false)),
                        _AddPhotoTile(icon: Icons.photo_camera_outlined, label: 'Camera', onTap: _submitting ? null : () => _pickImages(camera: true)),
                      ],
                    ],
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
                      'Submit karne var tumhi confirm kartat ki di geli mahiti barobar aahe aani property list karne cha adhikaar tumchya kade aahe. Admin approval nantar listing live hoil.',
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

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(15),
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
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.navy)),
    );
  }
}

class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 46,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : AppColors.inputFill,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: selected ? AppColors.navy : AppColors.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: selected ? Colors.white : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFD3DBE7))),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: AppColors.royal),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 10.5, color: AppColors.navy)),
          ],
        ),
      ),
    );
  }
}
