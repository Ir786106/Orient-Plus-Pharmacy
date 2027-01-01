import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orient_core/access_control.dart';
import 'package:orient_core/workspaces.dart';
import 'package:orient_design_system/orient_design_system.dart';
import 'package:orient_admin_app/main.dart' as admin;
import 'package:orient_admin_app/administration_state.dart' as state;
import 'package:orient_admin_app/administration_pages.dart';
import 'package:orient_admin_app/operations_pages.dart' as ops;
import 'package:orient_admin_app/pos_page.dart';
import 'package:orient_admin_app/procurement_pages.dart';
import 'package:orient_admin_app/business_pages.dart';
import 'package:orient_customer_app/main.dart' as retail;

import 'public_experience.dart';

class UnifiedDemoApp extends StatefulWidget {
  const UnifiedDemoApp({super.key});
  @override
  State<UnifiedDemoApp> createState() => _UnifiedDemoAppState();
}

class _UnifiedDemoAppState extends State<UnifiedDemoApp> {
  WorkspaceRole? role;
  int generation = 0;
  @override
  Widget build(BuildContext context) {
    final selected = role;
    if (selected == null) {
      return MaterialApp(
        title: 'Orient Plus Pharmacy',
        theme: OrientTheme.build(Brightness.light),
        darkTheme: OrientTheme.build(Brightness.dark),
        debugShowCheckedModeBanner: false,
        home: PublicJourney(
          rolePicker: (back) => DemoWelcome(
            onBack: back,
            onSelect: (value) => setState(() {
              role = value;
              generation++;
            }),
          ),
          onCustomer: () => setState(() {
            role = WorkspaceRole.customer;
            generation++;
          }),
        ),
      );
    }
    return ProviderScope(
      key: ValueKey(generation),
      overrides: [
        state.legacyActorSwitcherProvider.overrideWithValue(false),
        if (selected != WorkspaceRole.customer)
          state.actorProvider.overrideWith(
            (ref) => selected == WorkspaceRole.owner
                ? state.demoActors.first
                : selected == WorkspaceRole.superAdmin
                ? state.demoActors.last
                : Actor('DEMO-${selected.code}', selected.staffRole, [
                    mainBranchId,
                  ]),
          ),
      ],
      child: DemoWorkspace(
        role: selected,
        onExit: () => setState(() => role = null),
      ),
    );
  }
}

