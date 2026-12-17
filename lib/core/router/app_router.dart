import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/banner_item.dart';
import '../../data/models/property.dart';
import '../../features/admin/presentation/admin_banner_editor_screen.dart';
import '../../features/admin/presentation/admin_banners_screen.dart';
import '../../features/admin/presentation/admin_broadcast_screen.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_leads_screen.dart';
import '../../features/admin/presentation/admin_listings_screen.dart';
import '../../features/admin/presentation/admin_properties_screen.dart';
import '../../features/admin/presentation/admin_property_editor_screen.dart';
import '../../features/admin/presentation/admin_settings_screen.dart';
import '../../features/admin/presentation/widgets/admin_gate.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/joint_venture/presentation/joint_venture_screen.dart';
import '../../features/legal/presentation/legal_screen.dart';
import '../../features/list_property/presentation/list_property_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/favourites_screen.dart';
import '../../features/profile/presentation/my_enquiries_screen.dart';
import '../../features/profile/presentation/my_listings_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/property/presentation/property_detail_screen.dart';
import '../../features/redevelopment/presentation/redevelopment_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/shell/presentation/main_shell.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../app_keys.dart';
import '../widgets/common_widgets.dart';

/// App navigation. Customer tabs live in a stateful shell; every admin route
/// is wrapped in [AdminGate] so no admin screen builds without the server-set
/// `admin: true` custom claim.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/search', builder: (_, __) => const SearchScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/list-property', builder: (_, __) => const ListPropertyScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/redevelopment', builder: (_, __) => const RedevelopmentScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())]),
        ],
      ),
      GoRoute(
        path: '/property/:id',
        builder: (_, state) => PropertyDetailScreen(propertyId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/joint-venture', builder: (_, __) => const JointVentureScreen()),
      GoRoute(path: '/favourites', builder: (_, __) => const FavouritesScreen()),
      GoRoute(path: '/my-listings', builder: (_, __) => const MyListingsScreen()),
      GoRoute(path: '/my-enquiries', builder: (_, __) => const MyEnquiriesScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(
        path: '/legal/:type',
        builder: (_, state) {
          final type = state.pathParameters['type'];
          final document = switch (type) {
            'privacy' => LegalDocument.privacy,
            'data-deletion' => LegalDocument.dataDeletion,
            _ => LegalDocument.terms,
          };
          return LegalScreen(document: document);
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminGate(child: AdminDashboardScreen()),
        routes: [
          GoRoute(
            path: 'properties',
            builder: (_, __) => const AdminGate(child: AdminPropertiesScreen()),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => AdminGate(
                  child: AdminPropertyEditorScreen(
                    existing: state.extra is Property ? state.extra as Property : null,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(path: 'listings', builder: (_, __) => const AdminGate(child: AdminListingsScreen())),
          GoRoute(path: 'leads', builder: (_, __) => const AdminGate(child: AdminLeadsScreen())),
          GoRoute(
            path: 'banners',
            builder: (_, __) => const AdminGate(child: AdminBannersScreen()),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (_, state) => AdminGate(
                  child: AdminBannerEditorScreen(
                    existing: state.extra is BannerItem ? state.extra as BannerItem : null,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(path: 'settings', builder: (_, __) => const AdminGate(child: AdminSettingsScreen())),
          GoRoute(path: 'broadcast', builder: (_, __) => const AdminGate(child: AdminBroadcastScreen())),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page nahi mili')),
      body: EmptyState(
        icon: Icons.explore_off_outlined,
        title: 'Page nahi mili',
        message: 'Ha link chook aahe kiva page hataun takle aahe.',
        actionLabel: 'Home var jaa',
        onAction: () => context.go('/home'),
      ),
    ),
  );
});
