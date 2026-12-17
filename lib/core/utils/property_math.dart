import '../../data/models/app_config.dart';
import '../../data/models/property.dart';

/// Indicative price break-up. Rates come from app_settings/app_config and are
/// never treated as permanent government charges.
class PriceBreakdown {
  const PriceBreakdown({
    required this.agreementValue,
    required this.stampDuty,
    required this.registration,
    required this.gst,
    required this.total,
  });

  final double agreementValue;
  final double stampDuty;
  final double registration;
  final double gst;
  final double total;

  double get stampDutyPercent => agreementValue == 0 ? 0 : stampDuty / agreementValue * 100;
  double get registrationPercent => agreementValue == 0 ? 0 : registration / agreementValue * 100;
}

/// Computes the estimated break-up for a purchase. Rent listings do not show
/// this table. GST applies only to under-construction purchases.
PriceBreakdown computePriceBreakdown(Property property, AppConfig config) {
  final value = property.price.toDouble();
  if (property.transactionType != TransactionType.buy) {
    return PriceBreakdown(
      agreementValue: value,
      stampDuty: 0,
      registration: 0,
      gst: 0,
      total: value,
    );
  }
  final stamp = value * config.stampDutyPercent / 100;
  final registration = value * config.registrationPercent / 100;
  final gst = property.possessionStatus == PossessionStatus.underConstruction
      ? value * config.gstPercent / 100
      : 0.0;
  return PriceBreakdown(
    agreementValue: value,
    stampDuty: stamp,
    registration: registration,
    gst: gst,
    total: value + stamp + registration + gst,
  );
}

/// Standard reducing-balance EMI: P*r*(1+r)^n / ((1+r)^n - 1).
double calculateEmi({
  required double principal,
  required double annualInterestPercent,
  required int tenureYears,
}) {
  if (principal <= 0 || tenureYears <= 0) return 0;
  final monthlyRate = annualInterestPercent / 12 / 100;
  final months = tenureYears * 12;
  if (monthlyRate <= 0) return principal / months;
  final factor = _pow(1 + monthlyRate, months);
  return principal * monthlyRate * factor / (factor - 1);
}

double _pow(double base, int exponent) {
  // Dart's math.pow returns num; a tiny loop-free wrapper keeps the formula clear.
  var result = 1.0;
  var b = base;
  var e = exponent;
  while (e > 0) {
    if (e.isOdd) result *= b;
    b *= b;
    e >>= 1;
  }
  return result;
}
