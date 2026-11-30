import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../models.dart';
import '../services/menu_repository.dart';
import '../theme.dart';
import 'login_screen.dart';

class _ItemData {
  final String name;
  final String category;
  final String iconKey;
  const _ItemData(this.name, this.category, this.iconKey);
}

class BuffetMenuScreen extends StatefulWidget {
  const BuffetMenuScreen({super.key});

  @override
  State<BuffetMenuScreen> createState() => _BuffetMenuScreenState();
}

class _BuffetMenuScreenState extends State<BuffetMenuScreen> {
  final _stream = MenuRepository.watch();

   void _logout() => performLogout(context);

  // ينفّذ عملية على القاعدة ويعرض رسالة إن فشلت
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذّر الحفظ: $e')));
    }
  }
    Future<void> _confirmDelete(MenuItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الصنف'),
        content: Text(
          'هل تريد حذف «${item.name}» نهائياً؟\n'
          'الطلبات السابقة لن تتأثر. وإن أردت إيقافه مؤقتاً فاستخدم المفتاح بدل الحذف.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: AppColors.rejected,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) _run(() => MenuRepository.delete(item.id));
  }

  Future<void> _openForm(List<MenuItem> all, {MenuItem? item}) async {
    final r = await showModalBottomSheet<_ItemData>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ItemForm(
        item: item,
        categories: all.map((e) => e.category).toSet().toList(),
      ),
    );
    if (r == null) return;

    if (item == null) {
      _run(() => MenuRepository.add(
            name: r.name,
            category: r.category,
            iconKey: r.iconKey,
          ));
    } else {
      _run(() => MenuRepository.update(
            item.id,
            name: r.name,
            category: r.category,
            iconKey: r.iconKey,
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MenuItem>>(
      stream: _stream,
      builder: (context, snapshot) {
        final all = snapshot.data ?? const <MenuItem>[];

        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة القائمة'),
            actions: [
              IconButton(
                tooltip: 'تسجيل الخروج',
                icon: const Icon(Icons.logout),
                onPressed: _logout,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            backgroundColor: AppColors.green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label:  Text('إضافة صنف',style: TextStyle(color: Colors.white)),
            onPressed: () => _openForm(all),
          ),
          body: _buildBody(snapshot, all),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<List<MenuItem>> snapshot, List<MenuItem> all) {
    if (snapshot.hasError) return ErrorView(error: snapshot.error!);
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (all.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('القائمة فارغة'),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(220, 48)),
              onPressed: () => _run(MenuRepository.seedDefaults),
              child: const Text('إضافة الأصناف الأساسية'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'المفتاح يتحكم بتوفر الصنف. إيقافه يخفي الصنف عن الموظفين.',
            style: TextStyle(color: Colors.black54),
          ),
        ),
        for (final item in all)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Opacity(
                opacity: item.available ? 1 : 0.4,
                child: CircleAvatar(
                  backgroundColor: AppColors.green,
                  child: Icon(item.icon, color: AppColors.gold),
                ),
              ),
              title: Text(
                item.name,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: item.available ? null : Colors.black45,
                ),
              ),
              subtitle: Text(
                item.available ? item.category : '${item.category} • مخفي',
              ),
                            trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: item.available,
                    onChanged: (v) =>
                        _run(() => MenuRepository.setAvailable(item.id, v)),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'خيارات',
                    onSelected: (v) {
                      if (v == 'edit') {
                        _openForm(all, item: item);
                      } else {
                        _confirmDelete(item);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('تعديل')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ItemForm extends StatefulWidget {
  final MenuItem? item;
  final List<String> categories;
  const _ItemForm({this.item, required this.categories});

  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.item?.name ?? '');
  late final _catCtrl =
      TextEditingController(text: widget.item?.category ?? '');
  late String _iconKey = widget.item?.iconKey ?? menuIcons.keys.first;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _catCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _ItemData(_nameCtrl.text.trim(), _catCtrl.text.trim(), _iconKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item == null ? 'إضافة صنف جديد' : 'تعديل الصنف',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'اسم الصنف'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'أدخل اسم الصنف' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _catCtrl,
                decoration: const InputDecoration(
                  labelText: 'التصنيف',
                  helperText: 'اختر من الموجود أو اكتب تصنيفاً جديداً',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'أدخل التصنيف' : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in widget.categories)
                    ActionChip(
                      label: Text(c),
                      onPressed: () => _catCtrl.text = c,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('الأيقونة'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in menuIcons.entries)
                    GestureDetector(
                      onTap: () => setState(() => _iconKey = e.key),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: e.key == _iconKey
                            ? AppColors.green
                            : Colors.grey.shade300,
                        child: Icon(
                          e.value,
                          color:
                              e.key == _iconKey ? AppColors.gold : Colors.black54,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );
  }
}