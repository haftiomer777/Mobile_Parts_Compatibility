import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, int> totals = {};
  bool loading = true;

  @override void initState() { super.initState(); load(); }

  Future<void> load() async {
    final db = AppDatabase.instance;
    final values = <String, int>{
      'brands': await db.count('brands'),
      'phones': await db.count('phones'),
      'part_categories': await db.count('part_categories'),
      'parts': await db.count('parts'),
      'compatibilities': await db.count('compatibilities'),
    };
    if (mounted) setState(() { totals = values; loading = false; });
  }

  Widget stat(String label, String key, IconData icon, Color color) => Card(
    child: Padding(padding: const EdgeInsets.all(15), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(icon, color: color)),
        const SizedBox(height: 11),
        Text('${totals[key] ?? 0}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: appNavy)),
        Text(label, style: TextStyle(color: Colors.blueGrey.shade600)),
      ],
    )),
  );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: load,
    child: loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [appNavy, Color(0xFF24517D)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مرحباً بك في Phone Spares', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('دليلك لإدارة موديلات الهواتف وقطع الغيار ومعرفة القطع المتوافقة بسرعة.', style: TextStyle(color: Colors.white70, height: 1.6)),
            SizedBox(height: 12),
            Row(children: [
              Icon(Icons.offline_bolt, color: Color(0xFF8EE6C0)),
              SizedBox(width: 6),
              Text('يعمل دون إنترنت — البيانات محفوظة على جهازك', style: TextStyle(color: Color(0xFFB6F5D7), fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        const SectionTitle('ملخص قاعدة البيانات'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.55,
          children: [
            stat('الشركات', 'brands', Icons.business, appBlue),
            stat('الموديلات', 'phones', Icons.smartphone, Colors.deepPurple),
            stat('تصنيفات القطع', 'part_categories', Icons.category, Colors.orange),
            stat('قطع الغيار', 'parts', Icons.inventory, Colors.teal),
            stat('التوافقات', 'compatibilities', Icons.compare_arrows, Colors.green),
          ],
        ),
        const SizedBox(height: 14),
        const Card(child: ListTile(
          leading: CircleAvatar(child: Icon(Icons.tips_and_updates_outlined)),
          title: Text('نصيحة'),
          subtitle: Text('أضف الشركات أولاً، ثم موديلات الهواتف، وبعدها سجّل القطع والتوافقات بينها.'),
        )),
      ],
    ),
  );
}
