import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

export function parseVersion(pubspec) {
  const matches = [...pubspec.matchAll(/^version:\s*(\d+\.\d+\.\d+)\+([1-9]\d*)\s*$/gm)];
  if (matches.length !== 1) throw Error('Require exactly one numeric Flutter version+build');
  const [, version, buildNumber] = matches[0];
  if (version.split('.').some(n => String(Number(n)) !== n || Number(n) > 65535) ||
      !Number.isSafeInteger(Number(buildNumber)) || Number(buildNumber) > 65535)
    throw Error('Version exceeds supported Windows numeric resource range');
  return {version, buildNumber};
}
export const {version, buildNumber} = parseVersion(fs.readFileSync(
  new URL('../apps/orient_plus_app/pubspec.yaml', import.meta.url), 'utf8'));
export function assertRevision(revision) {
  if (!/^(?:[a-f0-9]{40}|[a-f0-9]{64})$/.test(revision ?? '')) throw Error('Invalid immutable revision');
  return revision;
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  console.log('version=' + version);
  console.log('build_number=' + buildNumber);
}