class DemoWelcome extends StatelessWidget {
  const DemoWelcome({super.key, required this.onSelect, this.onBack});
  final VoidCallback? onBack;
  final ValueChanged<WorkspaceRole> onSelect;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: onBack == null
        ? null
        : AppBar(
            leading: IconButton(
              tooltip: 'Back to public preview',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
            ),
            title: const Text('Demo workspaces'),
          ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              const OrientBrand(),
              const SizedBox(height: 24),
              Text(
                'One pharmacy. Every workspace.',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Explore a synthetic demonstration. These are not accounts or real permissions. No real orders, payments, patient data or dispensing.',
              ),
              const SizedBox(height: 20),
              for (final role in WorkspaceRole.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () => onSelect(role),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Expanded(child: Text(role.label)),
                          const Icon(Icons.arrow_forward),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Destination {
  const _Destination(this.path, this.item, this.builder);
  final String path;
  final OrientNavItem item;
  final Widget Function() builder;
}

List<_Destination> destinations(WorkspaceRole role) {
  if (role == WorkspaceRole.customer) {
    final pages = <Widget Function()>[
      () => const retail.HomePage(),
      () => const retail.CatalogPage(),
      () => const retail.PrescriptionPage(),
      () => const retail.CartPage(),
      () => const retail.AccountPage(),
    ];
    return [
      for (var i = 0; i < retail.paths.length; i++)
        _Destination(retail.paths[i], retail.nav[i], pages[i]),
    ];
  }
  final adminPages = <Widget Function()>[
    () => const ops.DashboardPage(),
    () => const ops.CatalogPage(),
    () => const ops.InventoryPage(),
    () => const PosPage(),
    () => const admin.OrdersPage(),
    () => const admin.ReviewPage(),
    () => const SuppliersPage(),
    () => const PurchasesPage(),
    () => const CustomersPage(),
    () => const FinancePage(),
    for (var i = 10; i < admin.paths.length; i++)
      () =>
          AdministrationPage(admin.nav[i].label, key: ValueKey(admin.paths[i])),
  ];
  if (role.organizationWide) {
    final actor = Actor('DEMO-ROUTE', role.staffRole, []);
    return [
      for (var i = 0; i < admin.paths.length; i++)
        if (admin.mayNavigate(actor, i))
          _Destination(admin.paths[i], admin.nav[i], adminPages[i]),
    ];
  }
  // Existing legacy pages are default-branch synthetic only.
  final indices = switch (role) {
    WorkspaceRole.cashier => [3],
    WorkspaceRole.inventoryManager => [2, 12],
    WorkspaceRole.procurementOfficer => [6, 7],
    WorkspaceRole.accountant => [9],
    WorkspaceRole.hrManager => [10, 14],
    WorkspaceRole.auditor => [17],
    WorkspaceRole.pharmacist => [5],
    _ => <int>[],
  };
  return [
    for (final i in indices)
      _Destination(admin.paths[i], admin.nav[i], adminPages[i]),
    _Destination(
      '/workspace',
      const OrientNavItem('Workspace', Icons.badge_outlined),
      () => RoleOverview(role: role),
    ),
    if (indices.isEmpty)
      _Destination(
        '/status',
        const OrientNavItem('Status', Icons.info_outline),
        () => RoleOverview(role: role),
      ),
  ];
}

class RoleOverview extends StatelessWidget {
  const RoleOverview({super.key, required this.role});
  final WorkspaceRole role;
  @override
  Widget build(BuildContext context) => OrientPage(
    title: role.label,
    subtitle: 'Restricted synthetic workspace',
    children: [
      const DemoNotice(),
      OrientEmpty(
        label: switch (role) {
          WorkspaceRole.deliveryRider => 'No assigned deliveries. Assignment backend and confirmation controls are pending.',
          WorkspaceRole.pharmacist => 'Clinical credential validation and secure document review are not connected.',
          _ => 'Only migrated modules are available. Additional authorized operations will be connected after verification.',
        },
      ),
    ],
  );
}

class DemoWorkspace extends StatefulWidget {
  const DemoWorkspace({super.key, required this.role, required this.onExit});
  final WorkspaceRole role;
  final VoidCallback onExit;
  @override
  State<DemoWorkspace> createState() => _DemoWorkspaceState();
}

class _DemoWorkspaceState extends State<DemoWorkspace> {
  late final List<_Destination> modules = destinations(widget.role);
  ThemeMode theme = ThemeMode.system;
  late final GoRouter router = GoRouter(
    initialLocation: widget.role.landing,
    overridePlatformDefaultLocation: true,
    redirect: (_, route) {
      final path = route.uri.path;
      if (path == '/') return widget.role.landing;
      if (path != '/denied' && !modules.any((m) => m.path == path))
        return '/denied';
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, route, child) {
          final index = modules.indexWhere((m) => m.path == route.uri.path);
          return OrientShell(
            items: [for (final m in modules) m.item],
            selectedIndex: index < 0 ? 0 : index,
            onSelect: (i) => context.go(modules[i].path),
            onToggleTheme: () => setState(
              () => theme = Theme.of(context).brightness == Brightness.light
                  ? ThemeMode.dark
                  : ThemeMode.light,
            ),
            onExit: widget.onExit,
            child: child,
          );
        },
        routes: [
          for (final m in modules)
            GoRoute(path: m.path, builder: (_, _) => m.builder()),
          GoRoute(
            path: '/denied',
            builder: (_, _) => const OrientPage(
              title: 'Access denied',
              subtitle: 'This demonstration role cannot open that route.',
              children: [OrientEmpty(label: 'Select an allowed workspace.')],
            ),
          ),
        ],
      ),
    ],
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Orient Plus Pharmacy',
    theme: OrientTheme.build(Brightness.light),
    darkTheme: OrientTheme.build(Brightness.dark),
    themeMode: theme,
    routerConfig: router,
    debugShowCheckedModeBanner: false,
  );
}
