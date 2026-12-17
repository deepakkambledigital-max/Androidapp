import 'dart:math' as math;

import 'property.dart';

enum PropertySort {
  newest,
  priceLowHigh,
  priceHighLow,
  areaLargest,
}

extension PropertySortX on PropertySort {
  String get label {
    switch (this) {
      case PropertySort.newest:
        return 'Newest First';
      case PropertySort.priceLowHigh:
        return 'Price: Low to High';
      case PropertySort.priceHighLow:
        return 'Price: High to Low';
      case PropertySort.areaLargest:
        return 'Area: Largest First';
    }
  }

  String get field {
    switch (this) {
      case PropertySort.newest:
        return 'createdAt';
      case PropertySort.priceLowHigh:
      case PropertySort.priceHighLow:
        return 'price';
      case PropertySort.areaLargest:
        return 'carpetArea';
    }
  }

  bool get descending => this == PropertySort.newest || this == PropertySort.priceHighLow || this == PropertySort.areaLargest;
}

// Sentinel used by copyWith so callers can explicitly clear nullable filters.
const Object _unset = Object();

/// All customer search filters in one immutable value object.
class PropertyFilter {
  const PropertyFilter({
    this.query = '',
    this.transactionType,
    this.propertyType,
    this.category,
    this.location,
    this.minPrice,
    this.maxPrice,
    this.bhk,
    this.minArea,
    this.maxArea,
    this.furnishing,
    this.parkingAvailable,
    this.possessionStatus,
    this.verifiedOnly = false,
    this.sort = PropertySort.newest,
  });

  final String query;
  final String? transactionType;
  final String? propertyType;
  final String? category;
  final String? location;
  final int? minPrice;
  final int? maxPrice;
  final int? bhk;
  final int? minArea;
  final int? maxArea;
  final String? furnishing;
  final bool? parkingAvailable;
  final String? possessionStatus;
  final bool verifiedOnly;
  final PropertySort sort;

  bool get hasFilters =>
      activeFilterCount > 0 || query.trim().isNotEmpty;

