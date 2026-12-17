import 'phone_utils.dart';

/// Reusable form validators. Every message is short and user friendly.
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'He field'}) {
    if (value == null || value.trim().isEmpty) return '$field required aahe.';
    return null;
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Poora naam takva.';
    if (v.length < 2) return 'Naam kamit kami 2 letters cha ho.';
    if (v.length > 60) return 'Naam 60 letters madun chhota rakhein.';
    if (RegExp(r'[0-9]').hasMatch(v)) return 'Naam madhe numbers nahi hone pahije.';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Mobile number required aahe.';
    if (v.length != 10) return '10 digit cha mobile number takva.';
    if (!isValidIndianMobile(v)) return 'Barobar Indian mobile number takva.';
    return null;
  }

  static String? positiveInt(String? value, {String field = 'Value', int? min, int? max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field required aahe.';
    final parsed = int.tryParse(v.replaceAll(',', ''));
    if (parsed == null) return '$field madhe fakt numbers takva.';
    if (parsed <= 0) return '$field 0 madun jasta hona pahije.';
    if (min != null && parsed < min) return '$field kamit kami $min hona pahije.';
    if (max != null && parsed > max) return '$field $max madun jasta nahi ho shakto.';
    return null;
  }

  static String? optionalPositiveInt(String? value, {String field = 'Value', int? max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return positiveInt(v, field: field, max: max);
  }

  static String? price(String? value) {
    final v = (value ?? '').replaceAll(',', '').trim();
    if (v.isEmpty) return 'Price required aahe.';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'Price madhe fakt numbers takva.';
    if (parsed < 1000) return 'Price kamit kami ₹1,000 hona pahije.';
    if (parsed > 500000000) return 'Price khup jasta aahe. Barobar amount takva.';
    return null;
  }

  static String? monthlyRent(String? value) {
    final v = (value ?? '').replaceAll(',', '').trim();
    if (v.isEmpty) return 'Monthly rent required aahe.';
    final parsed = int.tryParse(v);
    if (parsed == null) return 'Rent madhe fakt numbers takva.';
    if (parsed < 1000) return 'Monthly rent kamit kami ₹1,000 hona pahije.';
    if (parsed > 5000000) return 'Monthly rent khup jasta aahe.';
    return null;
  }

  static String? title(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Property title required aahe.';
    if (v.length < 5) return 'Title kamit kami 5 letters cha ho.';
    if (v.length > 100) return 'Title 100 letters madun chhota rakhein.';
    return null;
  }

  static String? description(String? value, {int min = 20}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Description required aahe.';
    if (v.length < min) return 'Description kamit kami $min letters cha ho.';
    if (v.length > 1500) return 'Description 1500 letters madun chhota rakhein.';
    return null;
  }

  static String? rera(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (v.length < 6 || v.length > 30) return 'Barobar MahaRERA number takva.';
    if (!RegExp(r'^[A-Za-z0-9/\-]+$').hasMatch(v)) return 'MahaRERA number madhe fakt letters, numbers, / aani - ho shakta.';
    return null;
  }

  static String? optionalText(String? value, {int max = 300}) {
    if ((value ?? '').length > max) return 'He text $max letters madun chhota rakhein.';
    return null;
  }
}
