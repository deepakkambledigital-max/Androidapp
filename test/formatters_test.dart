import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/utils/formatters.dart';

void main() {
  group('INR formatting', () {
    test('formats Indian grouping', () {
      expect(formatINR(8500000), '₹85,00,000');
      expect(formatINR(1234), '₹1,234');
      expect(formatINR(999), '₹999');
      expect(formatINR(0), '₹0');
      expect(formatINR(null), '₹—');
    });

    test('number only formatting', () {
      expect(formatINR(1234, symbol: false), '1,234');
      expect(formatIndianNumber(125000), '1,25,000');
      expect(formatIndianNumber(null), '—');
    });

    test('compact INR labels', () {
      expect(formatCompactINR(8500000), '₹85 Lakh');
      expect(formatCompactINR(12500000), '₹1.25 Cr');
      expect(formatCompactINR(2000000), '₹20 Lakh');
      expect(formatCompactINR(25000), '₹25K');
      expect(formatCompactINR(null), '₹—');
    });
  });

  group('other formatters', () {
    test('phone display', () {
      expect(formatPhoneDisplay('+919876543210'), '+91 9876543210');
      expect(formatPhoneDisplay(null), '—');
    });

    test('parsers strip non digits', () {
      expect(parseIntOrNull('₹12,000'), 12000);
      expect(parseIntOrNull(''), isNull);
      expect(parseDoubleOrNull('18.5983'), 18.5983);
      expect(parseDoubleOrNull('abc'), isNull);
    });

    test('initials', () {
      expect(initialsOf('Rahul Sharma'), 'RS');
      expect(initialsOf('rohit'), 'R');
      expect(initialsOf('  '), 'U');
    });
  });
}
