import 'package:flutter/material.dart';

import '../app_keys.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';

/// White card with rounded corners, a subtle border and soft shadow.
/// No gold border by default: gold is reserved for emphasis.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.margin,
    this.color = AppColors.card,
    this.borderColor = AppColors.border,
    this.radius = 20,
    this.shadow = true,
    this.clip = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;
  final Color color;
  final Color borderColor;
  final double radius;
  final bool shadow;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
        boxShadow: shadow ? AppColors.softShadow : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          color: Colors.transparent,
          child: onTap == null
              ? Padding(padding: padding, child: child)
              : InkWell(
                  onTap: onTap,
                  borderRadius: borderRadius,
                  child: Padding(padding: padding, child: child),
                ),
        ),
      ),
    );
  }
}

enum AppButtonVariant { primary, gold, whatsapp, outline, soft, danger, ghost }

/// Standard button with loading state and brand variants.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
    this.expanded = true,
    this.height = 52,
    this.fontSize = 14.5,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final AppButtonVariant variant;
  final bool expanded;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    late Color background;
    late Color foreground;
    Border? border;
    List<BoxShadow>? shadow;
    switch (variant) {
      case AppButtonVariant.primary:
        background = AppColors.navy;
        foreground = Colors.white;
        shadow = AppColors.buttonShadow;
        break;
      case AppButtonVariant.gold:
        background = AppColors.gold;
        foreground = AppColors.navy;
        shadow = [BoxShadow(color: AppColors.gold.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))];
        break;
      case AppButtonVariant.whatsapp:
        background = AppColors.whatsapp;
        foreground = Colors.white;
        shadow = [BoxShadow(color: AppColors.whatsapp.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 8))];
        break;
      case AppButtonVariant.outline:
        background = Colors.white;
        foreground = AppColors.navy;
        border = Border.all(color: const Color(0xFFD3DBE7), width: 1.2);
        break;
      case AppButtonVariant.soft:
        background = const Color(0xFFEAF0F8);
        foreground = AppColors.navy;
        break;
      case AppButtonVariant.danger:
        background = const Color(0xFFFDECEC);
        foreground = AppColors.danger;
        border = Border.all(color: const Color(0xFFF7C4C4));
        break;
      case AppButtonVariant.ghost:
        background = Colors.transparent;
        foreground = AppColors.royal;
        break;
    }
    final disabled = onPressed == null || isLoading;
    final button = Opacity(
      opacity: onPressed == null && !isLoading ? 0.55 : 1,
      child: Container(
        height: context.sp(height),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
          border: border,
          boxShadow: disabled ? null : shadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  if (isLoading)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: foreground),
                    )
                  else if (icon != null)
                    Icon(icon, size: 19, color: foreground),
                  if (isLoading || icon != null) const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: context.fs(fontSize),
                        color: foreground,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 12),
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(40, 36)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionLabel!, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.royal),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The gold tick is shown only for recorded verification states. An
/// owner-submitted listing gets a neutral label, never a verified badge.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, required this.verificationStatus, this.compact = false, this.showOwnerLabel = false});
  final String verificationStatus;
  final bool compact;
  final bool showOwnerLabel;

  @override
  Widget build(BuildContext context) {
    final verified = verificationStatus != 'owner_submitted' && verificationStatus.isNotEmpty;
    if (!verified && !showOwnerLabel) return const SizedBox.shrink();
    final label = _label(verificationStatus);
    final bg = verified ? const Color(0xFFFFF6D8) : const Color(0xFFF0F2F6);
    final fg = verified ? const Color(0xFF7A5B00) : AppColors.textSecondary;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(verified ? Icons.verified_rounded : Icons.info_outline_rounded, size: compact ? 13 : 15, color: verified ? AppColors.goldDeep : AppColors.textSecondary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: compact ? 10.5 : 12, color: fg, height: 1.1),
            ),
          ),
        ],
      ),
    );
  }

  static String _label(String status) {
    switch (status) {
      case 'agent_verified':
        return 'Agent Verified';
      case 'documents_reviewed':
        return 'Documents Reviewed';
      case 'rera_registered':
        return 'MahaRERA Registered';
      default:
        return 'Owner Submitted';
    }
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 11.5, color: color, height: 1.1)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction, this.compact = false});
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: compact ? 24 : 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: context.sp(compact ? 64 : 84),
              height: context.sp(compact ? 64 : 84),
              decoration: const BoxDecoration(color: Color(0xFFFFF6DD), shape: BoxShape.circle),
              child: Icon(icon, size: context.sp(compact ? 30 : 38), color: AppColors.goldDeep),
            ),
            SizedBox(height: context.sp(compact ? 12 : 18)),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: context.sp(6)),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: context.fs(13.5))),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: context.sp(18)),
              AppButton(label: actionLabel!, onPressed: onAction, expanded: false, height: context.sp(46), icon: Icons.refresh_rounded),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry, this.compact = false, this.title = 'Kahi load nahi zala'});
  final String message;
  final VoidCallback? onRetry;
  final bool compact;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: compact ? 20 : 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: context.sp(compact ? 60 : 78),
              height: context.sp(compact ? 60 : 78),
              decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: Icon(Icons.cloud_off_rounded, size: context.sp(compact ? 28 : 36), color: AppColors.danger),
            ),
            SizedBox(height: context.sp(compact ? 10 : 16)),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: context.sp(6)),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: context.fs(13.5))),
            if (onRetry != null) ...[
              SizedBox(height: context.sp(16)),
              AppButton(label: 'Punha Try Kara', onPressed: onRetry, expanded: false, height: context.sp(46), icon: Icons.refresh_rounded),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated skeleton block used for loading states.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, this.height = 16, this.radius = 10});
  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(const Color(0xFFE7EBF2), const Color(0xFFF5F7FA), t),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

