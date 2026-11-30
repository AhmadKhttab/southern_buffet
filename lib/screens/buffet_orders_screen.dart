import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/services/auth_service.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../models.dart';
import '../services/alert_service.dart';
import '../services/orders_repository.dart';
import '../theme.dart';
import 'change_password_sheet.dart';
import 'login_screen.dart';
import 'orders_screen.dart'; // statusLabel و statusColor

String _ago(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'الآن';
  if (m == 1) return 'منذ دقيقة';
  if (m == 2) return 'منذ دقيقتين';
  if (m <= 10) return 'منذ $m دقائق';
  return 'منذ $m دقيقة';
}

class BuffetOrdersScreen extends StatefulWidget {
  const BuffetOrdersScreen({super.key});

  @override
  State<BuffetOrdersScreen> createState() => _BuffetOrdersScreenState();
}

class _BuffetOrdersScreenState extends State<BuffetOrdersScreen> {
  StreamSubscription<List<Order>>? _sub;
  Timer? _timer;

  List<Order>? _orders;
  Object? _error;
  Set<String>? _seen;

    String _day = dayKey();

  @override
  void initState() {
    super.initState();
    _subscribe();

    // كل نصف دقيقة: تحديث «منذ كذا دقيقة»، وبدء يوم جديد عند منتصف الليل
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      if (dayKey() != _day) {
        _day = dayKey();
        _sub?.cancel();
        setState(() {
          _orders = null;
          _seen = null;
        });
        _subscribe();
      } else {
        setState(() {});
      }
    });
  }

  void _subscribe() {
    _sub = OrdersRepository.watchToday().listen(
      (orders) {
        final seen = _seen;
        if (seen != null) {
          final myUid = AuthService.current?.uid;
          final fresh = orders
              .where((o) =>
                  !seen.contains(o.id) &&
                  o.status == OrderStatus.pending &&
                  o.officeId != myUid) // لا ننبّه IT على طلبه هو
              .toList();
          if (fresh.isNotEmpty) AlertService.newOrders(fresh);
        }
        _seen = {...?seen, ...orders.map((o) => o.id)};

        if (mounted) {
          setState(() {
            _orders = orders;
            _error = null;
          });
        }
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = e);
      },
    );
  }
  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _logout() => performLogout(context);

  Future<void> _setStatus(Order o, OrderStatus s, {String? reason}) async {
    try {
      await OrdersRepository.setStatus(o.id, s, reason: reason);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذّر تغيير الحالة: $e')));
    }
  }

  // قبول (بدء التجهيز) ثم تسليم
  void _advance(Order o) => _setStatus(
        o,
        o.status == OrderStatus.pending
            ? OrderStatus.preparing
            : OrderStatus.ready,
      );

  Future<void> _reject(Order o) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason == null) return; // تراجع
    _setStatus(o, OrderStatus.rejected, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final all = _orders ?? const <Order>[];

    // النشطة: الأقدم أولاً
    final active = all
        .where((o) => o.status == OrderStatus.pending || o.status == OrderStatus.preparing)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    // المنتهية (جاهز أو مرفوض): الأحدث أولاً
    final done = all
        .where((o) => o.status == OrderStatus.ready || o.status == OrderStatus.rejected)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلبات البوفيه'),
          actions: [
            IconButton(
              tooltip: 'تغيير كلمة المرور',
              icon: const Icon(Icons.lock_reset),
              onPressed: () => showChangePasswordSheet(context),
            ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
          ],
          bottom: TabBar(
            labelColor: AppColors.gold,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppColors.gold,
            tabs: [
              Tab(text: 'النشطة (${active.length})'),
              Tab(text: 'المنتهية (${done.length})'),
            ],
          ),
        ),
        body: _buildBody(active, done),
      ),
    );
  }

  Widget _buildBody(List<Order> active, List<Order> done) {
    if (_error != null) return ErrorView(error: _error!);
    if (_orders == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return TabBarView(
      children: [
        _buildList(active, emptyText: 'لا توجد طلبات نشطة'),
        _buildList(done, emptyText: 'لا توجد طلبات منتهية'),
      ],
    );
  }

  Widget _buildList(List<Order> orders, {required String emptyText}) {
    if (orders.isEmpty) return Center(child: Text(emptyText));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _OrderCard(
          order: orders[index],
          onAdvance: () => _advance(orders[index]),
          onReject: () => _reject(orders[index]),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onAdvance;
  final VoidCallback onReject;

  const _OrderCard({
    required this.order,
    required this.onAdvance,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final c = statusColor(order.status);
    final isPending = order.status == OrderStatus.pending;
    final isActive = isPending || order.status == OrderStatus.preparing;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.officeName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel(order.status),
                    style: TextStyle(color: c, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'طلب رقم ${order.number} • ${_ago(order.createdAt)}',
              style: const TextStyle(color: AppColors.inkSoft),
            ),
            const Divider(height: 24),
            for (final l in order.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${l.qty} × ${l.name}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (l.note.isNotEmpty)
                        TextSpan(
                          text: '   (${l.note})',
                          style: const TextStyle(
                            color: Color(0xFFB45F06),
                            fontSize: 15,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (order.generalNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('ملاحظة: ${order.generalNote}'),
              ),
            ],
            if (order.status == OrderStatus.rejected) ...[
              const SizedBox(height: 10),
              Text(
                order.rejectReason.isEmpty
                    ? 'رُفض الطلب'
                    : 'سبب الرفض: ${order.rejectReason}',
                style: const TextStyle(color: AppColors.rejected),
              ),
            ],
            if (isActive) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isPending ? AppColors.preparing : AppColors.ready,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(
                        isPending ? Icons.check : Icons.check_circle,
                      ),
                      label: Text(isPending ? 'قبول' : 'جاهز / تم التسليم'),
                      onPressed: onAdvance,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.rejected,
                        side: const BorderSide(color: AppColors.rejected),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.close),
                      label: Text(isPending ? 'رفض' : 'إلغاء'),
                      onPressed: onReject,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// نافذة اختيار سبب الرفض (اختياري)
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _ctrl = TextEditingController();

  static const _quick = ['الصنف غير متوفر', 'خارج أوقات الخدمة', 'طلب مكرر'];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('رفض الطلب'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final q in _quick)
                ActionChip(
                  label: Text(q),
                  onPressed: () => setState(() => _ctrl.text = q),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            decoration: const InputDecoration(labelText: 'سبب الرفض (اختياري)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('تراجع'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(120, 44),
            backgroundColor: AppColors.rejected,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: const Text('تأكيد الرفض'),
        ),
      ],
    );
  }
}