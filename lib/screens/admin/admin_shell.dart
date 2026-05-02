import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/colors.dart';
import 'inbox_screen.dart';
import 'metrics_screen.dart';
import 'more_screen.dart';
import 'orders_home_screen.dart';
import 'products_screen.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int tab = 0;

  static final tabs = <Widget>[
    const OrdersHomeScreen(),
    const ProductsScreen(),
    const MetricsScreen(),
    const InboxScreen(),
    const MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MoColors.cream,
      body: IndexedStack(index: tab, children: tabs),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: MoColors.white,
          border: Border(top: BorderSide(color: MoColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: tab,
          onTap: (i) => setState(() => tab = i),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Pedidos'),
            BottomNavigationBarItem(
                icon: Icon(Icons.inventory_2_outlined), activeIcon: Icon(Icons.inventory_2), label: 'Productos'),
            BottomNavigationBarItem(
                icon: Icon(Icons.show_chart), activeIcon: Icon(Icons.show_chart), label: 'Métricas'),
            BottomNavigationBarItem(
                icon: Icon(Icons.mail_outline), activeIcon: Icon(Icons.mail), label: 'Inbox'),
            BottomNavigationBarItem(
                icon: Icon(Icons.menu), activeIcon: Icon(Icons.menu_open), label: 'Más'),
          ],
        ),
      ),
    );
  }
}