class PropertyCardSkeleton extends StatelessWidget {
  const PropertyCardSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.zero,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 190, radius: 0),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 20),
                SizedBox(height: 12),
                SkeletonBox(width: double.infinity, height: 16),
                SizedBox(height: 8),
                SkeletonBox(width: 180, height: 13),
                SizedBox(height: 16),
                Row(children: [SkeletonBox(width: 78, height: 28, radius: 8), SizedBox(width: 8), SkeletonBox(width: 90, height: 28, radius: 8)]),
                SizedBox(height: 16),
                Row(children: [Expanded(child: SkeletonBox(height: 44, radius: 14)), SizedBox(width: 10), Expanded(child: SkeletonBox(height: 44, radius: 14))]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ListCardSkeleton extends StatelessWidget {
  const ListCardSkeleton({super.key, this.count = 4});
  final int count;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (_) => const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: AppCard(
            shadow: false,
            child: Row(
              children: [
                SkeletonBox(width: 76, height: 76, radius: 14),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 180, height: 15),
                      SizedBox(height: 9),
                      SkeletonBox(width: 130, height: 12),
                      SizedBox(height: 9),
                      SkeletonBox(width: 90, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dropdown field that follows the app input decoration and label style.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.validator,
    this.prefixIcon,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final FormFieldValidator<T>? validator;
  final IconData? prefixIcon;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label::$value::${items.length}'),
      initialValue: value,
      isExpanded: true,
      items: items,
      onChanged: onChanged,
      validator: validator,
      hint: hint == null ? null : Text(hint!, style: const TextStyle(fontSize: 14, color: Color(0xFF9AA3B2))),
      decoration: InputDecoration(labelText: label, prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20)),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.textPrimary),
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(16),
    );
  }
}

void showAppSnack(String message, {bool isError = false, bool isSuccess = false}) {
  final messenger = scaffoldMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: isError ? const Color(0xFF7F1D1D) : (isSuccess ? const Color(0xFF14532D) : AppColors.navy),
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline_rounded : (isSuccess ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded), color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel, style: const TextStyle(color: AppColors.textSecondary))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? AppColors.danger : AppColors.navy,
            minimumSize: const Size(90, 44),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Simple label/value row used in property and admin detail panels.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value, this.icon});
  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty || value.trim() == '—') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[Icon(icon, size: 17, color: AppColors.textSecondary), const SizedBox(width: 8)],
          SizedBox(
            width: context.sp(icon == null ? 128 : 116),
            child: Text(label, style: TextStyle(fontSize: context.fs(13), color: AppColors.textSecondary, height: 1.4)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: context.fs(13.5), fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
