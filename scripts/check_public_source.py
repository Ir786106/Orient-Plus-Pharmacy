"""Limited, fail-closed source scan; never print matched values. Not a security audit."""
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[1]
patterns = [
    r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    r"gh[pousr]_[A-Za-z0-9]{30,}",
    r"github_pat_[A-Za-z0-9_]{30,}",
    r"sb_secret_[A-Za-z0-9_-]{20,}",
    r"AIza[A-Za-z0-9_-]{35}",
    r"AKIA[A-Z0-9]{16}",
    r"GOCSPX-[A-Za-z0-9_-]+",
    r"eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}",
]
compiled = [re.compile(pattern) for pattern in patterns]
paths = subprocess.check_output(['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'], cwd=root).decode('utf-8').split('\0')
failures = []
count = 0
for name in sorted(set(paths) - {''}):
    file = root / name
    if not file.is_file() or file.is_symlink():
        failures.append(name)
        continue
    if (file.name.startswith('.env') and file.name != '.env.example') or file.suffix.lower() in {'.pem', '.key', '.p12', '.pfx', '.sqlite', '.db', '.docx', '.zip'} or file.name in {'google-services.json', 'GoogleService-Info.plist', 'firebase_options.dart', 'firebase-web.json'} or file.name.startswith('service-account') or name.startswith(('docs/source/', 'ml/datasets/private/')):
        failures.append(name)
        continue
    try:
        text = file.read_text(encoding='utf-8-sig')
    except (UnicodeError, OSError):
        failures.append(name)
        continue
    # Patterns are declarations, not actual credential literals, in this scanner.
    count += 1
    if any(pattern.search(text) for pattern in compiled):
        failures.append(name)
if failures:
    raise SystemExit('Potential protected material (filenames only): ' + ', '.join(failures))
print(f'PASS: limited public-source scan of {count} text files; manual review remains required.')
