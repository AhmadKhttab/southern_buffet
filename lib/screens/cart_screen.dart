import 'package:material_ui/material_ui.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../services/menu_repository.dart';
import '../services/orders_repository.dart';
import '../theme.dart';

class CartScreen extends StatefulWidget {
  // نفس سلة شاشة القائمة (رقم الصنف -> الكمية)
  final Map<String, int> cart;
  final List<MenuItem> menu;

  const CartScreen({super.key, required this.cart, required this.menu});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _generalNoteCtrl = TextEditingController();
  final Map<String, String> _notes = {};
  bool _sending = false;

  @override
  void dispose() {
    _generalNoteCtrl.dispose();
    super.dispose();
  }

  MenuItem _itemOf(String id) => widget.menu.firstWhere((i) => i.id == id);

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _inc(String id) =>
      setState(() => widget.cart[id] = (widget.cart[id] ?? 0) + 1);

  void _dec(String id) {
    setState(() {
      final q = (widget.cart[id] ?? 0) - 1;
      if (q <= 0) {
        widget.cart.remove(id);
        _notes.remove(id);
      } else {
        widget.cart[id] = q;
      }
    });
    if (widget.cart.isEmpty) Navigator.of(context).pop(false);
  }

  Future<void> _send() async {
    if (_sending) return;

    final user = AuthService.current;
    if (user == null) {
      _toast('انتهت الجلسة، سجّل الدخول من جديد');
      return;
    }

    setState(() => _sending = true);
    try {
      // تأكد أن الأصناف ما زالت متاحة لحظة الإرسال
      final fresh = await MenuRepository.fetch();
      final byId = {for (final i in fresh) i.id: i};
      final gone = widget.cart.keys
          .where((id) => !(byId[id]?.available ?? false))
          .toList();

      if (gone.isNotEmpty) {
        final names = gone.map((id) => _itemOf(id).name).join('، ');
        setState(() {
          for (final id in gone) {
            widget.cart.remove(id);
            _notes.remove(id);
          }
          _sending = false;
        });
        _toast('أصناف لم تعد متاحة وأُزيلت من السلة: $names');
        if (widget.cart.isEmpty && mounted) Navigator.of(context).pop(false);
        return;
      }

      final lines = widget.cart.entries
          .map((e) => OrderLine(
                name: _itemOf(e.key).name,
                qty: e.value,
                note: (_notes[e.key] ?? '').trim(),
              ))
          .toList();

      await OrdersRepository.create(
        officeId: user.uid,
        officeName: user.name,
        generalNote: _generalNoteCtrl.text.trim(),
        lines: lines,
      );

      widget.cart.clear();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _toast('تعذّر إرسال الطلب: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.cart.entries.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('سلة الطلب')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'الطلب من: ${AuthService.current?.name ?? ''}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          for (final e in entries)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.green,
                          child: Icon(_itemOf(e.key).icon, color: AppColors.gold),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _itemOf(e.key).name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.remove),
                          onPressed: () => _dec(e.key),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${e.value}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton.filled(
                          icon: const Icon(Icons.add),
                          onPressed: () => _inc(e.key),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _NoteField(
                      key: ValueKey('note-${e.key}'),
                      initial: _notes[e.key] ?? '',
                      showSugarChips: _itemOf(e.key).category == 'مشروبات ساخنة',
                      onChanged: (v) => _notes[e.key] = v,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _generalNoteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ملاحظات عامة على الطلب (اختياري)',
              prefixIcon: Icon(Icons.notes),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: _sending
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.gold),
                  )
                : const Icon(Icons.send),
            label: Text(_sending ? 'جارٍ الإرسال...' : 'إرسال الطلب'),
            onPressed: _sending ? null : _send,
          ),
        ),
      ),
    );
  }
}

// حقل ملاحظة لكل صنف، مع اختصارات السكر للمشروبات الساخنة
class _NoteField extends StatefulWidget {
  final String initial;
  final bool showSugarChips;
  final ValueChanged<String> onChanged;

  const _NoteField({
    super.key,
    required this.initial,
    required this.showSugarChips,
    required this.onChanged,
  });

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial);

  static const _sugarOptions = ['بدون سكر', 'سكر وسط', 'سكر زيادة'];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showSugarChips) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final s in _sugarOptions)
                ActionChip(
                  label: Text(s),
                  onPressed: () {
                    _ctrl.text = s;
                    widget.onChanged(s);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: _ctrl,
          onChanged: widget.onChanged,
          decoration: const InputDecoration(
            hintText: 'ملاحظة (اختياري)',
            isDense: true,
            prefixIcon: Icon(Icons.edit_note),
          ),
        ),
      ],
    );
  }
}