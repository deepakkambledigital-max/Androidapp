import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../state/firebase_providers.dart';

class AdminBroadcastScreen extends ConsumerStatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  ConsumerState<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends ConsumerState<AdminBroadcastScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Broadcast pathavaycha?',
      message: 'Hi notification "announcements" topic var subscribed sagle customers la jaiel. Pathavlyavar ti parat ghetli jaau shakat nahi.',
      confirmLabel: 'Send',
    );
    if (!ok || !mounted) return;
    setState(() => _sending = true);
    try {
      await ref.read(adminRepositoryProvider).sendBroadcast(title: _title.text.trim(), body: _body.text.trim());
      if (!mounted) return;
      _title.clear();
      _body.clear();
      setState(() => _sending = false);
      showAppSnack('Broadcast notification pathavla gela.', isSuccess: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack('Broadcast pathavla gela nahi: ${friendlyError(error)}', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Broadcast Notification')),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: AppButton(
              label: 'Send Broadcast',
              icon: Icons.campaign_rounded,
              isLoading: _sending,
              height: 52,
              onPressed: _sending ? null : _send,
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(11)),
                          child: const Icon(Icons.notifications_active_rounded, color: AppColors.navy, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Notification Preview', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white)),
                              Text('Rohit Properties · now', style: TextStyle(fontSize: 10.5, color: Color(0xFFB9C6DA))),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _title.text.trim().isEmpty ? 'Announcement title' : _title.text.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 14.5, color: _title.text.trim().isEmpty ? Colors.white54 : Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _body.text.trim().isEmpty ? 'Announcement message ithe disel…' : _body.text.trim(),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, height: 1.5, color: _body.text.trim().isEmpty ? Colors.white38 : Colors.white.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormSection(
                title: 'Announcement',
                icon: Icons.campaign_outlined,
                children: [
                  TextFormField(
                    controller: _title,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final required = Validators.required(v, field: 'Title');
                      if (required != null) return required;
                      if (v!.trim().length < 3) return 'Title kamit kami 3 akshare cha pahije.';
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Title *', hintText: 'e.g. Nave 3 BHK flats aata Wakad madhe'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _body,
                    maxLength: 240,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) {
                      final required = Validators.required(v, field: 'Message');
                      if (required != null) return required;
                      if (v!.trim().length < 5) return 'Message kamit kami 5 akshare cha pahije.';
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Message *', hintText: 'Short aani clear message lihaa. Contact number kiva customer-specific mahiti taku naka.', alignLabelWithHint: true),
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 15, color: AppColors.textSecondary),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Hi notification subscribed customers chya device var jaiel. Customer-specific mahiti (naav, mobile, listing details) message madhe taku naka — tyasathi user_<uid> topic vaparto.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
