import 'package:flutter/material.dart';
import 'package:orient_core/backend.dart';
import 'package:orient_data_access/supabase_gateway.dart';

import 'app.dart';
import 'connected.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const mode = String.fromEnvironment(
    'ORIENT_BACKEND_MODE',
    defaultValue: 'mock',
  );
  if (mode == 'mock') {
    runApp(const UnifiedDemoApp());
    return;
  }
  try {
    if (mode != 'local' && mode != 'remote')
      throw StateError('Unknown backend mode');
    final config = BackendConfig(
      mode: mode == 'local' ? BackendMode.local : BackendMode.remote,
      url: const String.fromEnvironment('SUPABASE_URL'),
      publicKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    );
    final gateway = await initializeBackend(config);
    runApp(UnifiedConnectedApp(gateway: gateway, label: config.label));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Backend initialization failed. No demonstration fallback.',
            ),
          ),
        ),
      ),
    );
  }
}
