import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'operations_pages.dart';
import 'pos_page.dart';
import 'procurement_pages.dart';
import 'business_pages.dart';
import 'administration_pages.dart';
import 'administration_state.dart';

import 'package:orient_core/access_control.dart';
import 'package:orient_core/system_admin.dart';

import 'package:orient_design_system/orient_design_system.dart';

void main() => runApp(const ProviderScope(child: AdminApp()));

final themeProvider = StateProvider<ThemeMode?>((ref) => null);

const paths = [
  '/dashboard',
  '/products',
  '/inventory',
  '/pos',
  '/orders',
  '/review',
  '/suppliers',
  '/purchases',
  '/customers',
  '/finance',
  '/employees',
  '/branches',
  '/transfers',
  '/roles',
  '/attendance',
  '/notifications',
  '/settings',
  '/audit',
];
const nav = [
  OrientNavItem('Dashboard', Icons.dashboard_outlined),
  OrientNavItem('Products', Icons.medical_services_outlined),
  OrientNavItem('Inventory', Icons.inventory_2_outlined),
  OrientNavItem('POS', Icons.point_of_sale_outlined),
  OrientNavItem('Orders', Icons.receipt_long_outlined),
  OrientNavItem('Review', Icons.fact_check_outlined),
  OrientNavItem('Suppliers', Icons.business_outlined),
  OrientNavItem('Purchases', Icons.shopping_bag_outlined),
  OrientNavItem('Customers', Icons.people_outline),
  OrientNavItem('Finance', Icons.account_balance_wallet_outlined),
  OrientNavItem('Employees', Icons.badge_outlined),
  OrientNavItem('Branches', Icons.store_outlined),
  OrientNavItem('Transfers', Icons.swap_horiz),
  OrientNavItem('Roles', Icons.admin_panel_settings_outlined),
  OrientNavItem('Attendance', Icons.schedule),
  OrientNavItem('Notifications', Icons.notifications_outlined),
  OrientNavItem('Settings', Icons.settings_outlined),
  OrientNavItem('Audit', Icons.history),
];

const routePermissions = [
  Permission.dashboard,
  Permission.catalog,
  Permission.inventory,
  Permission.pos,
  Permission.orders,
  Permission.review,
  Permission.procurement,
  Permission.procurement,
  Permission.customers,
  Permission.finance,
  Permission.workforce,
  Permission.branches,
  Permission.transferView,
  Permission.audit,
  Permission.attendance,
  Permission.notifications,
  Permission.settings,
  Permission.audit,
];
bool mayNavigate(Actor a, int index) {
  // The legacy sales/procurement/CRM views still expose default-branch data only.
  // Only the two organization-wide synthetic administration personas may open them.
  if (index < 10 && !a.organizationWide && index != 5) return false;
  return AccessPolicy().allows(
    a,
    routePermissions[index],
    branch: mainBranchId,
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    redirect: (_, state) {
      final i = paths.indexOf(state.uri.path);
      if (i >= 0 && !mayNavigate(ref.read(actorProvider), i)) return '/denied';
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) => Consumer(
          builder: (context, ref, _) {
            final actor = ref.watch(actorProvider);
            final allowed = [
              for (var i = 0; i < paths.length; i++)
                if (mayNavigate(actor, i)) i,
            ];
            final index = allowed.indexOf(paths.indexOf(state.uri.path));
            return OrientShell(
              items: [for (final i in allowed) nav[i]],
              selectedIndex: index < 0 ? 0 : index,
              onSelect: (index) => context.go(paths[allowed[index]]),
              onToggleTheme: () => ref.read(themeProvider.notifier).state =
                  Theme.of(context).brightness == Brightness.light
                  ? ThemeMode.dark
                  : ThemeMode.light,
              child: child,
            );
          },
        ),
        routes: [
          GoRoute(path: '/', redirect: (_, _) => '/dashboard'),
          GoRoute(path: paths[0], builder: (_, _) => const DashboardPage()),
          GoRoute(path: paths[1], builder: (_, _) => const CatalogPage()),
          GoRoute(path: paths[2], builder: (_, _) => const InventoryPage()),
          GoRoute(path: paths[3], builder: (_, _) => const PosPage()),
          GoRoute(path: paths[4], builder: (_, _) => const OrdersPage()),
          GoRoute(path: paths[5], builder: (_, _) => const ReviewPage()),
          GoRoute(path: paths[6], builder: (_, _) => const SuppliersPage()),
          GoRoute(path: paths[7], builder: (_, _) => const PurchasesPage()),
          GoRoute(path: paths[8], builder: (_, _) => const CustomersPage()),
          GoRoute(path: paths[9], builder: (_, _) => const FinancePage()),
          for (var i = 10; i < paths.length; i++)
            GoRoute(
              path: paths[i],
              builder: (_, _) =>
                  AdministrationPage(nav[i].label, key: ValueKey(paths[i])),
            ),
          GoRoute(
            path: '/denied',
            builder: (_, _) => const OrientPage(
              title: 'Access denied',
              subtitle:
                  'This demo identity cannot open the requested workspace.',
              children: [
                OrientEmpty(
                  label: 'Select an authorized module from navigation.',
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
  ref.listen(actorProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(administrationRevision);
    final appearance = ref
        .watch(administrationProvider)
        .settings
        .value
        .appearance;
    final overrideTheme = ref.watch(themeProvider);
    return MaterialApp.router(
      title: 'Orient Plus Pharmacy | Administration',
      theme: OrientTheme.build(Brightness.light),
      darkTheme: OrientTheme.build(Brightness.dark),
      themeMode:
          overrideTheme ??
          switch (appearance) {
            Appearance.light => ThemeMode.light,
            Appearance.dark => ThemeMode.dark,
            Appearance.system => ThemeMode.system,
          },
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});
  @override
  Widget build(BuildContext context) => const OrientPage(
    title: 'Online orders',
    subtitle: 'Fulfillment workspace',
    children: [
      DemoNotice(),
      OrientEmpty(
        label: 'No online orders. Order backend integration is pending.',
        icon: Icons.receipt_long_outlined,
      ),
    ],
  );
}

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});
  @override
  Widget build(BuildContext context) => const OrientPage(
    title: 'Prescription review',
    subtitle: 'Pharmacist verification workspace',
    children: [
      DemoNotice(),
      OrientEmpty(
        label: 'No prescriptions submitted. Secure upload and authorized review are not connected yet.',
        icon: Icons.fact_check_outlined,
      ),
    ],
  );
}
