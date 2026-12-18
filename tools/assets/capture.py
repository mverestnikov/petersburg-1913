import json, pathlib, subprocess
from PIL import Image

manifest = pathlib.Path('docs/asset-library/manifest.json')
entries = json.loads(manifest.read_text())
result = subprocess.run(['godot', '--audio-driver', 'Dummy', '--path', 'game',
                         'res://assets/library/asset_showcase.tscn', '--quit-after', '150',
                         '--', '--capture'], check=True, text=True, stdout=subprocess.PIPE,
                        stderr=subprocess.STDOUT, timeout=240)
print(result.stdout)
assert 'ERROR:' not in result.stdout
for entry in entries:
    assert 'CAPTURE ' + entry['name'] in result.stdout.splitlines()
    with Image.open(entry['preview']) as image:
        assert image.size == (800, 450)
        image.verify()
    entry['godot'] = '4.7.2 Compatibility: loaded and rendered'
manifest.write_text(json.dumps(entries, indent=2)+'\n')