  /// Count of chip filters, excluding the text query and sort.
  int get activeFilterCount {
    var count = 0;
    if (transactionType != null) count++;
    if (propertyType != null) count++;
    if (category != null) count++;
    if (location != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (bhk != null) count++;
    if (minArea != null || maxArea != null) count++;
    if (furnishing != null) count++;
    if (parkingAvailable != null) count++;
    if (possessionStatus != null) count++;
    if (verifiedOnly) count++;
    return count;
  }

  PropertyFilter copyWith({
    String? query,
    Object? transactionType = _unset,
    Object? propertyType = _unset,
    Object? category = _unset,
    Object? location = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    Object? bhk = _unset,
    Object? minArea = _unset,
    Object? maxArea = _unset,
    Object? furnishing = _unset,
    Object? parkingAvailable = _unset,
    Object? possessionStatus = _unset,
    bool? verifiedOnly,
    PropertySort? sort,
  }) {
    return PropertyFilter(
      query: query ?? this.query,
      transactionType: identical(transactionType, _unset) ? this.transactionType : transactionType as String?,
      propertyType: identical(propertyType, _unset) ? this.propertyType : propertyType as String?,
      category: identical(category, _unset) ? this.category : category as String?,
      location: identical(location, _unset) ? this.location : location as String?,
      minPrice: identical(minPrice, _unset) ? this.minPrice : minPrice as int?,
      maxPrice: identical(maxPrice, _unset) ? this.maxPrice : maxPrice as int?,
      bhk: identical(bhk, _unset) ? this.bhk : bhk as int?,
      minArea: identical(minArea, _unset) ? this.minArea : minArea as int?,
      maxArea: identical(maxArea, _unset) ? this.maxArea : maxArea as int?,
      furnishing: identical(furnishing, _unset) ? this.furnishing : furnishing as String?,
      parkingAvailable: identical(parkingAvailable, _unset) ? this.parkingAvailable : parkingAvailable as bool?,
      possessionStatus: identical(possessionStatus, _unset) ? this.possessionStatus : possessionStatus as String?,
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      sort: sort ?? this.sort,
    );
  }

  PropertyFilter clearFilters() => PropertyFilter(query: query, sort: sort);

  /// Presets used by home category cards, banners and deep links.
  PropertyFilter applyPreset(String? preset) {
    switch (preset) {
      case 'buy':
        return copyWith(transactionType: TransactionType.buy, propertyType: null, category: null);
      case 'rent':
        return copyWith(transactionType: TransactionType.rent, propertyType: null, category: null);
      case 'flats':
        return copyWith(category: PropertyCategory.residential, propertyType: PropertyType.flat, transactionType: null);
      case 'shops':
        return copyWith(category: PropertyCategory.commercial, propertyType: PropertyType.shop, transactionType: null);
      case 'offices':
        return copyWith(category: PropertyCategory.commercial, propertyType: PropertyType.office, transactionType: null);
      case 'plots':
        return copyWith(category: PropertyCategory.plot, propertyType: PropertyType.plot, transactionType: null);
      default:
        return this;
    }
  }

  /// Case-insensitive client-side matching over paginated properties.
  bool matches(Property p) {
    if (!p.isAvailable) return false;
    if (transactionType != null && p.transactionType != transactionType) return false;
    if (propertyType != null && p.propertyType != propertyType) return false;
    if (category != null && p.category != category) return false;
    if (location != null && p.location.toLowerCase() != location!.toLowerCase()) return false;
    if (minPrice != null && p.price < minPrice!) return false;
    if (maxPrice != null && p.price > maxPrice!) return false;
    if (bhk != null && p.bhk != bhk) return false;
    if (minArea != null && p.carpetArea < minArea!) return false;
    if (maxArea != null && p.carpetArea > maxArea!) return false;
    if (furnishing != null && p.furnishing != furnishing) return false;
    if (parkingAvailable == true && !p.hasParking) return false;
    if (parkingAvailable == false && p.hasParking) return false;
    if (possessionStatus != null && p.possessionStatus != possessionStatus) return false;
    if (verifiedOnly && !p.isVerified) return false;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final haystack = [
      p.title,
      p.projectName,
      p.location,
      p.region,
      p.address,
      p.description,
      p.category,
      PropertyCategory.label(p.category),
      p.propertyType,
      PropertyType.label(p.propertyType),
      PropertyType.shortLabel(p.propertyType),
      p.bhkLabel,
      p.displayId,
    ].join(' ').toLowerCase();
    // Every word must match at least one searchable field.
    return q.split(RegExp(r'\s+')).every(haystack.contains);
  }
}

/// Applies the filter and keeps server order for empty/identical sorts.
List<Property> applyPropertyFilter(List<Property> items, PropertyFilter filter) {
  final result = items.where(filter.matches).toList();
  switch (filter.sort) {
    case PropertySort.newest:
      break; // Server order is already newest-first.
    case PropertySort.priceLowHigh:
      result.sort((a, b) => a.price.compareTo(b.price));
    case PropertySort.priceHighLow:
      result.sort((a, b) => b.price.compareTo(a.price));
    case PropertySort.areaLargest:
      result.sort((a, b) => b.carpetArea.compareTo(a.carpetArea));
  }
  return result;
}

/// Deterministic "recommended" list for home: verified and well-rounded listings first.
List<Property> recommendedFrom(List<Property> items, {int limit = 6}) {
  final copy = [...items];
  copy.sort((a, b) {
    int score(Property p) =>
        (p.isVerified ? 2 : 0) +
        (p.isFeatured ? 2 : 0) +
        (p.images.isNotEmpty ? 1 : 0) +
        (p.description.length > 80 ? 1 : 0);
    final byScore = score(b).compareTo(score(a));
    if (byScore != 0) return byScore;
    final bd = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final ad = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return bd.compareTo(ad);
  });
  return copy.take(math.min(limit, copy.length)).toList();
}
