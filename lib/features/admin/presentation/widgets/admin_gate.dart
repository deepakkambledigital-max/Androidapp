import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../state/auth_providers.dart';

/// Server-verified admin guard. Admin screens are not built until the ID token
/// carries the `admin: true` custom claim set by Cloud Functions.
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAsync = ref.watch(adminStatusProvider);
    return adminAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('Admin access verify hot aahe…', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: ErrorState(
          title: 'Admin access verify nahi zala',
          message: friendlyError(error),
          onRetry: () => ref.read(adminStatusProvider.notifier).reload(),
        ),
      ),
      data: (isAdmin) {
        if (isAdmin) return child;
        return Scaffold(
          appBar: AppBar(title: const Text('Admin Panel')),
          body: EmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'Admin access nahi aahe',
            message: 'He area fakt Rohit Properties admin sathi aahe. Admin access server-side custom claim ne verify hota aahe, mhanun doosre users sathi he screen blocked aahe.',
            actionLabel: 'Profile var jayein',
            onAction: () => context.go('/profile'),
          ),
        );
      },
    );
  }
}
