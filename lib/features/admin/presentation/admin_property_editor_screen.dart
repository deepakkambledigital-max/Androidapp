import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/property.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';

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
const _regions = ['PCMC', 'PMC'];

class AdminPropertyEditorScreen extends ConsumerStatefulWidget {
  const AdminPropertyEditorScreen({super.key, this.existing});
  final Property? existing;

  @override
  ConsumerState<AdminPropertyEditorScreen> createState() => _AdminPropertyEditorScreenState();
}

class _AdminPropertyEditorScreenState extends ConsumerState<AdminPropertyEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _projectName;
  late final TextEditingController _address;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _carpetArea;
  late final TextEditingController _builtUpArea;
  late final TextEditingController _floor;
  late final TextEditingController _totalFloors;
  late final TextEditingController _price;
  late final TextEditingController _rera;

  late String _transactionType;
  late String _category;
  late String _propertyType;
  String? _location;
  late String _region;
  late int _bhk;
  late String _facing;
  late String _furnishing;
  late String _parking;
  late String _possession;
  late String _verificationStatus;
  late String _availabilityStatus;
  late bool _isFeatured;
  late Set<String> _amenities;
  final List<String> _existingImages = [];
  final List<XFile> _newImages = [];
  final List<String> _removedUrls = [];
  bool _saving = false;
  double _progress = 0;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    final config = ref.read(effectiveConfigProvider);
    _title = TextEditingController(text: p?.title ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _projectName = TextEditingController(text: p?.projectName ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _latitude = TextEditingController(text: p?.latitude?.toString() ?? '');
    _longitude = TextEditingController(text: p?.longitude?.toString() ?? '');
    _carpetArea = TextEditingController(text: p == null || p.carpetArea == 0 ? '' : '${p.carpetArea}');
    _builtUpArea = TextEditingController(text: p?.builtUpArea?.toString() ?? '');
    _floor = TextEditingController(text: p?.floor?.toString() ?? '');
    _totalFloors = TextEditingController(text: p?.totalFloors?.toString() ?? '');
    _price = TextEditingController(text: p == null || p.price == 0 ? '' : '${p.price}');
    _rera = TextEditingController(text: p?.mahaReraNumber ?? '');
    _transactionType = p?.transactionType ?? TransactionType.buy;
    _category = p?.category ?? PropertyCategory.residential;
    _propertyType = p?.propertyType ?? PropertyType.flat;
    _location = (p?.location.trim().isNotEmpty ?? false) ? p!.location : null;
    final derivedRegion = (p?.region.trim().isNotEmpty ?? false) ? p!.region : config.regionFor(_location ?? '');
    _region = _regions.contains(derivedRegion) ? derivedRegion : 'PCMC';
    _bhk = p?.bhk ?? 2;
    _facing = _facingOptions.contains(p?.facing) ? p!.facing : 'East';
    _furnishing = p?.furnishing ?? Furnishing.unfurnished;
    _parking = p?.parking ?? Parking.open;
    _possession = p?.possessionStatus ?? PossessionStatus.ready;
    _verificationStatus = p?.verificationStatus ?? VerificationStatus.ownerSubmitted;
    _availabilityStatus = p?.availabilityStatus ?? AvailabilityStatus.available;
    _isFeatured = p?.isFeatured ?? false;
    _amenities = {...?p?.amenities};
    _existingImages.addAll(p?.images ?? const []);
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _projectName, _address, _latitude, _longitude, _carpetArea, _builtUpArea, _floor, _totalFloors, _price, _rera]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _totalImages => _existingImages.length + _newImages.length;

  String? _optionalNonNegative(String? value, {required String field, int? max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = int.tryParse(v);
    if (parsed == null) return '$field madhe fakt numbers takva.';
    if (parsed < 0) return '$field negative nahi ho shakto.';
    if (max != null && parsed > max) return '$field $max madun jasta nahi ho shakto.';
    return null;
  }

  String? _optionalCoord(String? value, {required double min, required double max, required String field}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = double.tryParse(v);
    if (parsed == null) return '$field madhe barobar number takva.';
    if (parsed < min || parsed > max) return '$field $min madun $max che beech hona pahije.';
    return null;
  }

  Future<void> _addImages({required bool camera}) async {
    final remaining = AppConstants.maxPropertyImages - _totalImages;
    if (remaining <= 0) {
      showAppSnack('Maximum ${AppConstants.maxPropertyImages} photos add karu shakta.');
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
      setState(() => _newImages.addAll(accepted));
      if (tooLarge) showAppSnack('5 MB madun badi photos skip kelya aahet.', isError: true);
    } catch (error) {
      if (mounted) showAppSnack('Photo pick hou shakli nahi: ${friendlyError(error)}', isError: true);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAppSnack('Form madhe highlighted fields check kara.', isError: true);
      return;
    }
    if (_location == null || _location!.trim().isEmpty) {
      showAppSnack('Location select kara.', isError: true);
      return;
    }
    if (_totalImages == 0) {
      showAppSnack('Kamit kami 1 property photo add kara.', isError: true);
      return;
    }
    final lat = parseDoubleOrNull(_latitude.text);
    final lng = parseDoubleOrNull(_longitude.text);
    if ((lat == null) != (lng == null)) {
      showAppSnack('Latitude aani longitude dono takva kiva dono khali chhodein.', isError: true);
      return;
    }
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) {
      showAppSnack('Admin login nahi aahe. Punha login kara.', isError: true);
      return;
    }

    final repo = ref.read(propertyRepositoryProvider);
    final storage = ref.read(storageServiceProvider);
    final id = widget.existing?.id ?? repo.newPropertyId();
    final uploaded = <String>[];

    setState(() {
      _saving = true;
      _progress = 0;
    });
    try {
      for (var i = 0; i < _newImages.length; i++) {
        final x = _newImages[i];
        final rawExt = x.path.contains('.') ? x.path.split('.').last.toLowerCase() : 'jpg';
        final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'jpg' || rawExt == 'jpeg') ? rawExt : 'jpg';
        final url = await storage.uploadFile(
          file: x,
          storagePath: 'properties/$id/img_${DateTime.now().millisecondsSinceEpoch}_$i.$ext',
          onProgress: (p) {
            if (mounted) setState(() => _progress = (i + p) / _newImages.length);
          },
        );
        uploaded.add(url);
      }
      final old = widget.existing;
      final property = Property(
        id: id,
        title: _title.text.trim(),
        description: _description.text.trim(),
        propertyType: _propertyType,
        category: _category,
        transactionType: _transactionType,
        price: parseIntOrNull(_price.text) ?? 0,
        location: _location!.trim(),
        region: _region,
        address: _address.text.trim(),
        latitude: lat,
        longitude: lng,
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
        images: [..._existingImages, ...uploaded],
        mahaReraNumber: _rera.text.trim(),
        verificationStatus: _verificationStatus,
        isFeatured: _isFeatured,
        availabilityStatus: _availabilityStatus,
        createdAt: old?.createdAt,
        updatedAt: old?.updatedAt,
        createdBy: old?.createdBy ?? user.uid,
        ownerId: old?.ownerId ?? '',
        sourceListingId: old?.sourceListingId ?? '',
      );
      if (old == null) {
        await repo.createProperty(property, createdBy: user.uid);
      } else {
        await repo.updateProperty(property);
      }
      if (_removedUrls.isNotEmpty) await storage.deleteAll(_removedUrls);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _progress = 0;
      });
      showAppSnack(
        old == null ? 'Property add zali aani app var live aahe.' : 'Property update zali.',
        isSuccess: true,
      );
      context.pop();
    } catch (error) {
      if (uploaded.isNotEmpty) {
        try {
          await storage.deleteAll(uploaded);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _progress = 0;
      });
      showAppSnack('Property save nahi zali: ${friendlyError(error)}', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(effectiveConfigProvider);
    final isPlot = _category == PropertyCategory.plot;
    final isRent = _transactionType == TransactionType.rent;
    final categories = config.propertyCategories;
    final locationOptions = <String>[
      ...config.locationNames,
      if (_location != null && !config.locationNames.contains(_location)) _location!,
    ];
    final typeOptions = <String>[
      ...PropertyType.forCategory(_category),
      if (!PropertyType.forCategory(_category).contains(_propertyType)) _propertyType,
    ];
    final bhkOptions = <int>[0, 1, 2, 3, 4, 5];
    if (!bhkOptions.contains(_bhk)) bhkOptions.add(_bhk);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Property' : 'Add Property')),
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
                if (_saving) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: _progress, minHeight: 5, backgroundColor: const Color(0xFFE6EAF1)),
                  ),
                  const SizedBox(height: 8),
                ],
                AppButton(
                  label: _saving
                      ? 'Upload hot aahe… ${(_progress * 100).round()}%'
                      : (_isEdit ? 'Save Changes' : 'Add Property'),
                  icon: Icons.save_rounded,
                  isLoading: _saving,
                  height: 52,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormSection(
                title: 'Basic Information',
                icon: Icons.home_work_outlined,
                children: [
                  TextFormField(
                    controller: _title,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    validator: Validators.title,
                    decoration: const InputDecoration(labelText: 'Property Title *', prefixIcon: Icon(Icons.title_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 4,
                    maxLength: 1500,
                    validator: (v) => Validators.description(v, min: 10),
                    decoration: const InputDecoration(labelText: 'Description *', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 4),
                  const FieldLabel('Transaction Type'),
                  Row(
                    children: [
                      Expanded(child: ChoiceBox(label: 'For Sale', selected: !isRent, onTap: () => setState(() => _transactionType = TransactionType.buy))),
                      const SizedBox(width: 10),
                      Expanded(child: ChoiceBox(label: 'For Rent', selected: isRent, onTap: () => setState(() => _transactionType = TransactionType.rent))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Category *',
                    value: _category,
                    prefixIcon: Icons.category_outlined,
                    items: categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.label))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _category = v;
                        final nextTypes = PropertyType.forCategory(v);
                        if (!nextTypes.contains(_propertyType)) _propertyType = nextTypes.first;
                        if (v == PropertyCategory.plot) {
                          _bhk = 0;
                        } else if (_bhk == 0) {
                          _bhk = 1;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Property Type *',
                    value: _propertyType,
                    prefixIcon: Icons.apartment_outlined,
                    items: typeOptions.map((t) => DropdownMenuItem(value: t, child: Text(PropertyType.label(t)))).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _propertyType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    validator: isRent ? Validators.monthlyRent : Validators.price,
                    decoration: InputDecoration(
                      labelText: isRent ? 'Monthly Rent (₹) *' : 'Price (₹) *',
                      prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 20),
                      helperText: parseIntOrNull(_price.text) != null ? formatINR(parseIntOrNull(_price.text)) : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Location',
                icon: Icons.location_on_outlined,
                children: [
                  AppDropdown<String>(
                    label: 'Locality *',
                    value: _location,
                    hint: 'Select locality',
                    prefixIcon: Icons.location_on_outlined,
                    items: locationOptions.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                    onChanged: (v) {
                      setState(() {
                        _location = v;
                        final derived = config.regionFor(v ?? '');
                        if (_regions.contains(derived)) _region = derived;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Region *',
                    value: _region,
                    prefixIcon: Icons.location_city_rounded,
                    items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (v) => setState(() => _region = v ?? 'PCMC'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    maxLength: 250,
                    validator: (v) => Validators.required(v, field: 'Full address'),
                    decoration: const InputDecoration(labelText: 'Full Address *', alignLabelWithHint: true, prefixIcon: Icon(Icons.map_outlined, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latitude,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          validator: (v) => _optionalCoord(v, min: -90, max: 90, field: 'Latitude'),
                          decoration: const InputDecoration(labelText: 'Latitude (optional)', hintText: 'e.g. 18.5983'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _longitude,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          validator: (v) => _optionalCoord(v, min: -180, max: 180, field: 'Longitude'),
                          decoration: const InputDecoration(labelText: 'Longitude (optional)', hintText: 'e.g. 73.7611'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Coordinates fakt verified map pin sathi takva. Khali chhodne var Google Maps address search karega.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Configuration & Area',
                icon: Icons.aspect_ratio_rounded,
                children: [
                  if (!isPlot) ...[
                    AppDropdown<int>(
                      label: 'BHK Configuration',
                      value: _bhk,
                      prefixIcon: Icons.bed_outlined,
                      items: bhkOptions.map((b) => DropdownMenuItem(value: b, child: Text(b == 0 ? 'Not applicable' : '$b BHK'))).toList(),
                      onChanged: (v) => setState(() => _bhk = v ?? 0),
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
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                          validator: (v) => Validators.positiveInt(v, field: 'Carpet area', min: 50, max: 2000000),
                          decoration: const InputDecoration(labelText: 'Carpet Area (sq.ft.) *', prefixIcon: Icon(Icons.square_foot_rounded, size: 20)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _builtUpArea,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
                          validator: (v) => Validators.optionalPositiveInt(v, field: 'Built-up area', max: 3000000),
                          decoration: const InputDecoration(labelText: 'Built-up (sq.ft.)', prefixIcon: Icon(Icons.crop_square_rounded, size: 20)),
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
                  const FieldLabel('Possession Status'),
                  Row(
                    children: [
                      Expanded(child: ChoiceBox(label: 'Ready', selected: _possession == PossessionStatus.ready, onTap: () => setState(() => _possession = PossessionStatus.ready))),
                      const SizedBox(width: 10),
                      Expanded(child: ChoiceBox(label: 'Under Construction', selected: _possession == PossessionStatus.underConstruction, onTap: () => setState(() => _possession = PossessionStatus.underConstruction))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Project & Verification',
                icon: Icons.verified_outlined,
                children: [
                  TextFormField(
                    controller: _projectName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 80,
                    validator: (v) => Validators.optionalText(v, max: 80),
                    decoration: const InputDecoration(labelText: 'Project / Society Name (optional)', prefixIcon: Icon(Icons.apartment_rounded, size: 20), counterText: ''),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rera,
                    textCapitalization: TextCapitalization.characters,
                    validator: Validators.rera,
                    decoration: const InputDecoration(labelText: 'MahaRERA Number (optional)', hintText: 'e.g. P52100012345', prefixIcon: Icon(Icons.verified_outlined, size: 20)),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Verification Status',
                    value: _verificationStatus,
                    prefixIcon: Icons.workspace_premium_outlined,
                    items: VerificationStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(VerificationStatus.label(s)))).toList(),
                    onChanged: (v) => setState(() => _verificationStatus = v ?? VerificationStatus.ownerSubmitted),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Owner Submitted var kuthlihi verified tick nahi dikhta. Fakt asli verification record hone var hi Agent Verified / Documents Reviewed / MahaRERA Registered nivda.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<String>(
                    label: 'Availability Status',
                    value: _availabilityStatus,
                    prefixIcon: Icons.event_available_outlined,
                    items: AvailabilityStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(AvailabilityStatus.label(s)))).toList(),
                    onChanged: (v) => setState(() => _availabilityStatus = v ?? AvailabilityStatus.available),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isFeatured,
                    onChanged: (v) => setState(() => _isFeatured = v),
                    title: const Text('Featured Property', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                    subtitle: const Text('Home screen che Featured section madhe disel', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    secondary: const Icon(Icons.star_rounded, color: AppColors.goldDeep),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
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
              FormSection(
                title: 'Property Photos *',
                icon: Icons.photo_library_outlined,
                children: [
                  Text(
                    '$_totalImages/${AppConstants.maxPropertyImages} photos. Pehli photo cover photo hoil. Pratyek photo 5 MB madun chhoti honi pahije.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (var i = 0; i < _existingImages.length; i++)
                        _PhotoTile(
                          image: PropertyImage(url: _existingImages[i]),
                          isCover: i == 0,
                          onMakeCover: i == 0
                              ? null
                              : () => setState(() {
                                    final url = _existingImages.removeAt(i);
                                    _existingImages.insert(0, url);
                                  }),
                          onRemove: () => setState(() {
                            final url = _existingImages.removeAt(i);
                            _removedUrls.add(url);
                          }),
                          requireConfirmRemove: true,
                        ),
                      for (var i = 0; i < _newImages.length; i++)
                        _PhotoTile(
                          image: Image.file(File(_newImages[i].path), fit: BoxFit.cover),
                          isCover: _existingImages.isEmpty && i == 0,
                          onMakeCover: _existingImages.isEmpty && i == 0
                              ? null
                              : () => setState(() {
                                    final file = _newImages.removeAt(i);
                                    _newImages.insert(0, file);
                                  }),
                          onRemove: () => setState(() => _newImages.removeAt(i)),
                        ),
                      if (_totalImages < AppConstants.maxPropertyImages) ...[
                        _AddPhotoTile(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: _saving ? null : () => _addImages(camera: false)),
                        _AddPhotoTile(icon: Icons.photo_camera_outlined, label: 'Camera', onTap: _saving ? null : () => _addImages(camera: true)),
                      ],
                    ],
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

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.image, required this.isCover, this.onMakeCover, required this.onRemove, this.requireConfirmRemove = false});
  final Widget image;
  final bool isCover;
  final VoidCallback? onMakeCover;
  final VoidCallback onRemove;
  final bool requireConfirmRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 92, height: 92, child: image)),
          if (isCover)
            Positioned(
              left: 5,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(6)),
                child: const Text('Cover', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: AppColors.navy)),
              ),
            )
          else if (onMakeCover != null)
            Positioned(
              left: 5,
              bottom: 5,
              child: Tooltip(
                message: 'Make cover photo',
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: onMakeCover,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xCC0A1931), borderRadius: BorderRadius.circular(6)),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_border_rounded, size: 10, color: AppColors.goldBright),
                        SizedBox(width: 2),
                        Text('Cover', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: Colors.white)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: -6,
            right: -6,
            child: Semantics(
              button: true,
              label: 'Remove photo',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  if (requireConfirmRemove) {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'Photo hatayein?',
                      message: 'He photo save karne nantar Storage madun permanently delete hoil.',
                      confirmLabel: 'Remove',
                      destructive: true,
                    );
                    if (!ok) return;
                  }
                  onRemove();
                },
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
        width: 92,
        height: 92,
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
