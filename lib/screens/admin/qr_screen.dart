import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/models/owned_store.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/mo_button.dart';

class QrScreen extends StatelessWidget {
  final OwnedStore store;
  const QrScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final url = 'myoning.com/${store.slug}';
    return Scaffold(
      appBar: AppBar(title: const Text('QR de tu tienda')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x4),
          child: Column(
            children: [
              const SizedBox(height: MoSp.x4),
              Container(
                padding: const EdgeInsets.all(MoSp.x4),
                decoration: BoxDecoration(
                  color: MoColors.white,
                  border: Border.all(color: MoColors.ink, width: 2),
                  borderRadius: BorderRadius.circular(MoR.md),
                ),
                child: QrImageView(
                  data: 'https://$url',
                  size: 220,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: MoColors.ink,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: MoColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: MoSp.x4),
              Text(url,
                  style: MoType.mono(14, weight: FontWeight.w700)),
              const SizedBox(height: MoSp.x6),
              MoButton(
                label: 'Descargar PNG',
                expand: true,
                icon: Icons.download,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Descarga llega en la próxima entrega.')),
                ),
              ),
              const SizedBox(height: MoSp.x2),
              MoButtonSecondary(
                label: 'Imprimir cartel A4',
                expand: true,
                icon: Icons.print,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cartel imprimible llega en la próxima entrega.')),
                ),
              ),
              const SizedBox(height: MoSp.x2),
              MoButtonWA(
                label: 'Compartir por WhatsApp',
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Compartir llega en la próxima entrega.')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
