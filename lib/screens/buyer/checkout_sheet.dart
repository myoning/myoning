import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/cart.dart';
import '../../data/models/store.dart';
import '../../data/providers.dart';
import '../../services/cart_controller.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../util/clp.dart';
import '../../util/whatsapp.dart';
import '../../widgets/mo_button.dart';

/// F2 — Checkout en una sola sheet, sin cascada de permisos.
class CheckoutSheet extends ConsumerStatefulWidget {
  final String slug;
  const CheckoutSheet({super.key, required this.slug});

  static Future<void> open(BuildContext context, {required String slug}) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: MoColors.cream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(MoR.xl)),
      ),
      builder: (_) => CheckoutSheet(slug: slug),
    );
  }

  @override
  ConsumerState<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<CheckoutSheet> {
  final nameCtl = TextEditingController();
  final aptCtl = TextEditingController();
  final noteCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final saved = ref.read(buyerProfileProvider);
    if (saved != null) {
      nameCtl.text = saved.name;
      aptCtl.text = saved.apt;
    }
  }

  @override
  void dispose() {
    nameCtl.dispose();
    aptCtl.dispose();
    noteCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final storeSnap = ref.watch(storeProvider(widget.slug));
    final store = storeSnap.valueOrNull?.data;
    final phoneOk =
        store != null &&
        store.whatsappPhone.replaceAll(RegExp(r'\D'), '').isNotEmpty;
    final canSend = store != null && !store.leadsExhausted && phoneOk;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.6,
      builder: (ctx, scrollCtl) {
        return Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: MoSp.x2),
              decoration: BoxDecoration(
                color: MoColors.border,
                borderRadius: BorderRadius.circular(MoR.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MoSp.x4,
                MoSp.x2,
                MoSp.x4,
                MoSp.x3,
              ),
              child: Row(
                children: [
                  Text(
                    'Confirmar pedido',
                    style: MoType.display(19, weight: FontWeight.w600),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                controller: scrollCtl,
                padding: const EdgeInsets.all(MoSp.x4),
                children: [
                  _label('Tu nombre'),
                  TextField(
                    controller: nameCtl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(hintText: 'Camila Rojas'),
                  ),
                  const SizedBox(height: MoSp.x4),
                  _label('Departamento'),
                  TextField(
                    controller: aptCtl,
                    decoration: const InputDecoration(hintText: 'Dpto 808'),
                  ),
                  const SizedBox(height: MoSp.x4),
                  _label('Mensaje (opcional)'),
                  TextField(
                    controller: noteCtl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Algo que quieras decirle a la dueña',
                    ),
                  ),
                  const SizedBox(height: MoSp.x5),
                  Container(
                    padding: const EdgeInsets.all(MoSp.x3),
                    decoration: BoxDecoration(
                      color: MoColors.creamSoft,
                      borderRadius: BorderRadius.circular(MoR.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resumen',
                          style: MoType.ui(11, weight: FontWeight.w700)
                              .copyWith(
                                color: MoColors.inkMuted,
                                letterSpacing: 1.2,
                              ),
                        ),
                        const SizedBox(height: MoSp.x2),
                        for (final item in cart.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.qty}× ${item.displayName}',
                                    style: MoType.ui(
                                      12,
                                    ).copyWith(color: MoColors.ink),
                                  ),
                                ),
                                Text(
                                  clp(item.lineTotal),
                                  style: MoType.ui(12, weight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: MoSp.x4),
                        Row(
                          children: [
                            Text(
                              'Total',
                              style: MoType.ui(13, weight: FontWeight.w700),
                            ),
                            const Spacer(),
                            Text(
                              clp(cart.subtotal),
                              style: MoType.display(
                                15,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(MoSp.x4),
                decoration: const BoxDecoration(
                  color: MoColors.cream,
                  border: Border(top: BorderSide(color: MoColors.border)),
                ),
                child: MoButtonWA(
                  label: store != null && store.leadsExhausted
                      ? 'Completa este mes'
                      : 'Pedir por WhatsApp',
                  onPressed: canSend ? () => _send(store, cart) : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _label(String l) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        l,
        style: MoType.ui(
          11,
          weight: FontWeight.w600,
        ).copyWith(color: MoColors.inkSoft),
      ),
    );
  }

  Future<void> _send(Store store, Cart cart) async {
    // Backstops for the button guard: a store at its monthly lead cap is
    // "completa", and a store with no WhatsApp number can't receive a pedido.
    if (store.leadsExhausted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta tienda está completa este mes. Vuelve el primero del próximo.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (store.whatsappPhone.replaceAll(RegExp(r'\D'), '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta tienda aún no configuró su WhatsApp.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final name = nameCtl.text.trim();
    final apt = aptCtl.text.trim();
    if (name.isEmpty || apt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cuéntale a la dueña tu nombre y departamento.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    ref
        .read(buyerProfileProvider.notifier)
        .save(BuyerProfile(name: name, apt: apt));

    final lines = StringBuffer()
      ..writeln('Hola ${store.name.split(' ').last}! 👋');
    lines.writeln('Quiero hacer un pedido:');
    lines.writeln();
    for (final item in cart.items) {
      lines.writeln(
        '• ${item.qty}× ${item.displayName} · ${clp(item.lineTotal)}',
      );
    }
    lines.writeln();
    lines.writeln('Total: ${clp(cart.subtotal)}');
    lines.writeln();
    final firstSlot = cart.items
        .firstWhere((i) => i.slot != null, orElse: () => cart.items.first)
        .slot;
    if (firstSlot != null) {
      lines.writeln('Para retirar: ${firstSlot.dayLabel} · ${firstSlot.hours}');
    }
    lines.writeln('Soy $name, $apt.');
    if (noteCtl.text.trim().isNotEmpty) {
      lines.writeln();
      lines.writeln(noteCtl.text.trim());
    }
    lines.writeln();
    lines.write('(Mensaje pre-armado por myoning.com/${store.slug})');

    var msg = lines.toString();
    if (msg.length > 1900) {
      msg = '${msg.substring(0, 1850)}\n…y más en mi pedido';
    }

    final ok = await openWhatsApp(phone: store.whatsappPhone, message: msg);
    if (!mounted) return;
    if (ok) {
      ref.read(cartProvider.notifier).clear();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Te abrimos WhatsApp con el mensaje listo.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos abrir WhatsApp en tu dispositivo.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
