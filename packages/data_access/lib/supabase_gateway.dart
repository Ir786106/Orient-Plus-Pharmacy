import 'package:orient_core/backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Call once from an explicitly connected application composition root.
/// Initialization is not a successful auth or database connection test.
Future<SupabaseGateway> initializeBackend(BackendConfig config) async {
  if (config.mode == BackendMode.mock) {
    throw StateError('Mock mode must use a separate composition root');
  }
  await Supabase.initialize(
    url: config.url.toString(),
    publishableKey: config.publicKey!,
  );
  return SupabaseGateway(Supabase.instance.client);
}

class SupabaseGateway implements AuthGateway, BackendGateway {
  SupabaseGateway(this._client);
  final SupabaseClient _client;

  @override
  AuthIdentity? get currentIdentity {
    final session = _client.auth.currentSession;
    return session == null || session.isExpired
        ? null
        : AuthIdentity(session.user.id);
  }

  @override
  Stream<AuthIdentity?> get changes =>
      _client.auth.onAuthStateChange.map((event) => currentIdentity);
  @override
  Future<AuthIdentity?> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    return currentIdentity;
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  @override
  Future<Object?> rpc(String function, Map<String, Object?> parameters) async {
    if (currentIdentity == null) throw StateError('Authentication required');
    return await _client.rpc(function, params: parameters);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    required Map<String, Object?> equals,
    required int offset,
    required int limit,
  }) async {
    if (currentIdentity == null) throw StateError('Authentication required');
    if (offset < 0 || limit < 1 || limit > 100)
      throw ArgumentError('Invalid paging');
    final data = await _client
        .from(table)
        .select()
        .match(validatedEqualityFilters(equals))
        .range(offset, offset + limit - 1);
    return data
        .map((row) => Map<String, Object?>.of(row))
        .toList(growable: false);
  }
}
