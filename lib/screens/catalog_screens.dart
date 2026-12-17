import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../widgets/common.dart';

class BrandsScreen extends StatelessWidget {
  const BrandsScreen({super.key});
  @override Widget build(BuildContext context) => const SimpleCatalogScreen(
    table: 'brands', title: 'الشركة', plural: 'الشركات', field: 'name', icon: Icons.business_outlined,
    empty: 'لا توجد شركات. أضف شركة للبدء.',
  );
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});
  @override Widget build(BuildContext context) => const SimpleCatalogScreen(
    table: 'part_categories', title: 'التصنيف', plural: 'تصنيفات القطع', field: 'name', icon: Icons.category_outlined,
    empty: 'لا توجد تصنيفات. أضف تصنيفاً للبدء.',
  );
}

class SimpleCatalogScreen extends StatefulWidget {
  const SimpleCatalogScreen({super.key, required this.table, required this.title,
    required this.plural, required this.field, required this.icon, required this.empty});
  final String table, title, plural, field, empty;
  final IconData icon;
  @override State<SimpleCatalogScreen> createState() => _SimpleCatalogScreenState();
}

class _SimpleCatalogScreenState extends State<SimpleCatalogScreen> {
  final search = TextEditingController();
  List<Map<String, Object?>> rows = [];
  bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final term = search.text.trim();
    final result = await AppDatabase.instance.query(
      'SELECT * FROM ${widget.table} ${term.isEmpty ? '' : 'WHERE ${widget.field} LIKE ?'} ORDER BY id DESC',
      [if (term.isNotEmpty) '%$term%'],
    );
    if (mounted) setState(() { rows = result; loading = false; });
  }
  Future<void> edit([Map<String, Object?>? row]) async {
    final controller = TextEditingController(text: row?[widget.field]?.toString() ?? '');
    final saved = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(row == null ? 'إضافة ${widget.title}' : 'تعديل ${widget.title}'),
      content: TextField(controller: controller, autofocus: true, decoration: fieldDecoration('اسم ${widget.title}')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim().isNotEmpty), child: const Text('حفظ')),
      ],
    ));
    if (saved == true) {
      try {
        final values = {widget.field: controller.text.trim()};
        if (row == null) { await AppDatabase.instance.insert(widget.table, values); }
        else { await AppDatabase.instance.update(widget.table, values, row['id'] as int); }
        await load();
      } catch (_) { if (mounted) showMessage(context, 'تعذر الحفظ. ربما يوجد سجل بالاسم نفسه أو سجلات مرتبطة.'); }
    }
    controller.dispose();
  }
  Future<void> remove(Map<String, Object?> row) async {
    if (!await confirmDelete(context, widget.title)) return;
    try { await AppDatabase.instance.delete(widget.table, row['id'] as int); await load(); }
    catch (_) { if (mounted) showMessage(context, 'لا يمكن حذف هذا السجل لوجود بيانات مرتبطة به.'); }
  }
  @override void dispose() { search.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    TextField(controller: search, onChanged: (_) => load(), decoration: InputDecoration(
      hintText: 'بحث في ${widget.plural}', prefixIcon: const Icon(Icons.search),
      suffixIcon: IconButton(onPressed: () { search.clear(); load(); }, icon: const Icon(Icons.close)))),
    const SizedBox(height: 12),
    Row(children: [Expanded(child: Text('${widget.plural} (${rows.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
      FilledButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('إضافة'))]),
    const SizedBox(height: 8),
    Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : rows.isEmpty
      ? EmptyState(message: widget.empty, icon: widget.icon)
      : ListView.separated(itemCount: rows.length, separatorBuilder: (_, __) => const SizedBox(height: 7),
        itemBuilder: (context, index) { final row = rows[index]; return Card(child: ListTile(
          leading: CircleAvatar(child: Icon(widget.icon)), title: Text(row[widget.field].toString()),
          trailing: PopupMenuButton<String>(onSelected: (value) => value == 'edit' ? edit(row) : remove(row), itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('تعديل')),
            PopupMenuItem(value: 'delete', child: Text('حذف')),
          ]),
        )); })),
  ]));
}

class PhonesScreen extends StatefulWidget {
  const PhonesScreen({super.key});
  @override State<PhonesScreen> createState() => _PhonesScreenState();
}

