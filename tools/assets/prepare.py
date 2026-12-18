from download import cache, sources
from pathlib import Path
from PIL import Image
import json, shutil

library = Path('game/assets/library')
audit = json.loads(Path('build/audit.json').read_text())
records = []
for name, info in sorted(sources.items()):
    model = name in audit
    category = 'materials'
    if model:
        category = ('vegetation' if name.startswith('shrub') else
                    'architecture' if 'gate' in name or 'facade' in name else
                    'street-furniture' if 'street' in name or 'bench' in name else 'shop')
    folder = library / category / name
    folder.mkdir(parents=True, exist_ok=True)
    sizes = set()
    for path in info['files']:
        original = cache / path
        dest = folder / original.relative_to(cache / name / '1k')
        dest.parent.mkdir(exist_ok=True)
        if original.suffix in ['.jpg', '.png']:
            with Image.open(original) as im:
                im.load()
                limit = 1024 if category in ['materials','architecture'] else 512
                im.thumbnail((limit, limit), Image.Resampling.LANCZOS)
                sizes.add(im.size)
                if limit == 512:
                    im.save(dest, quality=91)
                    continue
        shutil.copyfile(original, dest)
    if model:
        asset = next(folder.glob('*.gltf'))
    else:
        asset = folder / (name + '.tres')
        maps = ['diff','nor_gl','arm']
        refs = ''.join(f'[ext_resource type="Texture2D" path="res://{folder.relative_to("game")}/{name}_{m}_1k.jpg" id="{m}"]\n' for m in maps)
        asset.write_text('[gd_resource type="ORMMaterial3D" format=3]\n\n'+refs+"""
[resource]
albedo_texture = ExtResource("diff")
normal_enabled = true
normal_texture = ExtResource("nor_gl")
orm_texture = ExtResource("arm")
""")
    records.append(dict(name=name, category=category, source='https://polyhaven.com/a/'+name,
        author=info['author'], publisher='Poly Haven', license='CC0-1.0', price=0,
        period='1913 compatible detail, undated', download='sha256 verified', preparation='glTF' if model else 'ORMMaterial3D',
        **audit.get(name,dict(triangles=None)), texture_pixels=sorted(sizes),
        bytes=sum((folder / (cache/p).relative_to(cache/name/'1k')).stat().st_size for p in info['files']) + (0 if model else asset.stat().st_size),
        path=str(asset), preview='docs/asset-library/'+name+'.jpg', godot='pending'))
records.extend(json.loads(Path('tools/assets/landmarks.json').read_text()))
Path('docs/asset-library/manifest.json').write_text(json.dumps(records,indent=2)+'\n')
(library/'catalog.gd').write_text('extends RefCounted\n\nconst PATHS: Array[String] = [\n'+''.join('\t"res://'+r['path'][5:]+'",\n' for r in records)+']\n')
