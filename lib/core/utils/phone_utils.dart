import '../constants/app_constants.dart';

/// Country codes offered in the OTP login form. +91 is the default.
class CountryCode {
  const CountryCode(this.dialCode, this.label, this.iso);
  final String dialCode;
  final String label;
  final String iso;
}

const List<CountryCode> kCountryCodes = [
  CountryCode('+91', 'India', 'IN'),
  CountryCode('+971', 'UAE', 'AE'),
  CountryCode('+1', 'USA / Canada', 'US'),
  CountryCode('+44', 'United Kingdom', 'GB'),
  CountryCode('+61', 'Australia', 'AU'),
  CountryCode('+65', 'Singapore', 'SG'),
];

/// Removes spaces, dashes, brackets and a trunk prefix 0 from a national number.
String cleanNationalNumber(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0') && digits.length > 6) {
    digits = digits.substring(1);
  }
  return digits;
}

bool isValidIndianMobile(String nationalNumber) {
  return RegExp(r'^[6-9]\d{9}$').hasMatch(cleanNationalNumber(nationalNumber));
}

/// E.164 allows up to 15 digits including the country code.
bool isValidInternationalMobile(String dialCode, String nationalNumber) {
  final code = dialCode.replaceAll('+', '');
  final national = cleanNationalNumber(nationalNumber);
  final total = code.length + national.length;
  if (national.length < 6 || total > 15) return false;
  if (dialCode == '+91') return isValidIndianMobile(national);
  return RegExp(r'^\d{6,12}$').hasMatch(national);
}

/// Builds E.164 format, e.g. (+91, "98765 43210") -> +919876543210.
String toE164(String dialCode, String nationalNumber) {
  final code = dialCode.replaceAll(RegExp(r'[^0-9]'), '');
  final national = cleanNationalNumber(nationalNumber);
  return '+$code$national';
}

String? validationErrorForPhone(String dialCode, String nationalNumber) {
  final cleaned = cleanNationalNumber(nationalNumber);
  if (cleaned.isEmpty) return 'Mobile number required aahe.';
  if (dialCode == '+91') {
    if (cleaned.length != 10) return '10 digit cha barobar mobile number takva.';
    if (!isValidIndianMobile(cleaned)) return 'Indian mobile number 6, 7, 8 kiva 9 madun shuru hona pahije.';
    return null;
  }
  if (!isValidInternationalMobile(dialCode, cleaned)) {
    return 'Barobar international mobile number takva.';
  }
  return null;
}

/// The owner number is used only for contact/UI hints and callable-function hints.
/// Real admin access is enforced by a custom claim on the server.
bool isOwnerNumber(String? phoneE164) {
  if (phoneE164 == null) return false;
  final digits = phoneE164.replaceAll(RegExp(r'[^0-9]'), '');
  final owner = AppConstants.ownerPhoneE164.replaceAll(RegExp(r'[^0-9]'), '');
  return digits == owner;
}

/// "+919876543210" -> "9876543210" for compact display.
String nationalPart(String? phoneE164) {
  if (phoneE164 == null) return '';
  final digits = phoneE164.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('91') && digits.length == 12) return digits.substring(2);
  return digits;
}