class _PhonesScreenState extends State<PhonesScreen> {
  final search = TextEditingController();
  List<Map<String, Object?>> brands = [], rows = [];
  bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final term = '%${search.text.trim()}%';
    final db = AppDatabase.instance;
    final b = await db.query('SELECT * FROM brands ORDER BY name');
    final r = await db.query('''SELECT p.*, b.name AS brand FROM phones p
      JOIN brands b ON b.id = p.brand_id
      WHERE p.model LIKE ? OR p.model_code LIKE ? OR b.name LIKE ? ORDER BY p.id DESC''', [term, term, term]);
    if (mounted) setState(() { brands = b; rows = r; loading = false; });
  }
  Future<void> edit([Map<String, Object?>? row]) async {
    if (brands.isEmpty) { showMessage(context, 'أضف شركة أولاً قبل إضافة موديل.'); return; }
    int brandId = row?['brand_id'] as int? ?? brands.first['id'] as int;
    final model = TextEditingController(text: row?['model']?.toString() ?? '');
    final code = TextEditingController(text: row?['model_code']?.toString() ?? '');
    final notes = TextEditingController(text: row?['notes']?.toString() ?? '');
    final saved = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, dialogSet) => AlertDialog(
      title: Text(row == null ? 'إضافة موديل هاتف' : 'تعديل موديل الهاتف'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(value: brandId, decoration: fieldDecoration('الشركة'),
          items: brands.map((b) => DropdownMenuItem(value: b['id'] as int, child: Text(b['name'].toString()))).toList(),
          onChanged: (value) { if (value != null) dialogSet(() => brandId = value); }),
        const SizedBox(height: 10), TextField(controller: model, decoration: fieldDecoration('اسم الموديل')),
        const SizedBox(height: 10), TextField(controller: code, decoration: fieldDecoration('رمز الموديل')),
        const SizedBox(height: 10), TextField(controller: notes, maxLines: 2, decoration: fieldDecoration('ملاحظات')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, model.text.trim().isNotEmpty), child: const Text('حفظ'))],
    )));
    if (saved == true) {
      try {
        final values = {'brand_id': brandId, 'model': model.text.trim(), 'model_code': code.text.trim(), 'notes': notes.text.trim()};
        if (row == null) { await AppDatabase.instance.insert('phones', values); }
        else { await AppDatabase.instance.update('phones', values, row['id'] as int); }
        await load();
      } catch (_) { if (mounted) showMessage(context, 'تعذر حفظ الموديل. تحقق من عدم تكرار بياناته.'); }
    }
    model.dispose(); code.dispose(); notes.dispose();
  }
  Future<void> remove(Map<String, Object?> row) async {
    if (!await confirmDelete(context, 'الموديل')) return;
    try { await AppDatabase.instance.delete('phones', row['id'] as int); await load(); }
    catch (_) { if (mounted) showMessage(context, 'تعذر حذف الموديل لوجود بيانات مرتبطة به.'); }
  }
  @override void dispose() { search.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    TextField(controller: search, onChanged: (_) => load(), decoration: const InputDecoration(hintText: 'ابحث باسم الموديل أو الشركة أو الرمز', prefixIcon: Icon(Icons.search))),
    const SizedBox(height: 12),
    Row(children: [Expanded(child: Text('الهواتف والموديلات (${rows.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
      FilledButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('إضافة'))]),
    const SizedBox(height: 8),
    Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : rows.isEmpty
      ? const EmptyState(message: 'أضف موديلات الهواتف واربط كل موديل بالشركة المصنعة.', icon: Icons.smartphone)
      : ListView.separated(itemCount: rows.length, separatorBuilder: (_, __) => const SizedBox(height: 7),
        itemBuilder: (context, index) { final row = rows[index]; return Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.smartphone)),
          title: Text('${row['brand']} ${row['model']}', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('رمز الموديل: ${row['model_code'] ?? '—'}\n${row['notes'] ?? ''}'), isThreeLine: true,
          trailing: PopupMenuButton<String>(onSelected: (v) => v == 'edit' ? edit(row) : remove(row), itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('تعديل')), PopupMenuItem(value: 'delete', child: Text('حذف')),
          ]),
        )); })),
  ]));
}

