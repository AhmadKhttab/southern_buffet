import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class MenuRepository {
    static Future<void> delete(String id) => _col.doc(id).delete();
    static Future<List<MenuItem>> fetch() async {
    final snap = await _col.get();
    return snap.docs.map(MenuItem.fromDoc).toList();
  }
  MenuRepository._();

  static final _col = FirebaseFirestore.instance.collection('menuItems');

  // بثّ لحظي: أي تغيير في القاعدة يصل فوراً
  static Stream<List<MenuItem>> watch() => _col.snapshots().map((snap) {
        final items = snap.docs.map(MenuItem.fromDoc).toList();
        items.sort((a, b) => a.sort.compareTo(b.sort));
        return items;
      });

  static Future<void> add({
    required String name,
    required String category,
    required String iconKey,
  }) =>
      _col.add({
        'name': name,
        'category': category,
        'icon': iconKey,
        'available': true,
        'sort': DateTime.now().millisecondsSinceEpoch,
      });

  static Future<void> update(
    String id, {
    required String name,
    required String category,
    required String iconKey,
  }) =>
      _col.doc(id).update({
        'name': name,
        'category': category,
        'icon': iconKey,
      });

  static Future<void> setAvailable(String id, bool value) =>
      _col.doc(id).update({'available': value});

  // أصناف أساسية للبدء السريع (تُستخدم مرة واحدة)
  static Future<void> seedDefaults() {
    const defaults = [
      ['قهوة عربية', 'مشروبات ساخنة', 'coffee'],
      ['نسكافيه', 'مشروبات ساخنة', 'local_cafe'],
      ['شاي', 'مشروبات ساخنة', 'tea'],
      ['ماء', 'مشروبات باردة', 'water'],
      ['عصير', 'مشروبات باردة', 'drink'],
      ['بسكويت', 'ضيافة', 'cookie'],
      ['كيك', 'ضيافة', 'cake'],
    ];
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < defaults.length; i++) {
      batch.set(_col.doc(), {
        'name': defaults[i][0],
        'category': defaults[i][1],
        'icon': defaults[i][2],
        'available': true,
        'sort': i + 1,
      });
    }
    return batch.commit();
  }
}