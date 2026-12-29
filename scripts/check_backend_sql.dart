import 'dart:io';

void main() {
  final files =
      Directory('supabase/migrations')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.sql'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (files.isEmpty) throw StateError('No migrations');
  final sql = files.map((f) => f.readAsStringSync()).join('\n');
  final tables = RegExp(
    r'create table public\.([a-z_]+)\s*\(',
    caseSensitive: false,
  ).allMatches(sql).map((m) => m.group(1)!).toSet();
  final missing = tables
      .where(
        (t) => !RegExp(
          'alter table public\\.$t enable row level security;',
          caseSensitive: false,
        ).hasMatch(sql),
      )
      .toList();
  if (missing.isNotEmpty) throw StateError('Missing RLS: $missing');
  final functions = RegExp(
    r'create(?: or replace)? function ([\w.]+)\s*\([^;]*?security definer\s+set search_path=\x27\x27\s+as',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(sql).toList();
  final definerCount = RegExp(
    r'security definer',
    caseSensitive: false,
  ).allMatches(sql).length;
  if (functions.length != definerCount)
    throw StateError('Missing controlled definer search path');
  for (final f in files) {
    final body = f.readAsStringSync().trim().toLowerCase();
    if (!body.startsWith('begin;') || !body.endsWith('commit;'))
      throw StateError('Non-transactional migration: ${f.path}');
  }
  print(
    'PASS static SQL structure: ${files.length} migrations, ${tables.length} public tables with declared RLS, $definerCount controlled definer functions. SQL NOT executed.',
  );
}
