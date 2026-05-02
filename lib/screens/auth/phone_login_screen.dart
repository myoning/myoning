import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_button.dart';

class PhoneLoginScreen extends ConsumerStatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  ConsumerState<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends ConsumerState<PhoneLoginScreen> {
  final _phoneCtl = TextEditingController(text: '+56');
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtl.dispose();
    super.dispose();
  }

  String _humanError(Object? e) {
    switch (e) {
      case 'invalid_phone':
        return 'El número no parece válido. Asegúrate de incluir el código de país (ej. +56...).';
      case 'rate_limited':
        return 'Mandamos un código hace muy poco. Espera 30 segundos y vuelve a intentar.';
      case 'whatsapp_failed':
        return 'WhatsApp no pudo entregar el código. Confirma que tu número tiene WhatsApp activo.';
      default:
        return 'Algo no salió bien. Inténtalo de nuevo.';
    }
  }

  Future<void> _send() async {
    final phone = _phoneCtl.text.trim();
    setState(() {
      _sending = true;
      _error = null;
    });
    final auth = ref.read(authServiceProvider.notifier);
    final result = await auth.requestOtp(phone);
    if (!mounted) return;
    setState(() => _sending = false);
    if (result == null) {
      context.go('/login/verify?phone=${Uri.encodeComponent(phone)}');
    } else {
      setState(() => _error = _humanError(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: MoSp.x4),
              Text('Tu número de WhatsApp',
                  style: MoType.display(22, weight: FontWeight.w600)),
              const SizedBox(height: MoSp.x2),
              Text(
                'Te llega un código por WhatsApp para confirmar que el número es tuyo. Tus pedidos van a ese mismo número.',
                style: MoType.ui(13).copyWith(color: MoColors.inkSoft),
              ),
              const SizedBox(height: MoSp.x5),
              TextField(
                controller: _phoneCtl,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                ],
                style: MoType.mono(16, weight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: '+56912345678',
                  prefixIcon: Icon(Icons.phone),
                ),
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
                label: _sending ? 'Enviando…' : 'Enviar código',
                expand: true,
                onPressed: _sending ? null : _send,
              ),
              const SizedBox(height: MoSp.x2),
              Text(
                'Al continuar aceptas que recibas un mensaje de WhatsApp con tu código.',
                textAlign: TextAlign.center,
                style: MoType.ui(11).copyWith(color: MoColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
