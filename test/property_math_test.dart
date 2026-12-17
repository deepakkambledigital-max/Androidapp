import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/utils/property_math.dart';
import 'package:rohit_property/data/models/app_config.dart';
import 'package:rohit_property/data/models/property.dart';

Property _property({
  String transactionType = TransactionType.buy,
  String possession = PossessionStatus.ready,
  int price = 1000000,
}) {
  return Property(
    id: 'p1',
    title: 'Sample Property',
    description: 'Sample description for testing.',
    propertyType: PropertyType.flat,
    category: PropertyCategory.residential,
    transactionType: transactionType,
    price: price,
    location: 'Wakad',
    region: 'PCMC',
    address: 'Wakad, Pune',
    carpetArea: 800,
    possessionStatus: possession,
  );
}

void main() {
  group('EMI calculator', () {
    test('matches standard reducing-balance formula', () {
      final emi = calculateEmi(principal: 1000000, annualInterestPercent: 8.5, tenureYears: 20);
      expect(emi, closeTo(8678.32, 0.5));
    });

    test('zero principal or tenure returns zero', () {
      expect(calculateEmi(principal: 0, annualInterestPercent: 8.5, tenureYears: 20), 0);
      expect(calculateEmi(principal: 100000, annualInterestPercent: 8.5, tenureYears: 0), 0);
    });

    test('zero interest divides principal by months', () {
      expect(calculateEmi(principal: 120000, annualInterestPercent: 0, tenureYears: 1), 10000);
    });
  });

  group('price break-up', () {
    const config = AppConfig();

    test('ready buy property includes stamp duty and registration only', () {
      final b = computePriceBreakdown(_property(), config);
      expect(b.agreementValue, 1000000);
      expect(b.stampDuty, closeTo(60000, 0.01));
      expect(b.registration, closeTo(10000, 0.01));
      expect(b.gst, 0);
      expect(b.total, closeTo(1070000, 0.01));
    });

    test('under-construction buy property also includes GST', () {
      final b = computePriceBreakdown(_property(possession: PossessionStatus.underConstruction), config);
      expect(b.gst, closeTo(50000, 0.01));
      expect(b.total, closeTo(1120000, 0.01));
    });

    test('rent listing has no government charges', () {
      final b = computePriceBreakdown(_property(transactionType: TransactionType.rent, price: 25000), config);
      expect(b.stampDuty, 0);
      expect(b.registration, 0);
      expect(b.gst, 0);
      expect(b.total, 25000);
    });
  });
}
