// lib/screens/buyer/checkout_sheet.dart
//
// F2 — Checkout de comprador en una sola sheet.
// Sin cascada de permisos. Al confirmar abre WhatsApp con mensaje pre-armado.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/mo_theme.dart';

class CartItem {
  final String name;
  final String? variant;
  final int qty;
  final int unitPrice;
  CartItem({required this.name, this.variant, required this.qty, required this.unitPrice});
  int get total => qty * unitPrice;
  String get label => variant != null ? '$name ($variant)' : name;
}

class CheckoutSheet extends StatefulWidget {
  final List<CartItem> items;
  final String storeWhatsapp; // +56912345678
  final String storeOwnerName; // Vero
  final String storeSlug; // vero
  const CheckoutSheet({
    super.key,
    required this.items,
    required this.storeWhatsapp,
    required this.storeOwnerName,
    required this.storeSlug,
  });

  @override
  State<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<CheckoutSheet> {
  final _nameCtrl = TextEditingController();
  final _dptoCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _selectedSlot = 'Sáb 4 jun · 18:00 - 19:00';

  int get _total => widget.items.fold(0, (s, i) => s + i.total);

  String _buildMessage() {
    final lines = <String>[];
    lines.add('Hola ${widget.storeOwnerName}! 👋');
    lines.add('Quiero hacer un pedido:');
    lines.add('');
    for (final i in widget.items) {
      lines.add('• ${i.qty}× ${i.label} · ${clp(i.total)}');
    }
    lines.add('');
    lines.add('Total: ${clp(_total)}');
    if (_selectedSlot != null) lines.add('Para retirar: $_selectedSlot');
    if (_nameCtrl.text.isNotEmpty || _dptoCtrl.text.isNotEmpty) {
      lines.add('Soy ${_nameCtrl.text}, dpto ${_dptoCtrl.text}.');
    }
    if (_noteCtrl.text.isNotEmpty) {
      lines.add('');
      lines.add(_noteCtrl.text);
    }
    lines.add('');
    lines.add('(Mensaje pre-armado por myoning.com/${widget.storeSlug})');
    return lines.join('\n');
  }

  Future<void> _sendToWhatsapp() async {
    final msg = Uri.encodeComponent(_buildMessage());
    final wa = widget.storeWhatsapp.replaceAll(RegExp(r'[^\d]'), '');
    final url = Uri.parse('https://wa.me/$wa?text=$msg');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scroll) => Container(
        decoration: BoxDecoration(
          color: MoColors.cream,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(MoR.xl)),
        ),
        child: Column(
          children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              decoration: BoxDecoration(
                color: MoColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  Text('Confirmar pedido', style: MoType.display(19, weight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                    color: MoColors.inkMuted,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _SectionLabel('Items'),
                  ...widget.items.map((i) => _ItemRow(item: i)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('Total', style: MoType.ui(13, color: MoColors.inkSoft)),
                      const Spacer(),
                      Text(clp(_total), style: MoType.display(18, weight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _SectionLabel('Tu nombre y depto'),
                  Row(
                    children: [
                      Expanded(flex: 3, child: TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'Camila Rojas'))),
                      const SizedBox(width: 8),
                      Expanded(flex: 1, child: TextField(controller: _dptoCtrl, decoration: const InputDecoration(hintText: 'dpto 808'))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SectionLabel('Cuándo retirar'),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MoColors.white,
                      border: Border.all(color: MoColors.border),
                      borderRadius: BorderRadius.circular(MoR.sm),
                    ),
                    child: Row(
                      children: [
                        Text(_selectedSlot ?? 'Elegir slot', style: MoType.ui(13)),
                        const Spacer(),
                        const Icon(Icons.expand_more, size: 18, color: MoColors.inkMuted),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionLabel('Mensaje (opcional)'),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'Algo que quieras decirle a la pastelera…'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            // Sticky bottom CTA
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: MoColors.white,
                border: Border(top: BorderSide(color: MoColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _sendToWhatsapp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MoColors.wa,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.chat_bubble, size: 18),
                    label: Text(
                      'Pedir por WhatsApp · ${clp(_total)}',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label.toUpperCase(),
      style: MoType.ui(10, weight: FontWeight.w700, color: MoColors.inkMuted, letterSpacing: 1.2),
    ),
  );
}

class _ItemRow extends StatelessWidget {
  final CartItem item;
  const _ItemRow({required this.item});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.qty}× ${item.label}',
                style: MoType.ui(13, weight: FontWeight.w500)),
            ],
          ),
        ),
        Text(clp(item.total), style: MoType.display(13, weight: FontWeight.w700)),
      ],
    ),
  );
}

// NOTA: importar `package:google_fonts/google_fonts.dart` arriba.
import 'package:google_fonts/google_fonts.dart';
