import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../models.dart';
import '../services/accounts_repository.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'change_password_sheet.dart';
import 'login_screen.dart';

class _AccountData {
  final String name;
  final String username;
  final String password;
  final String role;
  const _AccountData(this.name, this.username, this.password, this.role);
}

IconData _roleIcon(String role) => switch (role) {
      'it' => Icons.admin_panel_settings,
      'buffet' => Icons.restaurant,
      _ => Icons.apartment,
    };

class BuffetAccountsScreen extends StatefulWidget {
  const BuffetAccountsScreen({super.key});

  @override
  State<BuffetAccountsScreen> createState() => _BuffetAccountsScreenState();
}

class _BuffetAccountsScreenState extends State<BuffetAccountsScreen> {
  final _stream = AccountsRepository.watch();

  void _logout() => performLogout(context);

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      _toast('تعذّر الحفظ: $e');
    }
  }

  Future<void> _create(_AccountData r) async {
    _toast('جارٍ إنشاء الحساب...');
    try {
      await AccountsRepository.create(
        name: r.name,
        username: r.username,
        password: r.password,
        role: r.role,
      );
      _toast('تمت إضافة الحساب');
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          _toast('اسم المستخدم مستخدم بالفعل');
        case 'weak-password':
          _toast('كلمة المرور ضعيفة (6 أحرف على الأقل)');
        default:
          _toast('تعذّر إنشاء الحساب (${e.code})');
      }
    } catch (e) {
      _toast('تعذّر إنشاء الحساب: $e');
    }
  }

  Future<void> _openForm(
    List<OfficeAccount> everyone, {
    OfficeAccount? account,
  }) async {
    final r = await showModalBottomSheet<_AccountData>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AccountForm(
        account: account,
        existingUsernames: everyone.map((a) => a.username).toSet(),
      ),
    );
    if (r == null) return;

    if (account == null) {
      _create(r);
    } else {
      _run(() => AccountsRepository.update(account.id, name: r.name, role: r.role));
      _toast('تم حفظ التعديلات');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<OfficeAccount>>(
      stream: _stream,
      builder: (context, snapshot) {
        final everyone = snapshot.data ?? const <OfficeAccount>[];
        final myUid = AuthService.current?.uid;
        // لا نعرض حسابك أنت، كي لا تعطّله بالخطأ
        final shown = everyone.where((a) => a.id != myUid).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة الحسابات'),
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
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            backgroundColor: AppColors.green,
            foregroundColor: AppColors.gold,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('إضافة حساب',style: TextStyle(color: Colors.white)),
            onPressed: () => _openForm(everyone),
          ),
          body: _buildBody(snapshot, everyone, shown),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<List<OfficeAccount>> snapshot,
    List<OfficeAccount> everyone,
    List<OfficeAccount> shown,
  ) {
    if (snapshot.hasError) return ErrorView(error: snapshot.error!);
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (shown.isEmpty) {
      return const Center(child: Text('لا توجد حسابات أخرى بعد'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'المفتاح يفعّل الحساب أو يعطّله. الحساب المعطّل لا يستطيع الدخول ولا الوصول للبيانات.',
            style: TextStyle(color: AppColors.inkSoft),
          ),
        ),
        for (final a in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                leading: Opacity(
                  opacity: a.active ? 1 : 0.4,
                  child: CircleAvatar(
                    backgroundColor: AppColors.green,
                    child: Icon(_roleIcon(a.role), color: AppColors.gold),
                  ),
                ),
                title: Text(
                  a.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: a.active ? null : Colors.black45,
                  ),
                ),
                subtitle: Text(
                  '${roleLabel(a.role)} • ${a.username}${a.active ? '' : ' • معطّل'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: a.active,
                      onChanged: (v) =>
                          _run(() => AccountsRepository.setActive(a.id, v)),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openForm(everyone, account: a),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AccountForm extends StatefulWidget {
  final OfficeAccount? account;
  final Set<String> existingUsernames;

  const _AccountForm({this.account, required this.existingUsernames});

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl =
      TextEditingController(text: widget.account?.name ?? '');
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  late String _role = widget.account?.role ?? 'office';

  bool get _isEdit => widget.account != null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_AccountData(
      _nameCtrl.text.trim(),
      _userCtrl.text.trim().toLowerCase(),
      _passCtrl.text,
      _role,
    ));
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
                _isEdit ? 'تعديل الحساب' : 'إضافة حساب جديد',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 16),
              const Text('نوع الحساب'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final r in const ['office', 'buffet', 'it'])
                    ChoiceChip(
                      label: Text(roleLabel(r)),
                      selected: _role == r,
                      onSelected: (_) => setState(() => _role = r),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'الاسم'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'أدخل الاسم' : null,
              ),
              const SizedBox(height: 12),
              if (_isEdit) ...[
                Text('اسم المستخدم: ${widget.account!.username}'),
                const SizedBox(height: 8),
                const Text(
                  'اسم المستخدم لا يتغير. وكل مستخدم يغيّر كلمة مروره بنفسه من أيقونة المفتاح.',
                  style: TextStyle(color: AppColors.inkSoft),
                ),
              ] else ...[
                TextFormField(
                  controller: _userCtrl,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم',
                    helperText: 'حروف إنجليزية صغيرة وأرقام فقط، بدون مسافات',
                  ),
                  validator: (value) {
                    final v = (value ?? '').trim().toLowerCase();
                    if (v.isEmpty) return 'أدخل اسم المستخدم';
                    if (!RegExp(r'^[a-z0-9_.]+$').hasMatch(v)) {
                      return 'حروف إنجليزية صغيرة وأرقام فقط، بدون مسافات';
                    }
                    if (widget.existingUsernames.contains(v)) {
                      return 'اسم المستخدم مستخدم لحساب آخر';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور المؤقتة',
                    helperText: '6 أحرف على الأقل، ويغيّرها المستخدم عند أول دخول',
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'كلمة المرور 6 أحرف على الأقل'
                      : null,
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );
  }
}