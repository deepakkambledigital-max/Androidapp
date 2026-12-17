import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/whatsapp_messages.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/lead.dart';
import '../../../data/models/property.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../auth/application/auth_actions.dart';

/// Opens WhatsApp with a prefilled message. Tries the WhatsApp app first, then
/// the official https://wa.me Click-to-Chat URL. Returns false when neither opens.
Future<bool> openWhatsAppMessage(String message) async {
  final appUri = WhatsAppMessages.appLink(AppConstants.ownerWhatsAppNumber, message);
  final webUri = WhatsAppMessages.clickToChat(AppConstants.ownerWhatsAppNumber, message);
  try {
    if (await canLaunchUrl(appUri)) {
      final opened = await launchUrl(appUri, mode: LaunchMode.externalApplication);
      if (opened) return true;
    }
  } catch (_) {}
  try {
    if (await canLaunchUrl(webUri)) {
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
    return await launchUrl(webUri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Opens the Android dialer with Rohit's number. The number is never shown in UI.
Future<bool> openCallRohit() async {
  try {
    return await launchUrl(
      WhatsAppMessages.callLink(AppConstants.ownerPhoneE164),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// Property Call / WhatsApp enquiry: OTP verification -> lead saved -> app opened.
/// The lead is always saved before WhatsApp or the dialer is launched.
Future<void> propertyEnquiryAction(
  BuildContext context,
  WidgetRef ref,
  Property property, {
  required bool whatsapp,
}) async {
  final profile = await requireVerifiedUser(
    context,
    ref,
    reason: whatsapp
        ? 'WhatsApp enquiry pathavne sathi mobile verify kara. Tumchi enquiry Rohit tak seedha pahunchegi.'
        : 'Rohit la call karne sathi mobile verify kara.',
  );
  if (profile == null) return;

  final leadRepo = ref.read(leadRepositoryProvider);
  final analytics = ref.read(analyticsServiceProvider);
  final message = WhatsAppMessages.propertyEnquiry(property, profile);
  analytics.logLeadStarted(property.isRent ? LeadType.rentProperty : LeadType.buyProperty);

  late final String leadId;
  try {
    leadId = await leadRepo.createPropertyEnquiry(
      user: profile,
      property: property,
      message: message,
      whatsappHandoffInitiated: false,
    );
  } catch (error) {
    if (context.mounted) showAppSnack('Enquiry save nahi zali: ${friendlyError(error)}', isError: true);
    return;
  }

  if (whatsapp) {
    final opened = await openWhatsAppMessage(message);
    if (opened) {
      try {
        await leadRepo.markWhatsappHandoff(leadId);
      } catch (_) {}
    } else if (context.mounted) {
      await showEnquiryResultSheet(
        context,
        title: 'WhatsApp khul gela nahi',
        message: message,
        leadId: leadId,
        launched: false,
        note: 'Tumchi enquiry save zali aahe. Message copy karun WhatsApp var pathva, kiva Rohit la call kara.',
      );
    }
  } else {
    final opened = await openCallRohit();
    if (!opened && context.mounted) {
      await showEnquiryResultSheet(
        context,
        title: 'Dialer khul gela nahi',
        message: message,
        leadId: leadId,
        launched: false,
        note: 'Tumchi enquiry save zali aahe. Neeche diye button madun Rohit la call kara kiva message copy kara.',
      );
    }
  }
}

/// Confirmation / fallback sheet for form enquiries and failed WhatsApp launches.
/// Always offers Copy Message and Call Rohit as reliable alternatives.
Future<void> showEnquiryResultSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String leadId,
  required bool launched,
  String? note,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: (launched ? AppColors.whatsapp : AppColors.gold).withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: Icon(launched ? Icons.chat_rounded : Icons.info_outline_rounded, color: launched ? AppColors.whatsappDark : AppColors.goldDeep),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.navy))),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              note ??
                  (launched
                      ? 'Enquiry save zali aahe aani WhatsApp khol diya gela aahe. Tithe prefilled message check karun Send daba.'
                      : 'Enquiry save zali aahe, pan WhatsApp khul gela nahi. Message copy karun pathva kiva Rohit la call kara.'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary, height: 1.55),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: const Color(0xFFF4F6FA), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_outlined, size: 17, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Enquiry ID: ${_shortId(leadId)}',
                      style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.navy),
                    ),
                  ),
                  const StatusPill(label: 'Saved', color: AppColors.success, icon: Icons.check_rounded),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 150),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
              child: SingleChildScrollView(
                child: SelectableText(message, style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Copy Message',
                    icon: Icons.copy_rounded,
                    variant: AppButtonVariant.outline,
                    height: 48,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: message));
                      showAppSnack('Message copy zala. WhatsApp var paste karun pathva.', isSuccess: true);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Call Rohit',
                    icon: Icons.call_rounded,
                    variant: AppButtonVariant.gold,
                    height: 48,
                    onPressed: () async {
                      final opened = await openCallRohit();
                      if (!opened) showAppSnack('Dialer khul gela nahi. Phone app madun Rohit la call kara.', isError: true);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _shortId(String id) {
  final raw = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  return raw.length > 8 ? raw.substring(raw.length - 8) : raw;
}

/// Native share sheet for a property. No contact number is shown in the text.
Future<void> sharePropertyAction(BuildContext context, WidgetRef ref, Property property) async {
  final config = ref.read(effectiveConfigProvider);
  final text = WhatsAppMessages.shareProperty(property, config);
  try {
    await SharePlus.instance.share(ShareParams(text: text, subject: property.title));
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showAppSnack('Property details copy zali aahet.', isSuccess: true);
  }
}

/// Opens Google Maps search or directions. Uses verified coordinates when present;
/// otherwise searches the full address. Coordinates are never invented.
Future<void> openMapAction(BuildContext context, Property property, {required bool directions}) async {
  final query = property.hasCoordinates
      ? '${property.latitude},${property.longitude}'
      : [property.address, property.location, property.region, 'Pune', 'Maharashtra'].where((e) => e.trim().isNotEmpty).join(', ');
  final encoded = Uri.encodeComponent(query);
  final uri = Uri.parse(
    directions
        ? 'https://www.google.com/maps/dir/?api=1&destination=$encoded'
        : 'https://www.google.com/maps/search/?api=1&query=$encoded',
  );
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) showAppSnack('Google Maps khul gela nahi.', isError: true);
  } catch (_) {
    if (context.mounted) showAppSnack('Google Maps khul gela nahi.', isError: true);
  }
}
