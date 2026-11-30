import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../services/orders_repository.dart';
import '../theme.dart';

String statusLabel(OrderStatus s) => switch (s) {
      OrderStatus.pending => 'قيد الانتظار',
      OrderStatus.preparing => 'جاري التجهيز',
      OrderStatus.ready => 'جاهز',
      OrderStatus.rejected => 'مرفوض',
    };

Color statusColor(OrderStatus s) => switch (s) {
      OrderStatus.pending => AppColors.pending,
      OrderStatus.preparing => AppColors.preparing,
      OrderStatus.ready => AppColors.ready,
      OrderStatus.rejected => AppColors.rejected,
    };

String _time(DateTime d) {
  final h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h12:$m ${d.hour >= 12 ? 'م' : 'ص'}';
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final Stream<List<Order>>? _stream = AuthService.current == null
      ? null
      : OrdersRepository.watchTodayForOffice(AuthService.current!.uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات اليوم')),
      body: _stream == null
          ? const Center(child: Text('انتهت الجلسة، سجّل الدخول من جديد'))
          : StreamBuilder<List<Order>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) return ErrorView(error: snapshot.error!);
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final orders = snapshot.data!;
                if (orders.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long, size: 64, color: Colors.black26),
                        SizedBox(height: 12),
                        Text('لا توجد طلبات اليوم'),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _OrderCard(order: orders[index]),
                  ),
                );
              },
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'طلب رقم ${order.number}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                _StatusBadge(status: order.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'أُرسل الساعة ${_time(order.createdAt)}',
              style: const TextStyle(color: AppColors.inkSoft),
            ),
            const Divider(height: 24),
            for (final l in order.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${l.qty} × ${l.name}'
                  '${l.note.isEmpty ? '' : ' — ${l.note}'}',
                ),
              ),
            if (order.generalNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'ملاحظة: ${order.generalNote}',
                style: const TextStyle(color: AppColors.inkSoft),
              ),
            ],
            const SizedBox(height: 16),
            if (order.status == OrderStatus.rejected)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.rejected.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.rejected.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.cancel, color: AppColors.rejected, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'تم رفض الطلب',
                          style: TextStyle(
                            color: AppColors.rejected,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (order.rejectReason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('السبب: ${order.rejectReason}'),
                    ],
                  ],
                ),
              )
            else
              _StatusSteps(status: order.status),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(color: c, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _StatusSteps extends StatelessWidget {
  final OrderStatus status;
  const _StatusSteps({required this.status});

  static const _steps = [
    OrderStatus.pending,
    OrderStatus.preparing,
    OrderStatus.ready,
  ];

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Row(
      children: [
        for (final s in _steps)
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: s.index <= status.index ? c : Colors.grey.shade300,
                  child: s.index <= status.index
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : Text(
                          '${s.index + 1}',
                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  statusLabel(s),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: s == status ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}