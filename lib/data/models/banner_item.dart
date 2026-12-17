import 'model_utils.dart';

abstract final class BannerAction {
  static const none = 'none';
  static const search = 'search';
  static const redevelopment = 'redevelopment';
  static const jointVenture = 'joint_venture';
  static const url = 'url';
  static const values = [none, search, redevelopment, jointVenture, url];
  static String label(String value) {
    switch (value) {
      case search:
        return 'Search preset';
      case redevelopment:
        return 'Redevelopment form';
      case jointVenture:
        return 'Joint Venture form';
      case url:
        return 'External link';
      default:
        return 'No action';
    }
  }
}

/// Firestore `banners/{bannerId}`. Admin editable, public read.
class BannerItem {
  const BannerItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.imageUrl = '',
    this.actionType = BannerAction.none,
    this.actionTarget = '',
    this.isActive = true,
    this.sortOrder = 0,
    this.theme = 'navy',
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String actionType;
  final String actionTarget;
  final bool isActive;
  final int sortOrder;

  /// Visual theme when there is no image: navy / royal / gold / emerald.
  final String theme;

  factory BannerItem.fromDoc(String id, Map<String, dynamic> data) => BannerItem(
        id: id,
        title: asString(data['title']),
        subtitle: asString(data['subtitle']),
        imageUrl: asString(data['imageUrl']),
        actionType: asString(data['actionType'], fallback: BannerAction.none),
        actionTarget: asString(data['actionTarget']),
        isActive: asBool(data['isActive'], fallback: true),
        sortOrder: asInt(data['sortOrder']),
        theme: asString(data['theme'], fallback: 'navy'),
      );

  Map<String, dynamic> toMap() => {
        'bannerId': id,
        'title': title,
        'subtitle': subtitle,
        'imageUrl': imageUrl,
        'actionType': actionType,
        'actionTarget': actionTarget,
        'isActive': isActive,
        'sortOrder': sortOrder,
        'theme': theme,
      };

  BannerItem copyWith({
    String? title,
    String? subtitle,
    String? imageUrl,
    String? actionType,
    String? actionTarget,
    bool? isActive,
    int? sortOrder,
    String? theme,
  }) =>
      BannerItem(
        id: id,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        imageUrl: imageUrl ?? this.imageUrl,
        actionType: actionType ?? this.actionType,
        actionTarget: actionTarget ?? this.actionTarget,
        isActive: isActive ?? this.isActive,
        sortOrder: sortOrder ?? this.sortOrder,
        theme: theme ?? this.theme,
      );

  /// Local fallback banners when admin has not added any yet.
  static List<BannerItem> get defaults => const [
        BannerItem(
          id: 'default_buy',
          title: 'Buy Your Dream Home',
          subtitle: 'Verified options across PMC & PCMC, with clear guidance at every step.',
          actionType: BannerAction.search,
          actionTarget: 'buy',
          theme: 'navy',
          sortOrder: 0,
        ),
        BannerItem(
          id: 'default_residential',
          title: 'Premium Residential Properties',
          subtitle: 'Flats and bungalows in Wakad, Baner, Hinjewadi and more.',
          actionType: BannerAction.search,
          actionTarget: 'flats',
          theme: 'royal',
          sortOrder: 1,
        ),
        BannerItem(
          id: 'default_commercial',
          title: 'Commercial Properties',
          subtitle: 'High-visibility shops, offices and warehouses for your business.',
          actionType: BannerAction.search,
          actionTarget: 'shops',
          theme: 'gold',
          sortOrder: 2,
        ),
        BannerItem(
          id: 'default_plots',
          title: 'Residential Plots & Land',
          subtitle: 'Explore clear-title land options for your next project.',
          actionType: BannerAction.search,
          actionTarget: 'plots',
          theme: 'emerald',
          sortOrder: 3,
        ),
        BannerItem(
          id: 'default_redevelopment',
          title: 'Redevelopment Opportunities',
          subtitle: 'Transform your old society into a modern residential project.',
          actionType: BannerAction.redevelopment,
          theme: 'navy',
          sortOrder: 4,
        ),
        BannerItem(
          id: 'default_jv',
          title: 'Joint Venture Opportunities',
          subtitle: 'Your land. Our development opportunity. Let’s discuss.',
          actionType: BannerAction.jointVenture,
          theme: 'gold',
          sortOrder: 5,
        ),
      ];
}
