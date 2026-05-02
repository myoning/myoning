import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_button.dart';

class OtpVerifyScreen extends ConsumerStatefulWidget {
  final String phone;
  const OtpVerifyScreen({super.key, required this.phone});

  @override
  ConsumerState<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends ConsumerState<OtpVerifyScreen> {
  final _codeCtl = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  @override
  void dispose() {
    _codeCtl.dispose();
    super.dispose();
  }

  String _humanError(Object? e) {
    switch (e) {
      case 'invalid_code':
        return 'Código incorrecto. Revisa el WhatsApp y vuelve a intentar.';
      case 'no_active_code':
        return 'El código venció. Pide uno nuevo.';
      case 'too_many_attempts':
        return 'Demasiados intentos. Pide un código nuevo.';
      default:
        return 'Algo no salió bien. Inténtalo de nuevo.';
    }
  }

  Future<void> _verify() async {
    final code = _codeCtl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'El código tiene 6 dígitos.');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    final result =
        await ref.read(authServiceProvider.notifier).verifyOtp(widget.phone, code);
    if (!mounted) return;
    setState(() => _verifying = false);
    if (result == null) {
      // Auth state updated by AuthService. Send to onboarding so the
      // first action after login is creating the store.
      context.go('/onboarding/1');
    } else {
      setState(() => _error = _humanError(result));
    }
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _error = null;
    });
    final result = await ref.read(authServiceProvider.notifier).requestOtp(widget.phone);
    if (!mounted) return;
    setState(() => _resending = false);
    if (result != null) {
      setState(() => _error = _humanError(result));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Código nuevo enviado por WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: MoSp.x4),
              Text('Mete el código',
                  style: MoType.display(22, weight: FontWeight.w600)),
              const SizedBox(height: MoSp.x2),
              Text(
                'Te mandamos un mensaje a ${widget.phone} con un código de 6 dígitos.',
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
              ),
              const SizedBox(height: MoSp.x5),
              TextField(
                controller: _codeCtl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                textAlign: TextAlign.center,
                style: MoType.mono(28, weight: FontWeight.w700)
                    .copyWith(letterSpacing: 8),
                decoration: const InputDecoration(
                  hintText: '------',
                  counterText: '',
                ),
                autofocus: true,
              ),
              if (_error != null) ...[
                const SizedBox(height: MoSp.x3),
                Container(
                  padding: const EdgeInsets.all(MoSp.x3),
                  decoration: BoxDecoration(
                    color: MoColors.dangerBg,
                    borderRadius: BorderRadius.circular(MoR.md),
                  ),
                  child: Text(_error!,
                      style: MoType.ui(12)
                          .copyWith(color: MoColors.dangerInk)),
                ),
              ],
              const Spacer(),
              MoButton(
                label: _verifying ? 'Verificando…' : 'Entrar',
                expand: true,
                onPressed: _verifying ? null : _verify,
              ),
              const SizedBox(height: MoSp.x2),
              TextButton(
                onPressed: _resending ? null : _resend,
                child: Text(_resending ? 'Reenviando…' : 'Reenviar código'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
