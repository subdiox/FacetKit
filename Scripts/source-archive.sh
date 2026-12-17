#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
python3 - <<'PY'
from pathlib import Path
import zipfile
files = [Path(p) for p in ['.gitignore','Package.swift','README.md','LICENSE','THIRD_PARTY_NOTICES.md',
    'Sample/README.md','Sample/project.yml','Sample/FacetSample.xcodeproj/project.pbxproj']]
for folder in ['Sample/App','Sources','Tests','Scripts','Benchmarks','Documentation']:
    for p in sorted(Path(folder).rglob('*')):
        if p.is_symlink():
            raise ValueError(p)
        if not p.is_file():
            continue
        if p.suffix not in {'.swift','.mm','.h','.md','.sh','.py'}:
            raise ValueError(p)
        if ('/' + 'Users/') in p.read_text() or p.name.startswith('Live2DCubism'):
            raise ValueError(p)
        files.append(p)
catalog = Path('Sample/Assets.xcassets')
icons = catalog / 'AppIcon.appiconset'
images = [Path('Media') / f'{name}.png' for name in ('FacetKit', 'macOS', 'iPhone', 'iPad')]
images.append(icons / 'iOS.png')
images.extend(icons / f'Mac-{px}.png' for px in (16, 32, 64, 128, 256, 512, 1024))
files.extend([catalog / 'Contents.json', icons / 'Contents.json', *images])
with zipfile.ZipFile('.build/FacetKit-source.zip','w',zipfile.ZIP_DEFLATED) as archive:
    for p in files:
        if p.is_symlink() or any(parent.is_symlink() for parent in p.parents):
            raise ValueError(p)
        if p in images:
            with p.open('rb') as image:
                if image.read(8) != bytes.fromhex('89504e470d0a1a0a'):
                    raise ValueError(p)
        elif ('/' + 'Users/') in p.read_text():
            raise ValueError(p)
        archive.write(p,Path('FacetKit')/p)
print('Source archive checked:',len(files),'files')
PY
