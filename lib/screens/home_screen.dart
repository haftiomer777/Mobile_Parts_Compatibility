import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'search_screen.dart';
import 'catalog_screens.dart';
import 'compatibility_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selected = 0;
  final titles = const ['الرئيسية', 'البحث عن توافق', 'الشركات', 'الهواتف والموديلات', 'تصنيفات القطع', 'قطع الغيار', 'إدارة التوافقات'];
  late final pages = const [
    DashboardScreen(), SearchScreen(), BrandsScreen(), PhonesScreen(),
    CategoriesScreen(), PartsScreen(), CompatibilityScreen(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(children: [
        const Icon(Icons.phone_android_rounded),
        const SizedBox(width: 10),
        Flexible(child: Text('Phone Spares  •  ${titles[selected]}',
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
      ]),
      actions: [IconButton(
        tooltip: 'حول التطبيق',
        icon: const Icon(Icons.info_outline),
        onPressed: () => showAboutDialog(
          context: context,
          applicationName: 'Phone Spares',
          applicationVersion: '2.0.0',
          applicationLegalese: 'دليل محلي لإدارة توافقات قطع غيار الهواتف.',
        ),
      )],
    ),
    body: IndexedStack(index: selected, children: pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: selected,
      onDestinationSelected: (index) => setState(() => selected = index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.search), label: 'بحث'),
        NavigationDestination(icon: Icon(Icons.business_outlined), label: 'الشركات'),
        NavigationDestination(icon: Icon(Icons.smartphone), label: 'الهواتف'),
        NavigationDestination(icon: Icon(Icons.category_outlined), label: 'التصنيفات'),
        NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'القطع'),
        NavigationDestination(icon: Icon(Icons.compare_arrows), label: 'التوافق'),
      ],
    ),
  );
}
