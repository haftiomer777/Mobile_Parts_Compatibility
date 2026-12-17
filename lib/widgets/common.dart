import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: Colors.blueGrey.shade300),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center,
          style: TextStyle(color: Colors.blueGrey.shade600, height: 1.5)),
      ]),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(text, style: const TextStyle(
      fontSize: 18, fontWeight: FontWeight.bold, color: appNavy))),
    if (trailing != null) trailing!,
  ]);
}

Future<bool> confirmDelete(BuildContext context, String item) async =>
    await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('تأكيد الحذف'),
      content: Text('هل تريد حذف $item؟ قد يمنع وجود سجلات مرتبطة إتمام الحذف.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
        FilledButton.tonal(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
      ],
    )) ?? false;

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

InputDecoration fieldDecoration(String label, {IconData? icon}) => InputDecoration(
  labelText: label,
  prefixIcon: icon == null ? null : Icon(icon),
);
