/// Phase 8A transport contract. This is not a token verifier or authorization service.
enum IdentityProvider { supabase, firebase }

/// Firebase UIDs are opaque strings, not internal account UUIDs.
class ProviderIdentityKey {
  ProviderIdentityKey({
    required this.provider,
    required this.issuer,
    required this.subject,
  }) {
    if (subject.isEmpty ||
        subject.length > 128 ||
        subject.trim() != subject ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(subject)) {
      throw ArgumentError('Invalid provider subject');
    }
    switch (provider) {
      case IdentityProvider.firebase:
        if (issuer != firebaseIssuer) throw ArgumentError('Unexpected issuer');
      case IdentityProvider.supabase:
        if (issuer != hostedSupabaseIssuer && issuer != localSupabaseIssuer) {
          throw ArgumentError('Unexpected issuer');
        }
        if (!isCanonicalUuid(subject)) {
          throw ArgumentError('Invalid native subject');
        }
    }
  }

  static const firebaseProject = 'orient-plus-pharmacy';
  static const firebaseIssuer =
      'https://securetoken.google.com/$firebaseProject';
  static const hostedSupabaseIssuer =
      'https://feehndzwsyiqycbyzuix.supabase.co/auth/v1';
  static const localSupabaseIssuer = 'http://127.0.0.1:54321/auth/v1';

  final IdentityProvider provider;
  final String issuer;
  final String subject;

  @override
  bool operator ==(Object other) =>
      other is ProviderIdentityKey &&
      provider == other.provider &&
      issuer == other.issuer &&
      subject == other.subject;

  @override
  int get hashCode => Object.hash(provider, issuer, subject);
}

bool isCanonicalUuid(String value) =>
    RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$').hasMatch(value);

/// Response from the trusted identity backend, never inferred from an email,
/// decoded JWT, or Firebase UID. Query permissions separately from the server.
class CanonicalAccount {
  CanonicalAccount({required this.accountId, required this.active}) {
    if (!isCanonicalUuid(accountId)) {
      throw ArgumentError('Invalid account UUID');
    }
  }

  final String accountId;
  final bool active;
}

/// Implementations must use an independently verified provider session.
/// Do not accept arbitrary identity keys as evidence of session ownership.
abstract interface class CanonicalIdentityGateway {
  Future<CanonicalAccount?> resolveCurrentSession();
  Future<void> signOut();
}

/// Missing, inactive or failing identity cannot unlock a workspace.
class CanonicalWorkspaceGate {
  const CanonicalWorkspaceGate(this.gateway);
  final CanonicalIdentityGateway gateway;

  Future<String?> authorizedAccountId() async {
    final account = await gateway.resolveCurrentSession();
    return account != null && account.active ? account.accountId : null;
  }
}