class PartsScreen extends StatefulWidget {
  const PartsScreen({super.key});
  @override State<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends State<PartsScreen> {
  final search = TextEditingController();
  List<Map<String, Object?>> categories = [], rows = [];
  bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final term = '%${search.text.trim()}%';
    final db = AppDatabase.instance;
    final c = await db.query('SELECT * FROM part_categories ORDER BY name');
    final r = await db.query('''SELECT pt.*, c.name AS category FROM parts pt
      JOIN part_categories c ON c.id = pt.category_id
      WHERE pt.part_name LIKE ? OR pt.part_code LIKE ? OR c.name LIKE ? ORDER BY pt.id DESC''', [term, term, term]);
    if (mounted) setState(() { categories = c; rows = r; loading = false; });
  }
  Future<void> edit([Map<String, Object?>? row]) async {
    if (categories.isEmpty) { showMessage(context, 'أضف تصنيفاً أولاً قبل إضافة قطعة.'); return; }
    int categoryId = row?['category_id'] as int? ?? categories.first['id'] as int;
    final name = TextEditingController(text: row?['part_name']?.toString() ?? '');
    final code = TextEditingController(text: row?['part_code']?.toString() ?? '');
    final description = TextEditingController(text: row?['description']?.toString() ?? '');
    final saved = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, dialogSet) => AlertDialog(
      title: Text(row == null ? 'إضافة قطعة غيار' : 'تعديل قطعة الغيار'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(value: categoryId, decoration: fieldDecoration('التصنيف'),
          items: categories.map((c) => DropdownMenuItem(value: c['id'] as int, child: Text(c['name'].toString()))).toList(),
          onChanged: (v) { if (v != null) dialogSet(() => categoryId = v); }),
        const SizedBox(height: 10), TextField(controller: name, decoration: fieldDecoration('اسم القطعة')),
        const SizedBox(height: 10), TextField(controller: code, decoration: fieldDecoration('رقم القطعة')),
        const SizedBox(height: 10), TextField(controller: description, maxLines: 3, decoration: fieldDecoration('الوصف')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, name.text.trim().isNotEmpty), child: const Text('حفظ'))],
    )));
    if (saved == true) {
      try {
        final values = {'category_id': categoryId, 'part_name': name.text.trim(), 'part_code': code.text.trim(), 'description': description.text.trim()};
        if (row == null) { await AppDatabase.instance.insert('parts', values); }
        else { await AppDatabase.instance.update('parts', values, row['id'] as int); }
        await load();
      } catch (_) { if (mounted) showMessage(context, 'تعذر حفظ القطعة.'); }
    }
    name.dispose(); code.dispose(); description.dispose();
  }
  Future<void> remove(Map<String, Object?> row) async {
    if (!await confirmDelete(context, 'قطعة الغيار')) return;
    try { await AppDatabase.instance.delete('parts', row['id'] as int); await load(); }
    catch (_) { if (mounted) showMessage(context, 'تعذر حذف القطعة لوجود بيانات مرتبطة بها.'); }
  }
  @override void dispose() { search.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(16), child: Column(children: [
    TextField(controller: search, onChanged: (_) => load(), decoration: const InputDecoration(hintText: 'ابحث باسم القطعة أو رقمها أو تصنيفها', prefixIcon: Icon(Icons.search))),
    const SizedBox(height: 12),
    Row(children: [Expanded(child: Text('قطع الغيار (${rows.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
      FilledButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('إضافة'))]),
    const SizedBox(height: 8),
    Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : rows.isEmpty
      ? const EmptyState(message: 'أضف تصنيفات القطع ثم سجّل قطع الغيار.', icon: Icons.inventory_2_outlined)
      : ListView.separated(itemCount: rows.length, separatorBuilder: (_, __) => const SizedBox(height: 7),
        itemBuilder: (context, index) { final row = rows[index]; return Card(child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.memory)),
          title: Text(row['part_name'].toString()),
          subtitle: Text('${row['category']} • ${row['part_code'] ?? 'بدون رقم'}\n${row['description'] ?? ''}'), isThreeLine: true,
          trailing: PopupMenuButton<String>(onSelected: (v) => v == 'edit' ? edit(row) : remove(row), itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('تعديل')), PopupMenuItem(value: 'delete', child: Text('حذف')),
          ]),
        )); })),
  ]));
}
