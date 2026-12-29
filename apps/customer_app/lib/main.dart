import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orient_core/orient_core.dart';
import 'package:orient_design_system/orient_design_system.dart';

void main() => runApp(const ProviderScope(child: CustomerApp()));

final themeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);
final catalogProvider = Provider<List<Product>>(
  (ref) => const DemoCatalogRepository().products(),
);
final cartProvider = StateProvider<Map<String, int>>((ref) => const {});

const paths = ['/home', '/catalog', '/rx', '/cart', '/account'];
const nav = [
  OrientNavItem('Home', Icons.home_outlined),
  OrientNavItem('Browse', Icons.search),
  OrientNavItem('Rx', Icons.document_scanner_outlined),
  OrientNavItem('Cart', Icons.shopping_cart_outlined),
  OrientNavItem('Account', Icons.person_outline),
];

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      ShellRoute(
        builder: (context, state, child) => Consumer(
          builder: (context, ref, _) {
            final index = paths.indexOf(state.uri.path);
            return OrientShell(
              items: nav,
              selectedIndex: index < 0 ? 0 : index,
              onSelect: (i) => context.go(paths[i]),
              onToggleTheme: () => ref.read(themeProvider.notifier).state =
                  ref.read(themeProvider) == ThemeMode.light
                  ? ThemeMode.dark
                  : ThemeMode.light,
              child: child,
            );
          },
        ),
        routes: [
          GoRoute(path: '/', redirect: (_, _) => '/home'),
          GoRoute(path: paths[0], builder: (_, _) => const HomePage()),
          GoRoute(path: paths[1], builder: (_, _) => const CatalogPage()),
          GoRoute(path: paths[2], builder: (_, _) => const PrescriptionPage()),
          GoRoute(path: paths[3], builder: (_, _) => const CartPage()),
          GoRoute(path: paths[4], builder: (_, _) => const AccountPage()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Orient Plus Pharmacy',
    theme: OrientTheme.build(Brightness.light),
    darkTheme: OrientTheme.build(Brightness.dark),
    themeMode: ref.watch(themeProvider),
    routerConfig: ref.watch(routerProvider),
    debugShowCheckedModeBanner: false,
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => OrientPage(
    title: 'Your pharmacy, closer to home',
    subtitle: 'Explore healthcare essentials',
    children: [
      const DemoNotice(),
      OrientPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.document_scanner_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Have a prescription?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Submit a document for pharmacist verification when the secure service is connected. AI drafts are never approved prescriptions.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.go('/rx'),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Prescription workspace'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      OrientPanel(
        child: ListTile(
          leading: const Icon(Icons.search),
          title: const Text('Browse healthcare products'),
          subtitle: const Text('Search the synthetic catalog'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/catalog'),
        ),
      ),
      OrientPanel(
        child: ListTile(
          leading: const Icon(Icons.shopping_bag_outlined),
          title: const Text('View cart'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/cart'),
        ),
      ),
    ],
  );
}

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key});
  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final products = searchCatalog(ref.watch(catalogProvider), query);
    final cart = ref.watch(cartProvider);
    return OrientPage(
      title: 'Browse catalog',
      subtitle: 'Fictional products for development',
      children: [
        const DemoNotice(),
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: const InputDecoration(
            labelText: 'Search products',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        if (products.isEmpty) const OrientEmpty(label: 'No matching products'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 850
                ? 3
                : constraints.maxWidth >= 500
                ? 2
                : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final p in products)
                  SizedBox(
                    width: width,
                    child: OrientPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.medical_services_outlined,
                            size: 40,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            p.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(p.category),
                          const SizedBox(height: 10),
                          Text(
                            formatPkr(p.priceMinor),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          if (p.requiresPrescription)
                            OutlinedButton(
                              onPressed: () => context.go('/rx'),
                              child: const Text('Prescription required'),
                            )
                          else
                            FilledButton(
                              onPressed: p.stock <= (cart[p.id] ?? 0)
                                  ? null
                                  : () {
                                      ref.read(cartProvider.notifier).state = {
                                        ...cart,
                                        p.id: (cart[p.id] ?? 0) + 1,
                                      };
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Added to demo cart'),
                                        ),
                                      );
                                    },
                              child: Text(
                                p.stock == 0 ? 'Out of stock' : 'Add to cart',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class CartPage extends ConsumerWidget {
  const CartPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final products = ref
        .watch(catalogProvider)
        .where((p) => cart.containsKey(p.id))
        .toList();
    final total = products.fold<int>(
      0,
      (sum, p) => sum + p.priceMinor * cart[p.id]!,
    );
    return OrientPage(
      title: 'Shopping cart',
      subtitle: 'Review your demo selection',
      children: [
        const DemoNotice(),
        if (products.isEmpty)
          OrientPanel(
            child: Column(
              children: [
                const Text('Your cart is empty.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go('/catalog'),
                  child: const Text('Browse catalog'),
                ),
              ],
            ),
          ),
        for (final p in products)
          OrientPanel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name),
              subtitle: Text('${cart[p.id]} × ${formatPkr(p.priceMinor)}'),
              trailing: IconButton(
                tooltip: 'Remove one unit',
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: () {
                  final updated = {...cart};
                  final count = updated[p.id]!;
                  if (count <= 1) {
                    updated.remove(p.id);
                  } else {
                    updated[p.id] = count - 1;
                  }
                  ref.read(cartProvider.notifier).state = updated;
                },
              ),
            ),
          ),
        if (products.isNotEmpty)
          OrientPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo subtotal: ${formatPkr(total)}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Checkout is disabled until server quote and stock validation are connected.',
                ),
                const SizedBox(height: 12),
                const FilledButton(
                  onPressed: null,
                  child: Text('Checkout unavailable'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class PrescriptionPage extends StatelessWidget {
  const PrescriptionPage({super.key});
  @override
  Widget build(BuildContext context) => const OrientPage(
    title: 'Prescriptions',
    subtitle: 'Private prescription submission',
    children: [
      DemoNotice(),
      OrientEmpty(
        label: 'Secure upload is not yet connected. Do not upload patient data in this preview.',
        icon: Icons.lock_outline,
      ),
    ],
  );
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});
  @override
  Widget build(BuildContext context) => const OrientPage(
    title: 'Your account',
    subtitle: 'Profile and orders',
    children: [
      DemoNotice(),
      OrientEmpty(
        label: 'Secure sign-in and order history will become available after authentication integration.',
        icon: Icons.person_outline,
      ),
    ],
  );
}
