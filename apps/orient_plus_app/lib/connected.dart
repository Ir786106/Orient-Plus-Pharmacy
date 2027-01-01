import 'dart:async';

import 'package:flutter/material.dart';
import 'package:orient_core/backend.dart';
import 'package:orient_core/connected_read.dart';
import 'package:orient_core/workspaces.dart';
import 'package:orient_data_access/connected_app.dart';
import 'package:orient_data_access/supabase_gateway.dart';
import 'package:orient_design_system/orient_design_system.dart';

import 'premium_auth.dart';

class UnifiedConnectedApp extends StatelessWidget {
  const UnifiedConnectedApp({
    super.key,
    required this.gateway,
    required this.label,
  });
  final SupabaseGateway gateway;
  final String label;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Orient Plus Pharmacy',
    theme: OrientTheme.build(Brightness.light),
    darkTheme: OrientTheme.build(Brightness.dark),
    home: StreamBuilder<AuthIdentity?>(
      stream: gateway.changes,
      initialData: gateway.currentIdentity,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Scaffold(
            body: Center(
              child: Text('Session unavailable. Restart and sign in again.'),
            ),
          );
        final identity = snapshot.data;
        if (identity == null)
          return ConnectedEntry(gateway: gateway, label: label);
        return AuthorizedWorkspace(
          key: ValueKey(identity.userId),
          gateway: gateway,
          identity: identity,
          label: label,
        );
      },
    ),
  );
}

class ConnectedEntry extends StatefulWidget {
  const ConnectedEntry({super.key, required this.gateway, required this.label});
  final AuthGateway gateway;
  final String label;
  @override
  State<ConnectedEntry> createState() => _ConnectedEntryState();
}

class _ConnectedEntryState extends State<ConnectedEntry> {
  bool welcome = false;
  @override
  Widget build(BuildContext context) {
    if (!welcome) {
      return PremiumAuthPage(
        gateway: widget.gateway,
        label: widget.label,
        onBack: () => setState(() => welcome = true),
      );
    }
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const OrientBrand(),
                const SizedBox(height: 24),
                const Text(
                  'Connected access requires an authorized account. No demo fallback.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => setState(() => welcome = false),
                  child: const Text('Return to sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthorizedWorkspace extends StatefulWidget {
  const AuthorizedWorkspace({
    super.key,
    required this.gateway,
    required this.identity,
    required this.label,
  });
  final SupabaseGateway gateway;
  final AuthIdentity identity;
  final String label;
  @override
  State<AuthorizedWorkspace> createState() => _AuthorizedWorkspaceState();
}

class _AuthorizedWorkspaceState extends State<AuthorizedWorkspace> {
  late Future<List<WorkspaceScope>> scopes;
  WorkspaceScope? selected;
  Timer? timer;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    scopes = load();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  Future<List<WorkspaceScope>> load() async {
    if (widget.gateway.currentIdentity?.userId != widget.identity.userId)
      throw StateError('Session expired');
    final result = await WorkspaceRepository(widget.gateway)
        .resolve(widget.identity);
    if (widget.gateway.currentIdentity?.userId != widget.identity.userId)
      throw StateError('Session changed');
    return result;
  }

  void refresh() {
    if (mounted)
      setState(() {
        generation++;
        scopes = load();
      });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> signOut() async {
    try {
      await widget.gateway.signOut();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign out failed. Retry.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<WorkspaceScope>>(
    future: scopes,
    builder: (context, snapshot) {
      final available =
          snapshot.connectionState == ConnectionState.done && !snapshot.hasError
          ? snapshot.data ?? const <WorkspaceScope>[]
          : const <WorkspaceScope>[];
      final current = available.length == 1
          ? available.single
          : selected != null && hasWorkspace(available, selected!)
          ? selected
          : null;
      if (current?.role == WorkspaceRole.customer) {
        return ConnectedHome(
          key: ValueKey('retail-$generation'),
          gateway: widget.gateway,
          identity: widget.identity,
          label: widget.label,
          staff: false,
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(current?.role.label ?? 'Authorized workspaces'),
          actions: [
            IconButton(
              tooltip: 'Refresh authorization',
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: signOut,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : snapshot.hasError || available.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Access denied or authorization unavailable. No demo fallback.',
                    ),
                    TextButton(onPressed: refresh, child: const Text('Retry')),
                  ],
                ),
              )
            : current == null
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text('Choose an assigned workspace.'),
                  for (final scope in available)
                    ListTile(
                      title: Text(scope.role.label),
                      subtitle: Text(
                        scope.branch ?? scope.organization ?? 'Retail',
                      ),
                      onTap: () => setState(() {
                        selected = scope;
                        generation++;
                      }),
                    ),
                ],
              )
            : Column(
                children: [
                  if (available.length > 1)
                    TextButton(
                      onPressed: () => setState(() {
                        selected = null;
                        generation++;
                      }),
                      child: const Text('Switch authorized workspace'),
                    ),
                  Expanded(
                    child: ConnectedStaffRead(
                      key: ValueKey('${current.key}-$generation'),
                      gateway: widget.gateway,
                      scope: current,
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class ConnectedStaffRead extends StatefulWidget {
  const ConnectedStaffRead({
    super.key,
    required this.gateway,
    required this.scope,
  });
  final SupabaseGateway gateway;
  final WorkspaceScope scope;
  @override
  State<ConnectedStaffRead> createState() => _ConnectedStaffReadState();
}

class _ConnectedStaffReadState extends State<ConnectedStaffRead> {
  late final Future<List<BranchBatch>>? inventory =
      widget.scope.role == WorkspaceRole.inventoryManager &&
          widget.scope.branch != null
      ? ConnectedReadRepository(widget.gateway)
            .inventory(widget.scope.organization!, widget.scope.branch!)
      : null;
  @override
  Widget build(BuildContext context) => OrientPage(
    title: widget.scope.role.label,
    subtitle: 'Authenticated scope | read-only integration',
    children: [
      Text('Organization: ${widget.scope.organization}'),
      Text('Branch: ${widget.scope.branch ?? 'Organization scope'}'),
      if (inventory == null)
        const OrientEmpty(
          label: 'Business operations are not enabled in this connected workspace. Clinical verification always requires server-verified qualification.',
        )
      else
        FutureBuilder<List<BranchBatch>>(
          future: inventory,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done)
              return const LinearProgressIndicator();
            if (snapshot.hasError)
              return const OrientEmpty(
                label: 'Inventory request denied or unavailable.',
              );
            final rows = snapshot.data ?? [];
            if (rows.isEmpty)
              return const OrientEmpty(label: 'No inventory records.');
            return Column(
              children: [
                for (final batch in rows)
                  ListTile(
                    title: Text(batch.lot),
                    subtitle: Text(
                      'Quantity ${batch.quantity} | reserved ${batch.reserved} | ${batch.state.name}',
                    ),
                  ),
              ],
            );
          },
        ),
    ],
  );
}
