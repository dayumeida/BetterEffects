"""Prepare or verify the package list for the fixed BAE 0.2.14 release."""
import argparse
import hashlib
import json
import plistlib
import shutil
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('app', type=Path)
parser.add_argument('--prepare', action='store_true', help='modify a local staging copy before signing')
parser.add_argument('--intel-binaries', type=Path, help='replace the upstream executables during --prepare')
parser.add_argument('--intel', action='store_true', help='verify a packaged x86_64 app')
args = parser.parse_args()
if args.intel and args.prepare or (args.intel_binaries and not args.prepare):
    parser.error('Use --prepare --intel-binaries DIR to package, --intel to check')
is_intel = args.intel or args.intel_binaries is not None
architecture = 'x86_64' if is_intel else 'arm64'

def build_id(item, arch):
    lines = subprocess.check_output(['xcrun', 'dwarfdump', '--uuid', item], text=True).splitlines()
    if len(lines) != 1 or lines[0].split()[2] != '(' + arch + ')':
        raise SystemExit('Unexpected architecture for ' + str(item))
    return 'build ' + lines[0].split()[1].lower().replace('-', '')

root = args.app.resolve()
resources = root / 'Contents/Resources'
descriptor = resources / 'files.json'
info = plistlib.loads((root / 'Contents/Info.plist').read_bytes())
if (root.name, info['CFBundleIdentifier'], info['CFBundleShortVersionString']) != (
        'BAE.app', 'io.github.felixdad.bae', '0.2.14'):
    raise SystemExit('Unexpected BAE release')
if args.prepare and (root.is_relative_to('/Applications') or root.is_relative_to(Path.home()/'Applications')):
    raise SystemExit('Refusing to edit an installed app')
notice = Path(__file__).with_name('DISTRIBUTION-Intel.txt' if is_intel else 'DISTRIBUTION.txt')
manifest = json.loads(descriptor.read_text())
if manifest['official'] != args.prepare:
    raise SystemExit('Expected an upstream package for --prepare, or a repackaged copy for verification')
files = {}
for item in sorted(root.rglob('*')):
    key = item.relative_to(root).as_posix()
    if item.is_symlink():
        raise SystemExit('Unexpected symlink ' + key)
    if not item.is_file() or item == descriptor or key.startswith('Contents/_CodeSignature/'):
        continue
    if not args.prepare and key == 'Contents/CodeResources':
        # Apple adds this ticket after signing. Validate it independently.
        subprocess.run(['xcrun', 'stapler', 'validate', root], check=True)
        continue
    if item.name in ('.DS_Store', '.localized') or item.name.startswith('._'):
        continue
    if key in ('Contents/MacOS/bae', 'Contents/MacOS/bae-aex-runner'):
        files[key] = build_id(item, 'arm64' if args.prepare else architecture)
    else:
        files[key] = hashlib.sha256(item.read_bytes()).hexdigest()[:16]
if files != manifest['files']:
    raise SystemExit('The application contents differ from files.json')
dest = resources / 'DISTRIBUTION.txt'
if args.prepare:
    # BAE consults BAE_LANG first in Follow System mode. The user's explicit
    # language selection still takes precedence. No system settings are changed.
    if 'LSEnvironment' in info:
        raise SystemExit('Unexpected pre-existing launch settings')
    if args.intel_binaries:
        for name in ('bae', 'bae-aex-runner'):
            exe = args.intel_binaries / name
            if not exe.is_file() or exe.is_symlink() or not exe.stat().st_mode & 0o111:
                raise SystemExit('Missing or invalid Intel executable: ' + name)
            key = 'Contents/MacOS/' + name
            files[key] = build_id(exe, 'x86_64')
            shutil.copy2(exe, root / key)
    info['LSEnvironment'] = {'BAE_LANG': 'zh'}
    info['CFBundleLocalizations'] = ['zh-Hans', 'en']
    info['CFBundleDevelopmentRegion'] = 'zh-Hans'
    plist = root / 'Contents/Info.plist'
    plist.write_bytes(plistlib.dumps(info, sort_keys=False))
    files['Contents/Info.plist'] = hashlib.sha256(plist.read_bytes()).hexdigest()[:16]
    shutil.copyfile(notice, dest)
    files[dest.relative_to(root).as_posix()] = hashlib.sha256(notice.read_bytes()).hexdigest()[:16]
    descriptor.write_text(json.dumps({'official': False, 'files': files}, sort_keys=True, separators=(',', ':')))
if info.get('LSEnvironment') != {'BAE_LANG': 'zh'} or info.get('CFBundleDevelopmentRegion') != 'zh-Hans':
    raise SystemExit('Expected Simplified Chinese launch defaults')
if dest.read_bytes() != notice.read_bytes():
    raise SystemExit('Unexpected redistribution notice')
print('Verified', len(files), 'manifest entries,', architecture, 'redistribution notice')
