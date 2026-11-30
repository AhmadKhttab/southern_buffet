import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../models.dart';
import '../services/menu_repository.dart';
import '../theme.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';

import 'dart:async';
import 'change_password_sheet.dart';
import '../services/alert_service.dart';
import '../services/auth_service.dart';
import '../services/orders_repository.dart';



class OfficeMenuScreen extends StatefulWidget {
  const OfficeMenuScreen({super.key});

  @override
  State<OfficeMenuScreen> createState() => _OfficeMenuScreenState();
}

class _OfficeMenuScreenState extends State<OfficeMenuScreen> {
  final _stream = MenuRepository.watch();
  final Map<String, int> _cart = {}; // رقم الصنف -> الكمية
  String _category = 'الكل';
    StreamSubscription<List<Order>>? _ordersSub;
  final Map<String, OrderStatus> _knownStatus = {};
  bool _firstOrders = true;

  @override
  void initState() {
    super.initState();
    final uid = AuthService.current?.uid;
    if (uid != null) {
      _ordersSub = OrdersRepository.watchForOffice(uid).listen(_onOrders);
    }
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    super.dispose();
  }

  void _onOrders(List<Order> orders) {
    if (!_firstOrders) {
      for (final o in orders) {
        final prev = _knownStatus[o.id];
        if (prev != null && prev != o.status && o.status != OrderStatus.pending) {
          AlertService.statusChanged(o);
        }
      }
    }
    _firstOrders = false;
    for (final o in orders) {
      _knownStatus[o.id] = o.status;
    }
  }

  int get _totalCount => _cart.values.fold(0, (a, b) => a + b);

  void _add(MenuItem item) =>
      setState(() => _cart[item.id] = (_cart[item.id] ?? 0) + 1);

  void _remove(MenuItem item) {
    setState(() {
      final q = (_cart[item.id] ?? 0) - 1;
      if (q <= 0) {
        _cart.remove(item.id);
      } else {
        _cart[item.id] = q;
      }
    });
  }

   void _logout() => performLogout(context);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MenuItem>>(
      stream: _stream,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <MenuItem>[];
        final available = all.where((i) => i.available).toList();
        final categories = ['الكل', ...available.map((e) => e.category).toSet()];
        final category = categories.contains(_category) ? _category : 'الكل';
        final visible = available
            .where((i) => category == 'الكل' || i.category == category)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('قائمة البوفيه'),
            actions: [
                          IconButton(
              tooltip: 'تغيير كلمة المرور',
              icon: const Icon(Icons.lock_reset),
              onPressed: () => showChangePasswordSheet(context),
            ),
              IconButton(
                
                tooltip: 'طلباتي',
                icon: const Icon(Icons.receipt_long),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                ),
              ),
              IconButton(
                tooltip: 'تسجيل الخروج',
                icon: const Icon(Icons.logout),
                onPressed: _logout,
              ),
            ],
          ),
          body: _buildBody(snapshot, categories, category, visible),
          bottomNavigationBar: _totalCount == 0
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: AppColors.gold,
                      ),
                      icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
                      label: Text('عرض السلة ($_totalCount)', style: TextStyle(color: Colors.white)),
                      onPressed: () async {
                        final sent = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => CartScreen(cart: _cart, menu: all),
                          ),
                        );
                        if (!mounted) return;
                        setState(() {});
                        if (sent == true) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('تم إرسال طلبك إلى البوفيه'),
                              action: SnackBarAction(
                                label: 'متابعة',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const OrdersScreen(),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<List<MenuItem>> snapshot,
    List<String> categories,
    String category,
    List<MenuItem> visible,
  ) {
    if (snapshot.hasError) return ErrorView(error: snapshot.error!);
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (visible.isEmpty && categories.length == 1) {
      return const Center(child: Text('لا توجد أصناف متاحة حالياً'));
    }

    return Column(
      children: [
        SizedBox(
          height: 60,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = categories[index];
              return ChoiceChip(
                label: Text(cat),
                selected: category == cat,
                selectedColor: AppColors.gold,
                onSelected: (_) => setState(() => _category = cat),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: visible.length,
            itemBuilder: (context, index) {
              final item = visible[index];
              final qty = _cart[item.id] ?? 0;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.green,
                    child: Icon(item.icon, color: AppColors.gold),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(item.category),
                  trailing: qty == 0
                      ? FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(80, 40),
                          ),
                          onPressed: () => _add(item),
                          child:  Text('إضافة',style: TextStyle(color: Colors.white)),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              icon: const Icon(Icons.remove),
                              onPressed: () => _remove(item),
                            ),
                            SizedBox(
                              width: 36,
                              child: Text(
                                '$qty',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton.filled(
                              icon: const Icon(Icons.add ,color: Colors.white,),
                              onPressed: () => _add(item),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}