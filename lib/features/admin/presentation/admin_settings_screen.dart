import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../data/models/app_config.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _stampDuty = TextEditingController();
  final _registration = TextEditingController();
  final _gst = TextEditingController();
  final _playStoreUrl = TextEditingController();

  late List<SupportedLocation> _locations;
  late List<PropertyCategoryConfig> _categories;
  late List<int> _budgets;
  late bool _newProperties;
  late bool _announcements;
  bool _saving = false;
  bool _dirty = false;
  bool _syncedLive = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(appConfigProvider).value;
    _syncedLive = initial != null;
    _apply(initial ?? const AppConfig());
  }

  void _apply(AppConfig config) {
    _locations = [...config.supportedLocations];
    _categories = [...config.propertyCategories];
    _budgets = [...config.budgetOptions];
    _newProperties = config.newPropertyNotifications;
    _announcements = config.announcementNotifications;
    _stampDuty.text = _trim(config.stampDutyPercent);
    _registration.text = _trim(config.registrationPercent);
    _gst.text = _trim(config.gstPercent);
    _playStoreUrl.text = config.playStoreUrl;
  }

  static String _trim(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  void dispose() {
    for (final c in [_stampDuty, _registration, _gst, _playStoreUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _markDirty(VoidCallback change) {
    setState(() {
      _dirty = true;
      change();
    });
  }

  String? _percentValidator(String? value, {required String field}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field takva.';
    final parsed = double.tryParse(v);
    if (parsed == null) return '$field madhe sahi number takva.';
    if (parsed < 0 || parsed > 100) return '$field 0 te 100 chya madhe pahije.';
    return null;
  }

  Future<void> _addLocation() async {
    final loc = await showDialog<SupportedLocation>(context: context, builder: (_) => const _AddLocationDialog());
    if (loc == null || !mounted) return;
    if (_locations.any((l) => l.name.toLowerCase() == loc.name.toLowerCase())) {
      showAppSnack('Hi location aadhi aahe.', isError: true);
      return;
    }
    _markDirty(() => _locations.add(loc));
  }

  Future<void> _editCategoryLabel(int index) async {
    final current = _categories[index];
    final label = await showDialog<String>(
      context: context,
      builder: (_) => _TextPromptDialog(title: 'Category Label', initial: current.label, hint: 'e.g. Residential'),
    );
    if (label == null || label.trim().isEmpty || !mounted) return;
    _markDirty(() => _categories[index] = PropertyCategoryConfig(id: current.id, label: label.trim(), active: current.active));
  }

  Future<void> _addBudget() async {
    final amount = await showDialog<int>(context: context, builder: (_) => const _BudgetDialog());
    if (amount == null || !mounted) return;
    if (_budgets.contains(amount)) {
      showAppSnack('Ha budget option aadhi aahe.', isError: true);
      return;
    }
    _markDirty(() => _budgets.add(amount));
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAppSnack('Form madhil fields check kara.', isError: true);
      return;
    }
    if (_locations.isEmpty) {
      showAppSnack('Kamit kami ek location pahije.', isError: true);
      return;
    }
    if (!_categories.any((c) => c.active)) {
      showAppSnack('Kamit kami ek property category active pahije.', isError: true);
      return;
    }
    final storeUrl = _playStoreUrl.text.trim();
    if (storeUrl.isNotEmpty) {
      final uri = Uri.tryParse(storeUrl);
      if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
        showAppSnack('Play Store URL sahi https:// link asava.', isError: true);
        return;
      }
    }
    final config = AppConfig(
      supportedLocations: _locations,
      propertyCategories: _categories,
      budgetOptions: _budgets.toSet().toList()..sort(),
      stampDutyPercent: double.tryParse(_stampDuty.text.trim()) ?? 6.0,
      registrationPercent: double.tryParse(_registration.text.trim()) ?? 1.0,
      gstPercent: double.tryParse(_gst.text.trim()) ?? 5.0,
      newPropertyNotifications: _newProperties,
      announcementNotifications: _announcements,
      playStoreUrl: storeUrl,
    );
    setState(() => _saving = true);
    try {
      await ref.read(configRepositoryProvider).saveConfig(config);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      showAppSnack('App settings save zale.', isSuccess: true);
      context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack('Settings save zale nahi: ${friendlyError(error)}', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(appConfigProvider).value;
    if (live != null && !_dirty && !_syncedLive) {
      _syncedLive = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_dirty) setState(() => _apply(live));
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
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
              label: 'Save Settings',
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
              const AppCard(
                radius: 18,
                padding: EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.goldDeep),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'He settings public app_config document madhe store hote. या madhe kontihi contact number kiva private mahiti taku naka — contact links app code madhil fixed business number vapartat.',
                        style: TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Supported Locations',
                icon: Icons.location_on_outlined,
                children: [
                  Text(
                    'Search, filters aani forms madhe ye localities disatil. Region PCMC kiva PMC asel tar home region filter pan chalta.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  if (_locations.isEmpty)
                    const Text('Kunhi location nahi. Add Location dabaa.', style: TextStyle(fontSize: 12.5, color: AppColors.danger))
                  else
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: List.generate(_locations.length, (i) {
                        final l = _locations[i];
                        return InputChip(
                          label: Text('${l.name} (${l.region})'),
                          onDeleted: () => _markDirty(() => _locations.removeAt(i)),
                          deleteIconColor: AppColors.danger,
                          backgroundColor: const Color(0xFFF8F9FC),
                          side: const BorderSide(color: AppColors.border),
                          labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.navy),
                        );
                      }),
                    ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Add Location',
                    icon: Icons.add_location_alt_outlined,
                    variant: AppButtonVariant.outline,
                    height: 44,
                    fontSize: 12.5,
                    expanded: false,
                    onPressed: _addLocation,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Property Categories',
                icon: Icons.category_outlined,
                children: [
                  Text('Active categories customer forms aani filters madhe disatil. Label edit karun tumhi display naam badalu shakta.', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  ...List.generate(_categories.length, (i) {
                    final c = _categories[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.label, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                                Text('id: ${c.id}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit label',
                            onPressed: () => _editCategoryLabel(i),
                            icon: const Icon(Icons.edit_outlined, size: 19, color: AppColors.royal),
                          ),
                          Switch(
                            value: c.active,
                            onChanged: (v) => _markDirty(() => _categories[i] = PropertyCategoryConfig(id: c.id, label: c.label, active: v)),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Budget Options (₹)',
                icon: Icons.savings_outlined,
                children: [
                  Text('Filter sheet madhe "Under …" quick budget chips sathi he options vapartat.', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: List.generate(_budgets.length, (i) {
                      final amount = _budgets[i];
                      return InputChip(
                        label: Text(formatCompactINR(amount)),
                        onDeleted: () => _markDirty(() => _budgets.removeAt(i)),
                        deleteIconColor: AppColors.danger,
                        backgroundColor: const Color(0xFFFFF8E3),
                        side: const BorderSide(color: Color(0xFFF0DDA3)),
                        labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF6B5200)),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Add Budget Option',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.outline,
                    height: 44,
                    fontSize: 12.5,
                    expanded: false,
                    onPressed: _addBudget,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Government Charges (Indicative %)',
                icon: Icons.percent_rounded,
                children: [
                  Text('Price break-up estimate madhe he rates vapartat. Actual charges sarkari notifications nusar badal shaktat.', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stampDuty,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(5)],
                          validator: (v) => _percentValidator(v, field: 'Stamp duty'),
                          onChanged: (_) => _dirty = true,
                          decoration: const InputDecoration(labelText: 'Stamp Duty', suffixText: '%'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _registration,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(5)],
                          validator: (v) => _percentValidator(v, field: 'Registration'),
                          onChanged: (_) => _dirty = true,
                          decoration: const InputDecoration(labelText: 'Registration', suffixText: '%'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _gst,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(5)],
                          validator: (v) => _percentValidator(v, field: 'GST'),
                          onChanged: (_) => _dirty = true,
                          decoration: const InputDecoration(labelText: 'GST', suffixText: '%'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Notification Settings',
                icon: Icons.notifications_active_outlined,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _newProperties,
                    onChanged: (v) => _markDirty(() => _newProperties = v),
                    title: const Text('New Property Notifications', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                    subtitle: const Text('Navi property live zali ki subscribed customers la notification pathavli jaiel', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _announcements,
                    onChanged: (v) => _markDirty(() => _announcements = v),
                    title: const Text('Announcement Notifications', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 13.5, color: AppColors.navy)),
                    subtitle: const Text('Admin broadcast announcements customers la pathavle jaatat', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Play Store URL',
                icon: Icons.link_rounded,
                children: [
                  Text('Share message madhe app link add karne sathi. Play Store var app publish zalyavar ithe URL takva.', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _playStoreUrl,
                    keyboardType: TextInputType.url,
                    validator: (v) => Validators.optionalText(v, max: 250),
                    onChanged: (_) => _dirty = true,
                    decoration: const InputDecoration(labelText: 'Play Store URL (optional)', hintText: 'https://play.google.com/store/apps/details?id=…', prefixIcon: Icon(Icons.link_rounded, size: 20)),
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

class _AddLocationDialog extends StatefulWidget {
  const _AddLocationDialog();

  @override
  State<_AddLocationDialog> createState() => _AddLocationDialogState();
}

class _AddLocationDialogState extends State<_AddLocationDialog> {
  final _name = TextEditingController();
  String _region = 'PCMC';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Location cha naav takva.');
      return;
    }
    Navigator.pop(context, SupportedLocation(name: name, region: _region));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Location'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Locality Name', hintText: 'e.g. Wakad', errorText: _error),
          ),
          const SizedBox(height: 12),
          AppDropdown<String>(
            label: 'Region',
            value: _region,
            prefixIcon: Icons.location_city_rounded,
            items: const ['PCMC', 'PMC'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
            onChanged: (v) => setState(() => _region = v ?? 'PCMC'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        FilledButton(onPressed: _submit, style: FilledButton.styleFrom(minimumSize: const Size(90, 44)), child: const Text('Add')),
      ],
    );
  }
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({required this.title, required this.initial, required this.hint});
  final String title;
  final String initial;
  final String hint;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.length < 2) {
      setState(() => _error = 'Kamit kami 2 akshare pahije.');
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
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: widget.hint, errorText: _error, counterText: ''),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        FilledButton(onPressed: _submit, style: FilledButton.styleFrom(minimumSize: const Size(90, 44)), child: const Text('Save')),
      ],
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog();

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _amount = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parseIntOrNull(_amount.text);
    if (parsed == null || parsed < 100000) {
      setState(() => _error = 'Kamit kami ₹1,00,000 cha budget takva.');
      return;
    }
    if (parsed > 5000000000) {
      setState(() => _error = 'Budget khup motha aahe.');
      return;
    }
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Budget Option'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: 'Max Budget (₹)', hintText: 'e.g. 12000000', errorText: _error),
          ),
          if (parseIntOrNull(_amount.text) != null) ...[
            const SizedBox(height: 8),
            Text('Preview: ${formatCompactINR(parseIntOrNull(_amount.text))}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.goldDeep)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        FilledButton(onPressed: _submit, style: FilledButton.styleFrom(minimumSize: const Size(90, 44)), child: const Text('Add')),
      ],
    );
  }
}
