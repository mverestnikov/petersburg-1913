"""Inspect a user-downloaded Sketchfab ZIP. Never publish without reviewing it."""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('archive', type=Path)
args = parser.parse_args()
with args.archive.open('rb') as stream:
    digest = hashlib.file_digest(stream, 'sha256').hexdigest()
dest = Path('build/review') / digest
with ZipFile(args.archive) as archive:
    names = set()
    if sum(f.file_size for f in archive.infolist()) > 2_000_000_000:
        raise ValueError('Unpacked archive exceeds 2 GB')
    for f in archive.infolist():
        path = PurePosixPath(f.filename)
        if path.is_absolute() or '..' in path.parts or '\\' in f.filename or ':' in f.filename:
            raise ValueError(f.filename)
        if path in names or (f.external_attr >> 16) & 0o170000 == 0o120000:
            raise ValueError(f.filename)
        names.add(path)
    if archive.testzip() is not None:
        raise ValueError('CRC check failed')
    dest.mkdir(parents=True, exist_ok=False)
    archive.extractall(dest)
print(dest)
for model in dest.rglob('*'):
    if model.suffix.lower() in {'.gltf', '.glb', '.fbx', '.obj', '.blend'}:
        print(model)
