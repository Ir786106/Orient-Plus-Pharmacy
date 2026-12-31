import '../packages/core/lib/provider_identity.dart';

class FakeGateway implements CanonicalIdentityGateway {
  CanonicalAccount? account;
  bool failure = false;
  @override
  Future<CanonicalAccount?> resolveCurrentSession() async {
    if (failure) throw StateError('Session verification failed');
    return account;
  }

  @override
  Future<void> signOut() async {
    account = null;
  }
}

Future<void> main() async {
  var checks = 0;
  void check(bool result, String name) {
    if (!result) throw StateError('Failed: $name');
    checks++;
    print('PASS $name');
  }

  void rejects(void Function() operation, String name) {
    var rejected = false;
    try {
      operation();
    } on ArgumentError {
      rejected = true;
    }
    check(rejected, name);
  }

  const uuid = '12345678-1234-1234-1234-123456789abc';
  ProviderIdentityKey firebase(String subject, {String? issuer}) =>
      ProviderIdentityKey(
        provider: IdentityProvider.firebase,
        issuer: issuer ?? ProviderIdentityKey.firebaseIssuer,
        subject: subject,
      );
  ProviderIdentityKey native(String subject, {String? issuer}) =>
      ProviderIdentityKey(
        provider: IdentityProvider.supabase,
        issuer: issuer ?? ProviderIdentityKey.hostedSupabaseIssuer,
        subject: subject,
      );
  check(firebase('OpaqueUID').subject == 'OpaqueUID', 'Opaque Firebase UID');
  check(
    firebase(uuid) != native(uuid),
    'UUID-shaped UID cannot alias native identity',
  );
  check(firebase('ABC') != firebase('abc'), 'Case-sensitive UID');
  check(firebase('same') == firebase('same'), 'Stable identity equality');
  check({firebase('same'), firebase('same')}.length == 1, 'Stable hashing');
  check(
    native(uuid) !=
        native(uuid, issuer: ProviderIdentityKey.localSupabaseIssuer),
    'Local and hosted boundaries differ',
  );
  rejects(
    () => firebase('uid', issuer: 'https://securetoken.google.com/other'),
    'Foreign Firebase project',
  );
  rejects(
    () => firebase('uid', issuer: '${ProviderIdentityKey.firebaseIssuer}/'),
    'Issuer exact match',
  );
  rejects(() => native('opaque'), 'Native subject must be UUID');
  rejects(
    () => native(uuid, issuer: ProviderIdentityKey.firebaseIssuer),
    'Cross-provider issuer denied',
  );
  rejects(() => firebase(''), 'Empty UID denied');
  rejects(() => firebase(' uid'), 'Whitespace UID denied');
  rejects(() => firebase('a\nb'), 'Control character denied');
  rejects(() => firebase(List.filled(129, 'a').join()), 'Oversized UID denied');
  rejects(
    () => CanonicalAccount(accountId: 'firebaseUID', active: true),
    'Canonical response requires UUID',
  );
  final gateway = FakeGateway();
  final gate = CanonicalWorkspaceGate(gateway);
  check(await gate.authorizedAccountId() == null, 'Unmapped session denied');
  gateway.account = CanonicalAccount(accountId: uuid, active: false);
  check(await gate.authorizedAccountId() == null, 'Inactive account denied');
  gateway.account = CanonicalAccount(accountId: uuid, active: true);
  check(await gate.authorizedAccountId() == uuid, 'Verified gateway response');
  await gateway.signOut();
  check(await gate.authorizedAccountId() == null, 'Signed-out gateway denied');
  gateway.failure = true;
  var failedClosed = false;
  try {
    await gate.authorizedAccountId();
  } on StateError {
    failedClosed = true;
  }
  check(failedClosed, 'Backend errors propagate without demo fallback');
  print('$checks/$checks provider identity contract checks passed.');
}
