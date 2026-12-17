import 'model_utils.dart';

class SupportedLocation {
  const SupportedLocation({required this.name, required this.region});
  final String name;
  final String region; // PCMC or PMC

  factory SupportedLocation.fromMap(Map<String, dynamic> map) => SupportedLocation(
        name: asString(map['name']),
        region: asString(map['region'], fallback: 'PCMC'),
      );

  Map<String, dynamic> toMap() => {'name': name, 'region': region};
}

class PropertyCategoryConfig {
  const PropertyCategoryConfig({required this.id, required this.label, this.active = true});
  final String id; // residential / commercial / plot
  final String label;
  final bool active;

  factory PropertyCategoryConfig.fromMap(Map<String, dynamic> map) => PropertyCategoryConfig(
        id: asString(map['id']),
        label: asString(map['label'], fallback: asString(map['id'])),
        active: asBool(map['active'], fallback: true),
      );

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'active': active};
}

/// Dynamic app configuration stored in app_settings/app_config.
/// Defaults keep the app fully usable before an admin saves settings.
class AppConfig {
  const AppConfig({
    this.supportedLocations = defaultLocations,
    this.propertyCategories = defaultCategories,
    this.budgetOptions = defaultBudgetOptions,
    this.stampDutyPercent = 6.0,
    this.registrationPercent = 1.0,
    this.gstPercent = 5.0,
    this.newPropertyNotifications = true,
    this.announcementNotifications = true,
    this.playStoreUrl = '',
  });

  final List<SupportedLocation> supportedLocations;
  final List<PropertyCategoryConfig> propertyCategories;
  final List<int> budgetOptions;
  final double stampDutyPercent;
  final double registrationPercent;
  final double gstPercent;
  final bool newPropertyNotifications;
  final bool announcementNotifications;
  final String playStoreUrl;

  static const List<SupportedLocation> defaultLocations = [
    SupportedLocation(name: 'Wakad', region: 'PCMC'),
    SupportedLocation(name: 'Hinjewadi', region: 'PCMC'),
    SupportedLocation(name: 'Pimpri', region: 'PCMC'),
    SupportedLocation(name: 'Chinchwad', region: 'PCMC'),
    SupportedLocation(name: 'Moshi', region: 'PCMC'),
    SupportedLocation(name: 'Ravet', region: 'PCMC'),
    SupportedLocation(name: 'Punawale', region: 'PCMC'),
    SupportedLocation(name: 'Tathawade', region: 'PCMC'),
    SupportedLocation(name: 'Akurdi', region: 'PCMC'),
    SupportedLocation(name: 'Nigdi', region: 'PCMC'),
    SupportedLocation(name: 'Pimple Saudagar', region: 'PCMC'),
    SupportedLocation(name: 'Pimple Nilakh', region: 'PCMC'),
    SupportedLocation(name: 'Bhosari', region: 'PCMC'),
    SupportedLocation(name: 'Chikhali', region: 'PCMC'),
    SupportedLocation(name: 'Charholi', region: 'PCMC'),
    SupportedLocation(name: 'Dudulgaon', region: 'PCMC'),
    SupportedLocation(name: 'Baner', region: 'PMC'),
    SupportedLocation(name: 'Balewadi', region: 'PMC'),
    SupportedLocation(name: 'Aundh', region: 'PMC'),
    SupportedLocation(name: 'Bavdhan', region: 'PMC'),
    SupportedLocation(name: 'Kothrud', region: 'PMC'),
    SupportedLocation(name: 'Hadapsar', region: 'PMC'),
    SupportedLocation(name: 'Wagholi', region: 'PMC'),
    SupportedLocation(name: 'Kharadi', region: 'PMC'),
    SupportedLocation(name: 'Viman Nagar', region: 'PMC'),
    SupportedLocation(name: 'Magarpatta', region: 'PMC'),
  ];

  static const List<PropertyCategoryConfig> defaultCategories = [
    PropertyCategoryConfig(id: 'residential', label: 'Residential'),
    PropertyCategoryConfig(id: 'commercial', label: 'Commercial'),
    PropertyCategoryConfig(id: 'plot', label: 'Plot & Land'),
  ];

  static const List<int> defaultBudgetOptions = [
    2000000,
    4000000,
    6000000,
    8000000,
    10000000,
    15000000,
    20000000,
  ];

  factory AppConfig.fromMap(Map<String, dynamic> map) {
    final rawLocations = map['supportedLocations'];
    final locations = rawLocations is List
        ? rawLocations
            .whereType<Map>()
            .map((e) => SupportedLocation.fromMap(Map<String, dynamic>.from(e)))
            .where((e) => e.name.isNotEmpty)
            .toList()
        : <SupportedLocation>[];
    final rawCategories = map['propertyCategories'];
    final categories = rawCategories is List
        ? rawCategories
            .whereType<Map>()
            .map((e) => PropertyCategoryConfig.fromMap(Map<String, dynamic>.from(e)))
            .where((e) => e.id.isNotEmpty)
            .toList()
        : <PropertyCategoryConfig>[];
    final rawBudgets = map['budgetOptions'];
    final budgets = rawBudgets is List
        ? rawBudgets.map((e) => asInt(e)).where((e) => e > 0).toList()
        : <int>[];
    final notifications = asMap(map['notificationSettings']);
    return AppConfig(
      supportedLocations: locations.isEmpty ? defaultLocations : locations,
      propertyCategories: categories.isEmpty ? defaultCategories : categories,
      budgetOptions: budgets.isEmpty ? defaultBudgetOptions : budgets,
      stampDutyPercent: asDoubleOrNull(map['stampDutyPercent']) ?? 6.0,
      registrationPercent: asDoubleOrNull(map['registrationPercent']) ?? 1.0,
      gstPercent: asDoubleOrNull(map['gstPercent']) ?? 5.0,
      newPropertyNotifications: asBool(notifications['newProperties'], fallback: true),
      announcementNotifications: asBool(notifications['announcements'], fallback: true),
      playStoreUrl: asString(map['playStoreUrl']),
    );
  }

  Map<String, dynamic> toMap() => {
        'supportedLocations': supportedLocations.map((e) => e.toMap()).toList(),
        'propertyCategories': propertyCategories.map((e) => e.toMap()).toList(),
        'budgetOptions': budgetOptions,
        'stampDutyPercent': stampDutyPercent,
        'registrationPercent': registrationPercent,
        'gstPercent': gstPercent,
        'notificationSettings': {
          'newProperties': newPropertyNotifications,
          'announcements': announcementNotifications,
        },
        'playStoreUrl': playStoreUrl,
      };

  List<PropertyCategoryConfig> get activeCategories =>
      propertyCategories.where((c) => c.active).toList();

  String categoryLabel(String id) {
    for (final c in propertyCategories) {
      if (c.id == id) return c.label;
    }
    return id.isEmpty ? 'Property' : id[0].toUpperCase() + id.substring(1);
  }

  String regionFor(String location) {
    for (final l in supportedLocations) {
      if (l.name.toLowerCase() == location.toLowerCase()) return l.region;
    }
    return '';
  }

  List<String> get locationNames => supportedLocations.map((e) => e.name).toList();
}
