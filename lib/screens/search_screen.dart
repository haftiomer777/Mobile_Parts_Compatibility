import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../widgets/common.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  List<Map<String, Object?>> results = [];
  bool busy = false;

  Future<void> search() async {
    final term = controller.text.trim();
    if (term.isEmpty) { setState(() => results = []); return; }
    setState(() => busy = true);
    final pattern = '%$term%';
    try {
      final rows = await AppDatabase.instance.query('''
        SELECT co.id, b1.name AS base_brand, p1.model AS base_model,
          b2.name AS other_brand, p2.model AS other_model,
          pc.name AS category, pt.part_name AS part_name,
          co.compatibility_level, co.notes
        FROM compatibilities co
        JOIN phones p1 ON p1.id = co.base_phone_id
        JOIN brands b1 ON b1.id = p1.brand_id
        JOIN phones p2 ON p2.id = co.compatible_phone_id
        JOIN brands b2 ON b2.id = p2.brand_id
        JOIN part_categories pc ON pc.id = co.category_id
        LEFT JOIN parts pt ON pt.id = co.part_id
        WHERE p1.model LIKE ? OR p2.model LIKE ? OR b1.name LIKE ?
          OR b2.name LIKE ? OR pc.name LIKE ? OR pt.part_name LIKE ?
        ORDER BY p1.model LIMIT 250
      ''', [pattern, pattern, pattern, pattern, pattern, pattern]);
      if (mounted) setState(() { results = rows; busy = false; });
    } catch (error) {
      if (mounted) { setState(() => busy = false); showMessage(context, 'تعذر تنفيذ البحث: $error'); }
    }
  }

  @override void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: [
      TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => search(),
        decoration: InputDecoration(
          hintText: 'ابحث باسم الهاتف أو الشركة أو نوع القطعة',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(onPressed: search, icon: const Icon(Icons.arrow_forward)),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(child: busy
        ? const Center(child: CircularProgressIndicator())
        : results.isEmpty
          ? const EmptyState(message: 'اكتب اسم موديل أو شركة أو قطعة لعرض التوافقات المسجلة', icon: Icons.manage_search)
          : ListView.separated(
            itemCount: results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final row = results[index];
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.compare_arrows)),
                title: Text('${row['base_brand']} ${row['base_model']}  ↔  ${row['other_brand']} ${row['other_model']}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${row['category']}${row['part_name'] == null ? '' : ' • ${row['part_name']}'} • ${row['compatibility_level']}\n${row['notes'] ?? ''}'),
                isThreeLine: true,
              ));
            },
          ),
      ),
    ]),
  );
}
