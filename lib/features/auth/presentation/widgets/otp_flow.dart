import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../state/auth_providers.dart';
import '../../../../state/firebase_providers.dart';
import '../../../../state/prefs_providers.dart';

enum OtpMode { signIn, changeNumber }

/// Opens the OTP verification sheet. Returns true when verification succeeds.
Future<bool> showOtpSheet(
  BuildContext context, {
  OtpMode mode = OtpMode.signIn,
  String? reason,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => OtpFlow(
      mode: mode,
      reason: reason,
      onSuccess: () => Navigator.of(sheetContext).pop(true),
    ),
  );
  return result ?? false;
}

/// Mobile-number + SMS OTP flow. Used for login, protected actions and for
/// changing the verified mobile number (fresh OTP is always required).
class OtpFlow extends ConsumerStatefulWidget {
  const OtpFlow({super.key, this.mode = OtpMode.signIn, this.reason, this.onSuccess, this.embedded = false});
  final OtpMode mode;
  final String? reason;
  final VoidCallback? onSuccess;
  final bool embedded;

  @override
  ConsumerState<OtpFlow> createState() => _OtpFlowState();
}

class _OtpFlowState extends ConsumerState<OtpFlow> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  String _dialCode = '+91';
  bool _otpStage = false;
  bool _sending = false;
  bool _verifying = false;
  String? _error;
  String? _verificationId;
  int? _resendToken;
  String _sentTo = '';
  int _cooldown = 0;
  int _failedAttempts = 0;
  Timer? _timer;

  static const _maxSendsPerWindow = 4;
  static const _windowMs = 30 * 60 * 1000;
  static const _lockMs = 15 * 60 * 1000;
  static const _cooldownSeconds = 30;

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _setError(String? message) {
    if (mounted) setState(() => _error = message);
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  bool _checkSendAllowed(String phone) {
    final prefs = ref.read(sharedPreferencesProvider);
    final now = DateTime.now().millisecondsSinceEpoch;
    final lock = prefs.getInt('otp_lock_$phone') ?? 0;
    if (now < lock) {
      final mins = ((lock - now) / 60000).ceil();
      _setError('Is number var OTP limit purni zali. $mins minute nantar try kara.');
      return false;
    }
    final last = prefs.getInt('otp_last_$phone') ?? 0;
    if (now - last < _cooldownSeconds * 1000) {
      final secs = ((_cooldownSeconds * 1000 - (now - last)) / 1000).ceil();
      _setError('Nava OTP $secs second nantar pathavu shakta.');
      return false;
    }
    final windowStart = prefs.getInt('otp_window_$phone') ?? 0;
    final count = (now - windowStart > _windowMs) ? 0 : (prefs.getInt('otp_count_$phone') ?? 0);
    if (count >= _maxSendsPerWindow) {
      prefs.setInt('otp_lock_$phone', now + _lockMs);
      _setError('Khup jasta OTP requests. 15 minute nantar dobara try kara.');
      return false;
    }
    return true;
  }

  Future<void> _recordSend(String phone) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final now = DateTime.now().millisecondsSinceEpoch;
    final windowStart = prefs.getInt('otp_window_$phone') ?? 0;
    final freshWindow = now - windowStart > _windowMs;
    final count = freshWindow ? 0 : (prefs.getInt('otp_count_$phone') ?? 0);
    await prefs.setInt('otp_last_$phone', now);
    await prefs.setInt('otp_window_$phone', freshWindow ? now : windowStart);
    await prefs.setInt('otp_count_$phone', count + 1);
  }

  Future<void> _sendOtp({bool resend = false}) async {
    if (_sending || _verifying) return;
    final validation = validationErrorForPhone(_dialCode, _phoneController.text);
    if (validation != null) {
      _setError(validation);
      return;
    }
    final phone = toE164(_dialCode, _phoneController.text);
    if (widget.mode == OtpMode.changeNumber) {
      final current = ref.read(authServiceProvider).currentUser;
      if (current == null) {
        _setError('Number change karne sathi pehle login kara.');
        return;
      }
      if (current.phoneNumber == phone) {
        _setError('He tumcha current verified number aahe. Nava number takva.');
        return;
      }
    }
    if (resend && _cooldown > 0) return;
    if (!_checkSendAllowed(phone)) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    await _recordSend(phone);
    _startCooldown();
    _sentTo = phone;

    try {
      await ref.read(authServiceProvider).verifyPhone(
            phoneE164: phone,
            forceResendingToken: resend ? _resendToken : null,
            onCodeSent: (verificationId, token) {
              if (!mounted) return;
              setState(() {
                _verificationId = verificationId;
                _resendToken = token;
                _otpStage = true;
                _sending = false;
                _failedAttempts = 0;
                _error = null;
                _otpController.clear();
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _otpFocus.requestFocus();
              });
            },
            onAutoVerified: (credential) {
              _completeWithCredential(credential);
            },
            onFailed: (FirebaseAuthException error) {
              if (!mounted) return;
              setState(() {
                _sending = false;
                _error = friendlyError(error);
              });
            },
            onTimeout: (verificationId) {
              if (mounted && verificationId.isNotEmpty) {
                _verificationId = verificationId;
              }
            },
          );
    } catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = friendlyError(error);
        });
      }
    }
  }

  Future<void> _completeWithCredential(PhoneAuthCredential credential) async {
    if (_verifying) return;
    if (mounted) {
      setState(() {
        _verifying = true;
        _sending = false;
        _error = null;
      });
    }
    try {
      final repo = ref.read(authRepositoryProvider);
      if (widget.mode == OtpMode.signIn) {
        await repo.signInWithCredential(credential);
      } else {
        await repo.changePhoneNumber(credential);
      }
      if (!mounted) return;
      ref.invalidate(adminStatusProvider);
      widget.onSuccess?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = friendlyError(error);
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_verifying) return;
    final code = _otpController.text.trim();
    if (code.length != 6) {
      _setError('6-digit OTP takva.');
      return;
    }
    final verificationId = _verificationId;
    if (verificationId == null) {
      _setError('OTP session expire zala. Nava OTP pathva.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      if (widget.mode == OtpMode.signIn) {
        await repo.signInWithOtp(verificationId: verificationId, smsCode: code);
      } else {
        final credential = ref.read(authServiceProvider).credential(verificationId, code);
        await repo.changePhoneNumber(credential);
      }
      if (!mounted) return;
      ref.invalidate(adminStatusProvider);
      widget.onSuccess?.call();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      _failedAttempts++;
      if (_failedAttempts >= 5) {
        setState(() {
          _verifying = false;
          _verificationId = null;
          _failedAttempts = 0;
          _error = 'Khup jasta chook OTP attempts. Suraksha sathi nava OTP pathva.';
        });
      } else {
        setState(() {
          _verifying = false;
          _error = friendlyError(error);
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = friendlyError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final content = Material(
      color: AppColors.card,
      borderRadius: widget.embedded ? BorderRadius.circular(24) : const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.embedded ? double.infinity : maxHeight),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(context.horizontalPadding, widget.embedded ? 22 : 14, context.horizontalPadding, 22 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.embedded) ...[
                Center(
                  child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4))),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  const BrandMark(width: 46),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.mode == OtpMode.signIn ? 'Mobile OTP Verification' : 'Mobile Number Change',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.navy),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.mode == OtpMode.signIn
                              ? 'Fakt mobile number madun secure login. Kuthlihi email kiva password nahi.'
                              : 'Nava number pehle OTP madun verify hoil, tabhi profile update hoil.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (!widget.embedded)
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _verifying ? null : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              if (widget.reason != null && widget.reason!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0xFFFFF7DF), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF4E2A8))),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 17, color: AppColors.goldDeep),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.reason!, style: const TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF6B5200), fontWeight: FontWeight.w500))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF6C9C9))),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF991B1B), fontWeight: FontWeight.w500))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (!_otpStage) _buildPhoneStep(context) else _buildOtpStep(context),
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return content;
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: bottomInset),
      duration: const Duration(milliseconds: 120),
      child: content,
    );
  }

  Widget _buildPhoneStep(BuildContext context) {
    final maxLen = _dialCode == '+91' ? 10 : 12;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mobile Number', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: context.sp(108),
              child: DropdownButtonFormField<String>(
                key: ValueKey('dial_$_dialCode'),
                initialValue: _dialCode,
                isExpanded: true,
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 16)),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                items: kCountryCodes
                    .map((c) => DropdownMenuItem(value: c.dialCode, child: Text(c.dialCode)))
                    .toList(),
                onChanged: _sending ? null : (value) {
                  if (value != null) setState(() { _dialCode = value; _error = null; });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _phoneController,
                enabled: !_sending,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(maxLen)],
                maxLength: maxLen,
                onSubmitted: (_) => _sendOtp(),
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: '98765 43210',
                  prefixIcon: Icon(Icons.phone_android_rounded, size: 20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.sms_outlined, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Amhi is number var 6-digit OTP SMS pathavu. Tumcha number fakt enquiry aani account sathi use hoil.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        AppButton(
          label: 'OTP Pathva',
          icon: Icons.lock_open_rounded,
          isLoading: _sending,
          onPressed: _sending ? null : () => _sendOtp(),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Pudhe janyasathi tumhi Terms & Privacy Policy shi sehmat aahet.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep(BuildContext context) {
    final canResend = _cooldown == 0 && !_sending && !_verifying;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('OTP pathavla gela aahe', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.navy)),
        const SizedBox(height: 3),
        Text('${formatPhoneDisplay(_sentTo)} var 6-digit code check kara.', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 14),
        TextField(
          controller: _otpController,
          focusNode: _otpFocus,
          enabled: !_verifying,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          maxLength: 6,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _verifyOtp(),
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: context.fs(24), letterSpacing: 10, color: AppColors.navy),
          decoration: const InputDecoration(
            counterText: '',
            hintText: '••••••',
            hintStyle: TextStyle(letterSpacing: 10, fontSize: 22, color: Color(0xFFB5BDCB)),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                _cooldown > 0 ? 'Resend OTP ${_cooldown}s madhe' : 'OTP nahi mila?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: canResend ? () => _sendOtp(resend: true) : null,
              style: TextButton.styleFrom(minimumSize: const Size(40, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(_sending ? 'Pathavat aahet...' : 'Resend OTP'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Verify & Continue',
          icon: Icons.verified_user_outlined,
          isLoading: _verifying,
          onPressed: _verifying ? null : _verifyOtp,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _verifying ? null : () {
              _timer?.cancel();
              setState(() {
                _otpStage = false;
                _cooldown = 0;
                _error = null;
                _verificationId = null;
                _otpController.clear();
              });
            },
            child: const Text('Mobile number badla'),
          ),
        ),
      ],
    );
  }
}
