import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../data/models/app_config.dart';
import '../../../../data/models/property.dart';
import '../../../../data/models/property_filter.dart';

/// Opens the advanced filter sheet. Returns the updated filter, or null if closed.
Future<PropertyFilter?> showFilterSheet(
  BuildContext context, {
  required PropertyFilter current,
  required AppConfig config,
}) {
  return showModalBottomSheet<PropertyFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _FilterSheet(current: current, config: config),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.current, required this.config});
  final PropertyFilter current;
  final AppConfig config;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PropertyFilter _draft = widget.current;
  late final TextEditingController _minPrice = TextEditingController(text: widget.current.minPrice?.toString() ?? '');
  late final TextEditingController _maxPrice = TextEditingController(text: widget.current.maxPrice?.toString() ?? '');
  late final TextEditingController _minArea = TextEditingController(text: widget.current.minArea?.toString() ?? '');
  late final TextEditingController _maxArea = TextEditingController(text: widget.current.maxArea?.toString() ?? '');

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    _minArea.dispose();
    _maxArea.dispose();
    super.dispose();
  }

  void _apply() {
    final minP = parseIntOrNull(_minPrice.text);
    final maxP = parseIntOrNull(_maxPrice.text);
    final minA = parseIntOrNull(_minArea.text);
    final maxA = parseIntOrNull(_maxArea.text);
    if (minP != null && maxP != null && minP > maxP) {
      showAppSnack('Minimum budget maximum madun jasta nahi ho shakto.', isError: true);
      return;
    }
    if (minA != null && maxA != null && minA > maxA) {
      showAppSnack('Minimum area maximum madun jasta nahi ho shakto.', isError: true);
      return;
    }
    Navigator.of(context).pop(_draft.copyWith(minPrice: minP, maxPrice: maxP, minArea: minA, maxArea: maxA));
  }

  void _clear() {
    _minPrice.clear();
    _maxPrice.clear();
    _minArea.clear();
    _maxArea.clear();
    setState(() => _draft = PropertyFilter(query: widget.current.query, sort: widget.current.sort));
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final height = MediaQuery.sizeOf(context).height * 0.9;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final types = PropertyType.values.where((t) => _draft.category == null || PropertyType.forCategory(_draft.category!) .contains(t)).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Filters', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.navy)),
                        const SizedBox(height: 2),
                        Text('Tumchi perfect property dhoondhein', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  TextButton(onPressed: _clear, child: const Text('Clear All')),
                  IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title('Buy / Rent'),
                    _chips<String>(
                      values: TransactionType.values,
                      selected: _draft.transactionType,
                      label: TransactionType.label,
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(transactionType: v)),
                    ),
                    _title('Property Category'),
                    _chips<String>(
                      values: config.activeCategories.map((c) => c.id).toList(),
                      selected: _draft.category,
                      label: config.categoryLabel,
                      onSelected: (v) => setState(() {
                        _draft = _draft.copyWith(category: v, propertyType: null);
                      }),
                    ),
                    _title('Property Type'),
                    _chips<String>(
                      values: types,
                      selected: _draft.propertyType,
                      label: PropertyType.shortLabel,
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(propertyType: v)),
                    ),
                    _title('Location'),
                    AppDropdown<String>(
                      label: 'Locality',
                      value: _draft.location,
                      hint: 'All locations',
                      prefixIcon: Icons.location_on_outlined,
                      items: [
                        const DropdownMenuItem<String>(value: '', child: Text('All locations')),
                        ...config.locationNames.map((l) => DropdownMenuItem<String>(value: l, child: Text('$l (${config.regionFor(l)})'))),
                      ],
                      onChanged: (v) => setState(() => _draft = _draft.copyWith(location: (v == null || v.isEmpty) ? null : v)),
                    ),
                    _title('Budget (₹)'),
                    Row(
                      children: [
                        Expanded(child: _numberField(_minPrice, 'Min budget', 'e.g. 2000000')),
                        const SizedBox(width: 10),
                        Expanded(child: _numberField(_maxPrice, 'Max budget', 'e.g. 10000000')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: config.budgetOptions.map((amount) {
                        final selected = _draft.maxPrice == amount && _draft.minPrice == null;
                        return ChoiceChip(
                          label: Text('Under ${formatCompactINR(amount)}'),
                          selected: selected,
                          onSelected: (_) {
                            _minPrice.clear();
                            if (selected) {
                              _maxPrice.clear();
                              setState(() => _draft = _draft.copyWith(minPrice: null, maxPrice: null));
                            } else {
                              _maxPrice.text = amount.toString();
                              setState(() => _draft = _draft.copyWith(minPrice: null, maxPrice: amount));
                            }
                          },
                        );
                      }).toList(),
                    ),
                    _title('BHK Configuration'),
                    _chips<int>(
                      values: const [1, 2, 3, 4, 5],
                      selected: _draft.bhk,
                      label: (v) => '$v BHK',
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(bhk: v)),
                    ),
                    _title('Carpet Area (sq.ft.)'),
                    Row(
                      children: [
                        Expanded(child: _numberField(_minArea, 'Min area', 'e.g. 500')),
                        const SizedBox(width: 10),
                        Expanded(child: _numberField(_maxArea, 'Max area', 'e.g. 2000')),
                      ],
                    ),
                    _title('Furnishing'),
                    _chips<String>(
                      values: Furnishing.values,
                      selected: _draft.furnishing,
                      label: Furnishing.label,
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(furnishing: v)),
                    ),
                    _title('Parking'),
                    _chips<bool>(
                      values: const [true, false],
                      selected: _draft.parkingAvailable,
                      label: (v) => v ? 'Parking Available' : 'No Parking',
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(parkingAvailable: v)),
                    ),
                    _title('Possession'),
                    _chips<String>(
                      values: PossessionStatus.values,
                      selected: _draft.possessionStatus,
                      label: PossessionStatus.label,
                      onSelected: (v) => setState(() => _draft = _draft.copyWith(possessionStatus: v)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(color: const Color(0xFFFFF8E3), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF2E2B0))),
                      child: SwitchListTile(
                        value: _draft.verifiedOnly,
                        onChanged: (v) => setState(() => _draft = _draft.copyWith(verifiedOnly: v)),
                        activeThumbColor: AppColors.navy,
                        title: const Text('Verified listings only', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                        subtitle: const Text('Fakt genuinely verified properties dakhav', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                        secondary: const Icon(Icons.verified_rounded, color: AppColors.goldDeep),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Clear All',
                      variant: AppButtonVariant.outline,
                      height: 50,
                      onPressed: _clear,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: 'Apply Filters',
                      icon: Icons.check_rounded,
                      height: 50,
                      onPressed: _apply,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 9),
        child: Text(text, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
      );

  Widget _numberField(TextEditingController controller, String label, String hint) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
      decoration: InputDecoration(labelText: label, hintText: hint, isDense: true),
    );
  }

  Widget _chips<T>({
    required List<T> values,
    required T? selected,
    required String Function(T) label,
    required ValueChanged<T?> onSelected,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((v) {
        final isSelected = selected == v;
        return ChoiceChip(
          label: Text(label(v)),
          selected: isSelected,
          onSelected: (_) => onSelected(isSelected ? null : v),
        );
      }).toList(),
    );
  }
}
