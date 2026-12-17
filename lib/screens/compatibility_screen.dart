import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../widgets/common.dart';

class CompatibilityScreen extends StatefulWidget {
  const CompatibilityScreen({super.key});
  @override State<CompatibilityScreen> createState() => _CompatibilityScreenState();
}

class _CompatibilityScreenState extends State<CompatibilityScreen> {
  List<Map<String, Object?>> phones = [], categories = [], parts = [], rows = [];
  final notes = TextEditingController();
  int? basePhone, compatiblePhone, categoryId, partId;
  String level = 'مؤكد';
  bool loading = true, saving = false;

  @override void initState() { super.initState(); load(); }

  Future<void> load() async {
    final db = AppDatabase.instance;
    final phoneRows = await db.query('''SELECT p.id, b.name AS brand, p.model
      FROM phones p JOIN brands b ON b.id = p.brand_id ORDER BY b.name, p.model''');
    final categoryRows = await db.query('SELECT * FROM part_categories ORDER BY name');
    final partRows = await db.query('SELECT * FROM parts ORDER BY part_name');
    final compatibilityRows = await db.query('''
      SELECT co.*, b1.name AS brand1, p1.model AS model1,
        b2.name AS brand2, p2.model AS model2, c.name AS category,
        pt.part_name AS part_name
      FROM compatibilities co
      JOIN phones p1 ON p1.id = co.base_phone_id
      JOIN brands b1 ON b1.id = p1.brand_id
      JOIN phones p2 ON p2.id = co.compatible_phone_id
      JOIN brands b2 ON b2.id = p2.brand_id
      JOIN part_categories c ON c.id = co.category_id
      LEFT JOIN parts pt ON pt.id = co.part_id
      ORDER BY co.id DESC
    ''');
    if (!mounted) return;
    setState(() {
      phones = phoneRows; categories = categoryRows; parts = partRows; rows = compatibilityRows;
      if (!phones.any((x) => x['id'] == basePhone)) basePhone = phones.isNotEmpty ? phones.first['id'] as int : null;
      if (!phones.any((x) => x['id'] == compatiblePhone)) compatiblePhone = phones.length > 1 ? phones[1]['id'] as int : null;
      if (!categories.any((x) => x['id'] == categoryId)) categoryId = categories.isNotEmpty ? categories.first['id'] as int : null;
      if (!parts.any((x) => x['id'] == partId)) partId = null;
      loading = false;
    });
  }

  String phoneLabel(Map<String, Object?> row) => '${row['brand']} ${row['model']}';

  Future<void> add() async {
    if (phones.length < 2 || categories.isEmpty || basePhone == null || compatiblePhone == null || categoryId == null) {
      showMessage(context, 'أدخل موديلين على الأقل وتصنيف قطعة أولاً.'); return;
    }
    if (basePhone == compatiblePhone) { showMessage(context, 'اختر موديلين مختلفين.'); return; }
    setState(() => saving = true);
    try {
      final duplicate = await AppDatabase.instance.query('''SELECT id FROM compatibilities
        WHERE base_phone_id = ? AND compatible_phone_id = ? AND category_id = ? AND part_id IS ?''',
        [basePhone, compatiblePhone, categoryId, partId]);
      if (duplicate.isNotEmpty) {
        if (mounted) showMessage(context, 'هذا التوافق مسجل مسبقاً.');
      } else {
        await AppDatabase.instance.insert('compatibilities', {
          'base_phone_id': basePhone,
          'compatible_phone_id': compatiblePhone,
          'category_id': categoryId,
          'part_id': partId,
          'compatibility_level': level,
          'notes': notes.text.trim(),
        });
        notes.clear();
        await load();
        if (mounted) showMessage(context, 'تم حفظ التوافق بنجاح.');
      }
    } catch (_) {
      if (mounted) showMessage(context, 'تعذر حفظ التوافق. تحقق من البيانات المدخلة.');
    } finally { if (mounted) setState(() => saving = false); }
  }

  Future<void> remove(Map<String, Object?> row) async {
    if (!await confirmDelete(context, 'التوافق')) return;
    await AppDatabase.instance.delete('compatibilities', row['id'] as int);
    await load();
  }

  Widget selector(String label, int? value, List<Map<String, Object?>> items,
      ValueChanged<int?> onChanged, String Function(Map<String, Object?>) labelOf) =>
    DropdownButtonFormField<int>(
      value: value,
      isExpanded: true,
      decoration: fieldDecoration(label),
      items: items.map((item) => DropdownMenuItem<int>(
        value: item['id'] as int,
        child: Text(labelOf(item), overflow: TextOverflow.ellipsis),
      )).toList(),
      onChanged: onChanged,
    );

  @override void dispose() { notes.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => loading
    ? const Center(child: CircularProgressIndicator())
    : ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        const Align(alignment: Alignment.centerRight, child: Text('إضافة توافق جديد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
        const SizedBox(height: 12),
        selector('الموديل الأساسي', basePhone, phones, (v) => setState(() => basePhone = v), phoneLabel),
        const SizedBox(height: 10),
        selector('الموديل المتوافق', compatiblePhone, phones, (v) => setState(() => compatiblePhone = v), phoneLabel),
        const SizedBox(height: 10),
        selector('نوع القطعة', categoryId, categories, (v) => setState(() => categoryId = v), (x) => x['name'].toString()),
        const SizedBox(height: 10),
        if (parts.isNotEmpty) selector('القطعة المحددة (اختياري)', partId, parts,
          (v) => setState(() => partId = v), (x) => x['part_name'].toString()),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: level, decoration: fieldDecoration('درجة التوافق'),
          items: const ['مؤكد', 'مجرّب', 'بحاجة إلى تحقق'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) { if (v != null) setState(() => level = v); },
        ),
        const SizedBox(height: 10),
        TextField(controller: notes, maxLines: 2, decoration: fieldDecoration('ملاحظات فنية')),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: saving ? null : add,
          icon: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
          label: const Text('حفظ التوافق'),
        )),
      ]))),
      const SizedBox(height: 16),
      SectionTitle('التوافقات المسجلة (${rows.length})'),
      const SizedBox(height: 8),
      if (rows.isEmpty) const EmptyState(message: 'لم تسجل أي توافقات بعد.', icon: Icons.compare_arrows)
      else ...rows.map((row) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.compare_arrows)),
          title: Text('${row['brand1']} ${row['model1']}  ↔  ${row['brand2']} ${row['model2']}', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${row['category']}${row['part_name'] == null ? '' : ' • ${row['part_name']}'} • ${row['compatibility_level']}\n${row['notes'] ?? ''}'),
          isThreeLine: true,
          trailing: IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete_outline), onPressed: () => remove(row)),
        )),
      )),
    ]);
}
