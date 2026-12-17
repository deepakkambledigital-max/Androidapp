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
import '../../../data/models/banner_item.dart';
import '../../../state/firebase_providers.dart';
import 'admin_banners_screen.dart';

const _bannerPresets = <String, String>{
  'buy': 'Buy Property (buy)',
  'rent': 'Rent Property (rent)',
  'flats': 'Residential Flats (flats)',
  'shops': 'Commercial Shops (shops)',
  'offices': 'Office Spaces (offices)',
  'plots': 'Plots & Land (plots)',
};

const _themes = ['navy', 'royal', 'gold', 'emerald'];

class AdminBannerEditorScreen extends ConsumerStatefulWidget {
  const AdminBannerEditorScreen({super.key, this.existing});
  final BannerItem? existing;

  @override
  ConsumerState<AdminBannerEditorScreen> createState() => _AdminBannerEditorScreenState();
}

class _AdminBannerEditorScreenState extends ConsumerState<AdminBannerEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _sortOrder;
  late final TextEditingController _urlTarget;
  late final String _bannerId;

  late String _actionType;
  String? _presetTarget;
  late String _theme;
  late bool _isActive;
  String _imageUrl = '';
  XFile? _pickedImage;
  bool _removedOldImage = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _bannerId = b?.id ?? ref.read(bannerRepositoryProvider).newBannerId();
    _title = TextEditingController(text: b?.title ?? '');
    _subtitle = TextEditingController(text: b?.subtitle ?? '');
    _sortOrder = TextEditingController(text: '${b?.sortOrder ?? 0}');
    _urlTarget = TextEditingController(text: (b?.actionType == BannerAction.url) ? (b?.actionTarget ?? '') : '');
    _actionType = b?.actionType ?? BannerAction.search;
    _theme = _themes.contains(b?.theme) ? b!.theme : 'navy';
    _isActive = b?.isActive ?? true;
    _imageUrl = b?.imageUrl ?? '';
    if (_actionType == BannerAction.search) {
      final target = b?.actionTarget.trim() ?? '';
      _presetTarget = _bannerPresets.containsKey(target) ? target : 'buy';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _sortOrder.dispose();
    _urlTarget.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
      if (picked == null || !mounted) return;
      final size = await picked.length();
      if (size > AppConstants.maxImageBytes) {
        showAppSnack('Image 5 MB peksha mothi aahe. Chhoti image nivda.', isError: true);
        return;
      }
      setState(() => _pickedImage = picked);
    } catch (error) {
      if (mounted) showAppSnack('Image nivadli nahi: ${friendlyError(error)}', isError: true);
    }
  }

  void _removeImage() {
    setState(() {
      _pickedImage = null;
      if (_imageUrl.isNotEmpty) {
        _imageUrl = '';
        _removedOldImage = true;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAppSnack('Form madhil fields check kara.', isError: true);
      return;
    }
    final action = _actionType;
    String target = '';
    if (action == BannerAction.search) {
      target = _presetTarget ?? '';
      if (target.isEmpty) {
        showAppSnack('Search preset nivda.', isError: true);
        return;
      }
    } else if (action == BannerAction.url) {
      target = _urlTarget.text.trim();
      final uri = Uri.tryParse(target);
      if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http') || uri.host.isEmpty) {
        showAppSnack('Sahi https:// link takva.', isError: true);
        return;
      }
    }
    final sort = parseIntOrNull(_sortOrder.text) ?? 0;
    final storage = ref.read(storageServiceProvider);
    String? uploadedUrl;
    setState(() => _saving = true);
    try {
      if (_pickedImage != null) {
        final rawExt = _pickedImage!.path.contains('.') ? _pickedImage!.path.split('.').last.toLowerCase() : 'jpg';
        final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'jpg' || rawExt == 'jpeg') ? rawExt : 'jpg';
        uploadedUrl = await storage.uploadFile(
          file: _pickedImage!,
          storagePath: 'banners/$_bannerId/banner_${DateTime.now().millisecondsSinceEpoch}.$ext',
        );
      }
      final old = widget.existing;
      final banner = BannerItem(
        id: _bannerId,
        title: _title.text.trim(),
        subtitle: _subtitle.text.trim(),
        imageUrl: uploadedUrl ?? _imageUrl,
        actionType: action,
        actionTarget: target,
        isActive: _isActive,
        sortOrder: sort,
        theme: _theme,
      );
      await ref.read(bannerRepositoryProvider).saveBanner(banner);
      if (old != null && old.imageUrl.trim().isNotEmpty && (uploadedUrl != null || _removedOldImage)) {
        await storage.deleteByUrl(old.imageUrl);
      }
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(old == null ? 'Banner add zala.' : 'Banner update zala.', isSuccess: true);
      context.pop();
    } catch (error) {
      if (uploadedUrl != null) {
        try {
          await storage.deleteByUrl(uploadedUrl);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack('Banner save zala nahi: ${friendlyError(error)}', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _pickedImage != null || _imageUrl.trim().isNotEmpty;
    final actionOptions = BannerAction.values.where((a) => a != BannerAction.none).toList();

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Banner' : 'Add Banner')),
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
              label: _isEdit ? 'Save Changes' : 'Add Banner',
              icon: Icons.save_rounded,
              isLoading: _saving,
              height: 52,
              onPressed: _saving ? null : _save,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_pickedImage != null)
                        Image.file(File(_pickedImage!.path), fit: BoxFit.cover)
                      else if (_imageUrl.trim().isNotEmpty)
                        PropertyImage(url: _imageUrl)
                      else
                        DecoratedBox(decoration: BoxDecoration(gradient: bannerGradient(_theme))),
                      if (hasImage)
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xE60A1931), Color(0x990A1931), Color(0x330A1931)]),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(30), border: Border.all(color: AppColors.gold.withValues(alpha: 0.35))),
                              child: const Text('PREVIEW · ROHIT PROPERTIES', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 8, letterSpacing: 1, color: Color(0xFFFFE27A))),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _title.text.trim().isEmpty ? 'Banner Title' : _title.text.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 19, height: 1.22, color: Colors.white),
                            ),
                            if (_subtitle.text.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(_subtitle.text.trim(), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, height: 1.4, color: Colors.white.withValues(alpha: 0.78))),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: StatusPill(label: _isActive ? 'Active' : 'Inactive', color: _isActive ? AppColors.success : AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Banner Content',
                icon: Icons.view_carousel_outlined,
                children: [
                  TextFormField(
                    controller: _title,
                    maxLength: 50,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.required(v, field: 'Banner title'),
                    decoration: const InputDecoration(labelText: 'Title *', counterText: ''),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _subtitle,
                    maxLength: 110,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => Validators.optionalText(v, max: 110),
                    decoration: const InputDecoration(labelText: 'Subtitle (optional)', counterText: ''),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  const FieldLabel('Background Theme (image nasel tar)'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _themes.map((t) {
                      final selected = _theme == t;
                      return ChoiceChip(
                        label: Text(t[0].toUpperCase() + t.substring(1)),
                        selected: selected,
                        onSelected: (_) => setState(() => _theme = t),
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Banner Image (optional)',
                icon: Icons.image_outlined,
                children: [
                  Text(
                    hasImage ? 'Image lagli aahe. Gallery madhun dusri image nivdu shakta.' : 'Image nasel tar var nivdlela gradient theme vaprel.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: hasImage ? 'Change Image' : 'Choose Image',
                          icon: Icons.photo_library_outlined,
                          variant: AppButtonVariant.outline,
                          height: 46,
                          fontSize: 12.5,
                          onPressed: _saving ? null : _pickImage,
                        ),
                      ),
                      if (hasImage) ...[
                        const SizedBox(width: 9),
                        Expanded(
                          child: AppButton(
                            label: 'Remove Image',
                            icon: Icons.delete_outline_rounded,
                            variant: AppButtonVariant.danger,
                            height: 46,
                            fontSize: 12.5,
                            onPressed: _saving ? null : _removeImage,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Action & Display',
                icon: Icons.touch_app_outlined,
                children: [
                  AppDropdown<String>(
                    label: 'Tap kelyavar action *',
                    value: _actionType,
                    prefixIcon: Icons.ads_click_rounded,
                    items: actionOptions.map((a) => DropdownMenuItem(value: a, child: Text(BannerAction.label(a)))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _actionType = v;
                        if (v == BannerAction.search) _presetTarget ??= 'buy';
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_actionType == BannerAction.search)
                    AppDropdown<String>(
                      label: 'Search preset *',
                      value: _presetTarget ?? 'buy',
                      prefixIcon: Icons.filter_alt_outlined,
                      items: _bannerPresets.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                      onChanged: (v) => setState(() => _presetTarget = v),
                    )
                  else if (_actionType == BannerAction.url) ...[
                    TextFormField(
                      controller: _urlTarget,
                      keyboardType: TextInputType.url,
                      validator: (v) => Validators.required(v, field: 'URL'),
                      decoration: const InputDecoration(labelText: 'External URL *', hintText: 'https://…', prefixIcon: Icon(Icons.link_rounded, size: 20)),
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                      child: Text(
                        _actionType == BannerAction.redevelopment ? 'Tap kelyavar Redevelopment form ughadel.' : 'Tap kelyavar Joint Venture form ughadel.',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _sortOrder,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                    validator: (v) => Validators.optionalText(v, max: 3),
                    decoration: const InputDecoration(labelText: 'Sort Order', hintText: '0 = pahila', prefixIcon: Icon(Icons.sort_rounded, size: 20)),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                    title: const Text('Banner Active', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                    subtitle: const Text('Inactive banner app madhe disat nahi', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    secondary: const Icon(Icons.visibility_rounded, color: AppColors.goldDeep),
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
