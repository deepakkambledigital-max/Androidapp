import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';
import 'common_widgets.dart';

/// Card section used by customer forms (List Property, Redevelopment, JV).
class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: context.sp(32),
                height: context.sp(32),
                decoration: BoxDecoration(color: const Color(0xFFFFF6DD), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 17, color: AppColors.goldDeep),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: context.fs(15), color: AppColors.navy))),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.navy)),
    );
  }
}

class ChoiceBox extends StatelessWidget {
  const ChoiceBox({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: context.sp(46),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : AppColors.inputFill,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: selected ? AppColors.navy : AppColors.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600,             fontSize: context.fs(12.5), color: selected ? Colors.white : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Read-only verified mobile display. The number is the signed-in user's own
/// verified number; it cannot be edited inside forms.
class VerifiedMobileBox extends StatelessWidget {
  const VerifiedMobileBox({super.key, required this.phoneE164, this.label = 'Verified Mobile Number'});
  final String? phoneE164;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: const Color(0xFFF1F5FB), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          const Icon(Icons.verified_user_rounded, size: 19, color: AppColors.success),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                const SizedBox(height: 1),
                Text(formatPhoneDisplay(phoneE164), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
              ],
            ),
          ),
          const StatusPill(label: 'Verified', color: AppColors.success, icon: Icons.check_rounded),
        ],
      ),
    );
  }
}
