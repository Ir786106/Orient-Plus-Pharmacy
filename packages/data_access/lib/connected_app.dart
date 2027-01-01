import 'package:flutter/material.dart';
import 'package:orient_core/backend.dart';
import 'package:orient_core/connected_read.dart';
import 'package:orient_core/orient_core.dart';

import 'supabase_gateway.dart';

/// This entry point is deliberately separate from the synthetic application.
/// No successful connection or authentication is implied by initialization.
Future<void> launchConnectedApp({required bool staff}) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    const mode = String.fromEnvironment('ORIENT_BACKEND_MODE');
    if (mode != 'local' && mode != 'remote')
      throw StateError('Explicit local or remote mode required');
    final config = BackendConfig(
      mode: mode == 'local' ? BackendMode.local : BackendMode.remote,
      url: const String.fromEnvironment('SUPABASE_URL'),
      publicKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    );
    final gateway = await initializeBackend(config);
    runApp(ConnectedApp(gateway: gateway, label: config.label, staff: staff));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Backend initialization failed. Verify local configuration and restart. No demo fallback.',
            ),
          ),
        ),
      ),
    );
  }
}

class ConnectedApp extends StatelessWidget {
  const ConnectedApp({
    super.key,
    required this.gateway,
    required this.label,
    required this.staff,
  });
  final SupabaseGateway gateway;
  final String label;
  final bool staff;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Orient Plus Pharmacy',
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF0B8F75),
      useMaterial3: true,
    ),
    home: StreamBuilder<AuthIdentity?>(
      stream: gateway.changes,
      initialData: gateway.currentIdentity,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Scaffold(
            body: Center(
              child: Text('Session unavailable. Restart or sign in again.'),
            ),
          );
        final identity = snapshot.data;
        return identity == null
            ? LoginPage(gateway: gateway, label: label)
            : ConnectedHome(
                key: ValueKey(identity.userId),
                gateway: gateway,
                identity: identity,
                label: label,
                staff: staff,
              );
      },
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.gateway, required this.label});
  final AuthGateway gateway;
  final String label;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final emailField = GlobalKey<FormFieldState<String>>();
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String? message;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool reset) async {
    if (busy) return;
    final valid = reset
        ? emailField.currentState!.validate()
        : form.currentState!.validate();
    if (!valid) {
      setState(() => message = null);
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (reset) {
        await widget.gateway.requestPasswordReset(email.text.trim());
        if (mounted)
          setState(
            () => message = 'If the account exists, check your email for reset instructions.',
          );
      } else {
        final identity = await widget.gateway.signIn(
          email.text.trim(),
          password.text,
        );
        if (identity == null && mounted)
          setState(() => message = 'Session unavailable; verify your account.');
      }
    } catch (_) {
      if (mounted)
        setState(
          () => message = reset
              ? 'Reset request unavailable. Try again later.'
              : 'Sign-in unsuccessful. Check your credentials or connection.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Orient Plus Pharmacy')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.label),
                const SizedBox(height: 20),
                Text(
                  'Sign in',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                TextFormField(
                  key: emailField,
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) =>
                      v == null ||
                          !RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(v.trim())
                      ? 'Enter a valid email'
                      : null,
                ),
                TextFormField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Password required' : null,
                ),
                const SizedBox(height: 16),
                if (message != null) Text(message!),
                if (busy) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: busy ? null : () => submit(false),
                  child: const Text('Sign in'),
                ),
                TextButton(
                  onPressed: busy ? null : () => submit(true),
                  child: const Text('Request password reset'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ConnectedHome extends StatefulWidget {
  const ConnectedHome({
    super.key,
    required this.gateway,
    required this.identity,
    required this.label,
    required this.staff,
  });
  final SupabaseGateway gateway;
  final AuthIdentity identity;
  final String label;
  final bool staff;
  @override
  State<ConnectedHome> createState() => _ConnectedHomeState();
}

class _ConnectedHomeState extends State<ConnectedHome> {
  late Future<List<Map<String, Object?>>> data;
  bool showOrders = false;
  String? inventoryOrg, inventoryBranch;
  @override
  void initState() {
    super.initState();
    data = load();
  }

  Future<List<Map<String, Object?>>> load() async {
    final g = widget.gateway;
    if (widget.staff) {
      if (inventoryOrg != null && inventoryBranch != null) {
        final batches = await ConnectedReadRepository(g)
            .inventory(inventoryOrg!, inventoryBranch!);
        return batches
            .map(
              (batch) => <String, Object?>{
                'name': batch.lot,
                'detail':
                    '${batch.state.name} | quantity ${batch.quantity} | reserved ${batch.reserved} | expiry ${batch.expiry}',
              },
            )
            .toList();
      }
      final memberships = await ConnectedRepository(g)
          .memberships(widget.identity.userId);
      if (memberships.isEmpty) return [];
      final roles = await g.query(
        'user_role_assignments',
        equals: {'user_id': widget.identity.userId, 'active': true},
        offset: 0,
        limit: 100,
      );
      if (roles.isEmpty) return [];
      // Only scope labels, no client-side capability grants; RPCs always re-check RLS.
      return roles
          .where(
            (r) => memberships.any(
              (m) => m['organization_id'] == r['organization_id'],
            ),
          )
          .map(
            (r) => {
              'name': r['role_code'],
              'detail': r['branch_id'] ?? 'Organization scope',
              'organization': r['organization_id'],
              'branch': r['branch_id'],
            },
          )
          .toList();
    }
    final repository = ConnectedReadRepository(g);
    if (showOrders) {
      final orders = await repository.customerOrders(widget.identity.userId);
      return orders
          .map(
            (order) => <String, Object?>{
              'name': 'Order ${order.id}',
              'detail':
                  '${order.state.name} | ${formatPkr(order.totalMinor)} | COD',
            },
          )
          .toList();
    }
    final rows = await repository.retailCatalog();
    return rows
        .map(
          (listing) => <String, Object?>{
            'name': listing.name,
            'detail':
                '${formatPkr(listing.priceMinor)} | ${listing.requiresPrescription ? 'Prescription required' : 'Non-prescription listing'}',
          },
        )
        .toList();
  }

  Future<void> logout() async {
    try {
      await widget.gateway.signOut();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-out failed. Try again.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.staff ? 'Authorized staff scope' : 'Connected catalog',
      ),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: logout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${widget.label} — authenticated session; operations not enabled',
          ),
        ),
        if (widget.staff && inventoryBranch != null)
          TextButton(
            onPressed: () => setState(() {
              inventoryOrg = null;
              inventoryBranch = null;
              data = load();
            }),
            child: const Text('Back to staff scope'),
          ),
        if (!widget.staff)
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Catalog')),
              ButtonSegment(value: true, label: Text('My orders')),
            ],
            selected: {showOrders},
            onSelectionChanged: (selection) => setState(() {
              showOrders = selection.single;
              data = load();
            }),
          ),

        Expanded(
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: data,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError)
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Backend request failed. No synthetic results substituted.',
                      ),
                      TextButton(
                        onPressed: () => setState(() => data = load()),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              final rows = snapshot.data ?? [];
              if (rows.isEmpty)
                return Center(
                  child: Text(
                    widget.staff
                        ? (inventoryBranch == null
                              ? 'No active authorized staff scope.'
                              : 'No accessible inventory batches.')
                        : (showOrders
                              ? 'No customer orders.'
                              : 'No available listings.'),
                  ),
                );
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, i) => ListTile(
                  title: Text('${rows[i]['name']}'),
                  subtitle: Text('${rows[i]['detail']}'),
                  onTap:
                      widget.staff &&
                          inventoryBranch == null &&
                          rows[i]['branch'] is String &&
                          rows[i]['organization'] is String &&
                          {
                            'branch_manager',
                            'inventory_manager',
                          }.contains(rows[i]['name'])
                      ? () => setState(() {
                          inventoryOrg = rows[i]['organization'] as String;
                          inventoryBranch = rows[i]['branch'] as String;
                          data = load();
                        })
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
