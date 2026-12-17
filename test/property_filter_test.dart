import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/data/models/property.dart';
import 'package:rohit_property/data/models/property_filter.dart';

Property _p({
  required String id,
  String title = 'Sample Flat',
  String type = PropertyType.flat,
  String category = PropertyCategory.residential,
  String transaction = TransactionType.buy,
  int price = 5000000,
  String location = 'Wakad',
  String region = 'PCMC',
  int bhk = 2,
  int area = 900,
  String furnishing = Furnishing.unfurnished,
  String parking = Parking.open,
  String possession = PossessionStatus.ready,
  String verification = VerificationStatus.ownerSubmitted,
  String availability = AvailabilityStatus.available,
  bool featured = false,
  DateTime? createdAt,
}) {
  return Property(
    id: id,
    title: title,
    description: '$title description in $location',
    propertyType: type,
    category: category,
    transactionType: transaction,
    price: price,
    location: location,
    region: region,
    address: '$location, Pune',
    bhk: bhk,
    carpetArea: area,
    furnishing: furnishing,
    parking: parking,
    possessionStatus: possession,
    verificationStatus: verification,
    availabilityStatus: availability,
    isFeatured: featured,
    createdAt: createdAt,
  );
}

void main() {
  final items = [
    _p(id: 'a', title: '3 BHK Flat in Wakad', price: 8500000, bhk: 3, area: 1150, location: 'Wakad', verification: VerificationStatus.agentVerified, featured: true, createdAt: DateTime(2026, 1, 3)),
    _p(id: 'b', title: '2 BHK Flat in Wakad', price: 6200000, bhk: 2, area: 820, location: 'Wakad', furnishing: Furnishing.furnished, createdAt: DateTime(2026, 1, 2)),
    _p(id: 'c', title: 'Office in Kharadi', type: PropertyType.office, category: PropertyCategory.commercial, transaction: TransactionType.rent, price: 85000, bhk: 0, area: 1450, location: 'Kharadi', region: 'PMC', parking: Parking.none, createdAt: DateTime(2026, 1, 1)),
    _p(id: 'd', title: 'Plot in Ravet', type: PropertyType.plot, category: PropertyCategory.plot, price: 9500000, bhk: 0, area: 2400, location: 'Ravet', availability: AvailabilityStatus.sold),
    _p(id: 'e', title: '1 BHK in Baner', price: 4200000, bhk: 1, area: 620, location: 'Baner', region: 'PMC', possession: PossessionStatus.underConstruction, createdAt: DateTime(2026, 1, 4)),
  ];

  test('unavailable properties are never matched', () {
    final result = applyPropertyFilter(items, const PropertyFilter());
    expect(result.map((e) => e.id), isNot(contains('d')));
    expect(result.length, 4);
  });

  test('filters by transaction, type and category', () {
    final rent = applyPropertyFilter(items, const PropertyFilter(transactionType: TransactionType.rent));
    expect(rent.map((e) => e.id), ['c']);

    final offices = applyPropertyFilter(items, const PropertyFilter(category: PropertyCategory.commercial, propertyType: PropertyType.office));
    expect(offices.map((e) => e.id), ['c']);
  });

  test('filters by location, budget, BHK and area', () {
    final result = applyPropertyFilter(items, const PropertyFilter(location: 'wakad', minPrice: 7000000, maxPrice: 9000000, bhk: 3, minArea: 1000));
    expect(result.map((e) => e.id), ['a']);
  });

  test('filters by furnishing, parking, possession and verified only', () {
    final furnished = applyPropertyFilter(items, const PropertyFilter(furnishing: Furnishing.furnished));
    expect(furnished.map((e) => e.id), ['b']);

    final noParking = applyPropertyFilter(items, const PropertyFilter(parkingAvailable: false));
    expect(noParking.map((e) => e.id), ['c']);

    final underConstruction = applyPropertyFilter(items, const PropertyFilter(possessionStatus: PossessionStatus.underConstruction));
    expect(underConstruction.map((e) => e.id), ['e']);

    final verified = applyPropertyFilter(items, const PropertyFilter(verifiedOnly: true));
    expect(verified.map((e) => e.id), ['a']);
  });

  test('text query requires every word to match', () {
    final result = applyPropertyFilter(items, const PropertyFilter(query: 'flat wakad'));
    expect(result.map((e) => e.id).toSet(), {'a', 'b'});

    final none = applyPropertyFilter(items, const PropertyFilter(query: 'flat kharadi'));
    expect(none, isEmpty);
  });

  test('sorts by price and area', () {
    final lowHigh = applyPropertyFilter(items, const PropertyFilter(sort: PropertySort.priceLowHigh));
    expect(lowHigh.map((e) => e.id), ['c', 'e', 'b', 'a']);

    final highLow = applyPropertyFilter(items, const PropertyFilter(sort: PropertySort.priceHighLow));
    expect(highLow.map((e) => e.id), ['a', 'b', 'e', 'c']);

    final largest = applyPropertyFilter(items, const PropertyFilter(sort: PropertySort.areaLargest));
    expect(largest.map((e) => e.id), ['c', 'a', 'b', 'e']);
  });

  test('presets set the right filters and clearFilters keeps query and sort', () {
    const base = PropertyFilter(query: 'wakad', sort: PropertySort.priceHighLow, verifiedOnly: true);
    final buy = base.applyPreset('buy');
    expect(buy.transactionType, TransactionType.buy);
    expect(buy.verifiedOnly, isTrue);
    expect(buy.query, 'wakad');

    final shops = const PropertyFilter().applyPreset('shops');
    expect(shops.category, PropertyCategory.commercial);
    expect(shops.propertyType, PropertyType.shop);

    final plots = const PropertyFilter().applyPreset('plots');
    expect(plots.category, PropertyCategory.plot);
    expect(plots.propertyType, PropertyType.plot);

    final cleared = base.clearFilters();
    expect(cleared.hasFilters, isTrue); // query still there
    expect(cleared.verifiedOnly, isFalse);
    expect(cleared.sort, PropertySort.priceHighLow);
  });

  test('activeFilterCount excludes query and sort', () {
    const filter = PropertyFilter(query: 'abc', sort: PropertySort.areaLargest, transactionType: TransactionType.buy, bhk: 2, verifiedOnly: true);
    expect(filter.activeFilterCount, 3);
    expect(filter.hasFilters, isTrue);
  });

  test('recommendedFrom ranks verified and complete listings first', () {
    final recommended = recommendedFrom(items, limit: 2);
    expect(recommended.length, 2);
    expect(recommended.first.id, 'a');
  });
}
