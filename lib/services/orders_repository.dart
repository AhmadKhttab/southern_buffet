import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models.dart';

// مفتاح اليوم المحلي: 2026-11-29
String dayKey([DateTime? d]) {
  final t = d ?? DateTime.now();
  final m = t.month.toString().padLeft(2, '0');
  final day = t.day.toString().padLeft(2, '0');
  return '${t.year}-$m-$day';
}

class OrdersRepository {
  OrdersRepository._();

  static final _db = FirebaseFirestore.instance;
  static final _col = _db.collection('orders');

  // كل طلبات مكتب واحد (لتنبيهات تغيّر الحالة)
  static Stream<List<Order>> watchForOffice(String officeId) =>
      _col.where('officeId', isEqualTo: officeId).snapshots().map((snap) {
        final list = snap.docs.map(Order.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  // طلبات مكتب واحد اليوم فقط
  static Stream<List<Order>> watchTodayForOffice(String officeId) => _col
          .where('officeId', isEqualTo: officeId)
          .where('day', isEqualTo: dayKey())
          .snapshots()
          .map((snap) {
        final list = snap.docs.map(Order.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  // كل طلبات اليوم (للبوفيه وIT)
  static Stream<List<Order>> watchToday() =>
      _col.where('day', isEqualTo: dayKey()).snapshots().map((snap) {
        final list = snap.docs.map(Order.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  // إنشاء طلب برقم متسلسل يبدأ من 1 كل يوم
  static Future<int> create({
    required String officeId,
    required String officeName,
    required String generalNote,
    required List<OrderLine> lines,
  }) {
    final today = dayKey();
    final counterRef = _db.collection('counters').doc('orders-$today');
    final orderRef = _col.doc();

    return _db.runTransaction<int>((tx) async {
      final snap = await tx.get(counterRef);
      final last =
          snap.exists ? ((snap.data()?['last'] ?? 0) as num).toInt() : 0;
      final number = last + 1;

      tx.set(counterRef, {'last': number});
      tx.set(orderRef, {
        'number': number,
        'day': today,
        'officeId': officeId,
        'officeName': officeName,
        'generalNote': generalNote,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'lines': lines.map((l) => l.toMap()).toList(),
      });
      return number;
    });
  }

  static Future<void> setStatus(
    String id,
    OrderStatus status, {
    String? reason,
  }) =>
      _col.doc(id).update({
        'status': status.name,
        if (status == OrderStatus.rejected && reason != null && reason.isNotEmpty)
          'rejectReason': reason,
      });
}