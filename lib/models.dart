import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:material_ui/material_ui.dart';

// مفتاح الأيقونة المخزَّن في القاعدة -> الأيقونة الفعلية
const Map<String, IconData> menuIcons = {
  'coffee': Icons.coffee,
  'local_cafe': Icons.local_cafe,
  'tea': Icons.emoji_food_beverage,
  'water': Icons.water_drop,
  'drink': Icons.local_drink,
  'cookie': Icons.cookie,
  'cake': Icons.cake,
  'bakery': Icons.bakery_dining,
  'lunch': Icons.lunch_dining,
  'icecream': Icons.icecream,
};

class MenuItem {
  final String id;
  String name;
  String category;
  String iconKey;
  bool available;
  int sort;

  MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.iconKey,
    this.available = true,
    this.sort = 0,
  });

  IconData get icon => menuIcons[iconKey] ?? Icons.local_cafe;

  factory MenuItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return MenuItem(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      category: (d['category'] ?? '') as String,
      iconKey: (d['icon'] ?? 'local_cafe') as String,
      available: (d['available'] ?? true) as bool,
      sort: ((d['sort'] ?? 0) as num).toInt(),
    );
  }
}

class OfficeAccount {
  final String id;
  String name;
  String username;
  String role; // office | buffet | it
  bool active;
  int createdAt;

  OfficeAccount({
    required this.id,
    required this.name,
    required this.username,
    this.role = 'office',
    this.active = true,
    this.createdAt = 0,
  });

  factory OfficeAccount.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return OfficeAccount(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      username: (d['username'] ?? '') as String,
      role: (d['role'] ?? 'office') as String,
      active: (d['active'] ?? true) as bool,
      createdAt: ((d['createdAt'] ?? 0) as num).toInt(),
    );
  }
}

String roleLabel(String role) => switch (role) {
      'it' => 'قسم IT',
      'buffet' => 'عامل البوفيه',
      _ => 'مكتب',
    };

enum OrderStatus { pending, preparing, ready, rejected }

class OrderLine {
  final String name;
  final int qty;
  final String note;

  const OrderLine({required this.name, required this.qty, this.note = ''});

  Map<String, dynamic> toMap() => {'name': name, 'qty': qty, 'note': note};

  factory OrderLine.fromMap(Map<String, dynamic> m) => OrderLine(
        name: (m['name'] ?? '') as String,
        qty: ((m['qty'] ?? 1) as num).toInt(),
        note: (m['note'] ?? '') as String,
      );
}

class Order {
  final String id;
  final int number;
  final String officeId;
  final String officeName;
  final String generalNote;
  final List<OrderLine> lines;
  final DateTime createdAt;
  final OrderStatus status;
  final String rejectReason;

  const Order({
    required this.id,
    required this.number,
    required this.officeId,
    required this.officeName,
    required this.generalNote,
    required this.lines,
    required this.createdAt,
    required this.status, required this.rejectReason,
  });

  factory Order.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final s = (d['status'] ?? 'pending') as String;
    return Order(
      id: doc.id,
      number: ((d['number'] ?? 0) as num).toInt(),
      officeId: (d['officeId'] ?? '') as String,
      officeName: (d['officeName'] ?? '') as String,
      generalNote: (d['generalNote'] ?? '') as String,
      lines: ((d['lines'] ?? const []) as List)
          .map((e) => OrderLine.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      // أثناء الحفظ المحلي قد يكون وقت الخادم فارغاً مؤقتاً
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == s,
        orElse: () => OrderStatus.pending,
      ),
      rejectReason: (d['rejectReason'] ?? '') as String,
    );
  }
}