import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:office_buffet/widget/error_view.dart';
import '../services/reports_repository.dart';
import '../theme.dart';
import 'login_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<MonthReport> _future = ReportsRepository.load(_month);

  void _shift(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _future = ReportsRepository.load(_month);
    });
  }

  void _reload() => setState(() => _future = ReportsRepository.load(_month));

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canNext = _month.isBefore(DateTime(now.year, now.month));

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
            onPressed: () => performLogout(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'الشهر السابق',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    monthName(_month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                IconButton(
                  tooltip: 'الشهر التالي',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: canNext ? () => _shift(1) : null,
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<MonthReport>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildReport(snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReport(MonthReport report) {
    if (report.offices.isEmpty) {
      return const Center(child: Text('لا توجد طلبات في هذا الشهر'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(label: 'الطلبات المقبولة', value: '${report.totalOrders}'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(label: 'مجموع الأصناف', value: '${report.totalItems}'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.greenMid,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.copy),
          label: const Text('نسخ التقرير كنص'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: report.toText()));
            if (!mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('تم نسخ التقرير، يمكنك لصقه في أي مكان')),
              );
          },
        ),
        const SizedBox(height: 16),
        for (final o in report.offices)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.green,
                  child: Icon(Icons.apartment, color: AppColors.gold),
                ),
                title: Text(
                  o.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${o.orders} طلب • ${o.items} صنف'
                  '${o.rejected > 0 ? ' • مرفوض: ${o.rejected}' : ''}',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in (o.byItem.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value))))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(child: Text(e.key)),
                          Text(
                            '${e.value}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.greenMid,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: AppColors.inkSoft)),
          ],
        ),
      ),
    );
  }
}