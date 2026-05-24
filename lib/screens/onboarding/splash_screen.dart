import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoSp.x6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [MoColors.caramel, MoColors.caramelDark],
                    ),
                    borderRadius: BorderRadius.circular(MoR.xl),
                  ),
                  alignment: Alignment.center,
                  child: const Text('m',
                      style: TextStyle(
                        fontSize: 48,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ),
              const SizedBox(height: MoSp.x6),
              Text('myoning',
                  textAlign: TextAlign.center,
                  style: MoType.display(34, weight: FontWeight.w700)),
              const SizedBox(height: MoSp.x2),
              Text('Tu tienda en un link',
                  textAlign: TextAlign.center,
                  style: MoType.ui(14)
                      .copyWith(color: MoColors.inkSoft)),
              const Spacer(),
              Text('¿Quieres pedir algo rico cerca tuyo, o vender lo que haces?',
                  textAlign: TextAlign.center,
                  style: MoType.ui(13).copyWith(color: MoColors.inkSoft)),
              const SizedBox(height: MoSp.x4),
              ElevatedButton(
                onPressed: () => context.go('/tiendas'),
                child: const Text('Vitrinear tiendas'),
              ),
              const SizedBox(height: MoSp.x3),
              OutlinedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Crear mi tienda'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
