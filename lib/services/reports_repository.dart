import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models.dart';

// أسماء الأشهر (عدّلها هنا إن أردت صيغة أخرى)
const _months = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

String monthName(DateTime d) => '${_months[d.month - 1]} ${d.year}';

class OfficeStat {
  final String officeId;
  String name;
  int orders = 0; // الطلبات المقبولة
  int rejected = 0;
  int items = 0; // مجموع الأصناف
  final Map<String, int> byItem = {};

  OfficeStat(this.officeId, this.name);
}

class MonthReport {
  final DateTime month;
  final List<OfficeStat> offices;

  MonthReport(this.month, this.offices);

  int get totalOrders => offices.fold(0, (a, o) => a + o.orders);
  int get totalItems => offices.fold(0, (a, o) => a + o.items);

  // نص جاهز للنسخ والإرسال
  String toText() {
    final out = StringBuffer('تقرير استهلاك البوفيه — ${monthName(month)}\n');
    out.writeln(
      'إجمالي الطلبات المقبولة: $totalOrders | إجمالي الأصناف: $totalItems',
    );
    for (final o in offices) {
      out.writeln();
      out.writeln(
        '${o.name}: ${o.orders} طلب، ${o.items} صنف'
        '${o.rejected > 0 ? ' (مرفوض: ${o.rejected})' : ''}',
      );
      final items = o.byItem.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final e in items) {
        out.writeln('  - ${e.key}: ${e.value}');
      }
    }
    return out.toString().trim();
  }
}

class ReportsRepository {
  ReportsRepository._();

  static Future<MonthReport> load(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);

    final snap = await FirebaseFirestore.instance
        .collection('orders')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .get();

    final map = <String, OfficeStat>{};
    for (final doc in snap.docs) {
      final o = Order.fromDoc(doc);
      final s = map.putIfAbsent(o.officeId, () => OfficeStat(o.officeId, o.officeName));
      s.name = o.officeName;

      if (o.status == OrderStatus.rejected) {
        s.rejected++;
        continue;
      }
      if (o.status == OrderStatus.pending) continue; // لم تُقبل

      s.orders++;
      for (final l in o.lines) {
        s.items += l.qty;
        s.byItem[l.name] = (s.byItem[l.name] ?? 0) + l.qty;
      }
    }

    final list = map.values.where((s) => s.orders > 0 || s.rejected > 0).toList()
      ..sort((a, b) => b.items.compareTo(a.items));
    return MonthReport(month, list);
  }
}