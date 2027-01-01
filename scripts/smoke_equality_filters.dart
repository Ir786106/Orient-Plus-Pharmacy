import '../packages/core/lib/backend.dart';

void main() {
  var count = 0;
  void check(bool value) {
    if (!value) throw StateError('Equality filter check failed');
    count++;
  }

  void rejects(void Function() action) {
    try {
      action();
    } on ArgumentError {
      count++;
      return;
    } on UnsupportedError {
      count++;
      return;
    }
    throw StateError('Expected equality filter rejection');
  }

  final original = <String, Object?>{
    'organization_id': 'synthetic',
    'active': true,
  };
  final result = validatedEqualityFilters(original);
  check(result['organization_id'] == 'synthetic' && result['active'] == true);
  original['organization_id'] = 'changed';
  check(result['organization_id'] == 'synthetic');
  rejects(() => result['organization_id'] = 'mutated');
  rejects(() => validatedEqualityFilters({'branch_id': null}));
  rejects(() => validatedEqualityFilters({'': 'synthetic'}));
  print('PASS: $count equality filter contract checks');
}
