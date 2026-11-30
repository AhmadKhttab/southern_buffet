import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';
import 'buffet_accounts_screen.dart';
import 'buffet_menu_screen.dart';
import 'buffet_orders_screen.dart';
import 'office_menu_screen.dart';
import 'reports_screen.dart';

class BuffetHomeScreen extends StatefulWidget {
  const BuffetHomeScreen({super.key});

  @override
  State<BuffetHomeScreen> createState() => _BuffetHomeScreenState();
}

class _BuffetHomeScreenState extends State<BuffetHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isIT = AuthService.current?.isIT ?? false;

    final pages = <Widget>[
      const BuffetOrdersScreen(),
      if (isIT) const OfficeMenuScreen(), // IT أيضاً يطلب من البوفيه
      const BuffetMenuScreen(),
      if (isIT) const BuffetAccountsScreen(),
      if (isIT) const ReportsScreen(),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long),
        label: 'الطلبات',
      ),
      if (isIT)
        const NavigationDestination(
          icon: Icon(Icons.add_shopping_cart_outlined),
          selectedIcon: Icon(Icons.add_shopping_cart),
          label: 'اطلب',
        ),
      const NavigationDestination(
        icon: Icon(Icons.restaurant_menu_outlined),
        selectedIcon: Icon(Icons.restaurant_menu),
        label: 'القائمة',
      ),
      if (isIT)
        const NavigationDestination(
          icon: Icon(Icons.manage_accounts_outlined),
          selectedIcon: Icon(Icons.manage_accounts),
          label: 'الحسابات',
        ),
      if (isIT)
        const NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'التقارير',
        ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}