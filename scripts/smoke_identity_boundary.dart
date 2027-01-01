import 'dart:io';

// Phase 8A identity-migration inventory. This is a lexical regression gate,
// not a SQL parser or proof of runtime authorization. Migration history stays
// immutable. Review and update this inventory in the same checkpoint as any
// corrective identity migration.
//
// Do NOT enable Firebase Third-Party Auth while existing policies and RPCs
// depend on auth.uid(): Firebase subjects may be non-UUID or UUID-shaped.
// A UUID-shaped external subject is not proof of ownership of a profile.
// Future authorization must resolve verified issuer + subject to an internal
// account ID, reject unmapped/revoked identities, and test all direct and
// indirect authorization paths (including Storage). Do not merge by email.

const expected = <String, List<int>>{
  '20261229000100_identity.sql': [9, 0, 2],
  '20261229000200_inventory.sql': [5, 0, 0],
  '20261229000300_transfers.sql': [7, 0, 0],
  '20261229000400_orders.sql': [10, 0, 0],
  '20261229000500_administration_clinical.sql': [9, 0, 0],
  '20261229000600_procurement_pos.sql': [6, 0, 0],
  '20261229000700_security_integrity.sql': [2, 0, 0],
  '20261231000800_provider_identity_registry.sql': [0, 0, 0],
  '20270101000900_canonical_native_lineage.sql': [0, 0, 2],
};

final patterns = [
  RegExp(r'\bauth\s*\.\s*uid\s*\(', caseSensitive: false),
  RegExp(r'\bauth\s*\.\s*jwt\s*\(', caseSensitive: false),
  RegExp(r'\bauth\s*\.\s*users\b', caseSensitive: false),
];

List<int> inventory(String sql) =>
    patterns.map((pattern) => pattern.allMatches(sql).length).toList();

void main() {
  var checks = 0;
  void check(bool passed, String label) {
    if (!passed) throw StateError('Identity inventory changed: $label');
    checks++;
  }

  check(
    inventory('AUTH . UID (); auth.jwt(); auth.users;').join(',') == '1,1,1',
    'case and whitespace detection',
  );
  final files = Directory('supabase/migrations')
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.sql'))
      .map((file) => file.uri.pathSegments.last)
      .toList();
  files.sort();
  final reviewed = expected.keys.toList()..sort();
  check(files.join(',') == reviewed.join(','), 'migration file inventory');

  var uidTotal = 0;
  for (final name in reviewed) {
    final sql = File('supabase/migrations/$name').readAsStringSync();
    final actual = inventory(sql);
    final baseline = expected[name]!;
    for (var i = 0; i < patterns.length; i++) {
      check(actual[i] == baseline[i], '$name pattern $i');
    }
    uidTotal += actual.first;
    print('$name: uid=${actual[0]}, jwt=${actual[1]}, users=${actual[2]}');
  }
  check(uidTotal == 48, 'legacy direct UUID identity references');
  print('PASS identity inventory: $checks checks; external auth NOT enabled.');
}
