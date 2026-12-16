import concurrent.futures, hashlib, json, pathlib, urllib.request, time
root = pathlib.Path(__file__).parent
sources = json.loads((root / 'sources.json').read_text())
cache = root.parents[1] / 'build' / 'originals'

def fetch(item):
    repo, path, digest = item
    target = cache / path
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and hashlib.sha256(target.read_bytes()).hexdigest() == digest:
        return
    for attempt in range(3):
        try:
            url = f'https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/{path}'
            data = urllib.request.urlopen(url, timeout=60).read()
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(path)
            target.write_bytes(data)
            return
        except OSError:
            if attempt == 2:
                print(path, flush=True)
                raise
            time.sleep(2)

if __name__ == '__main__':
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        list(pool.map(fetch, [(a['repo'], p, h) for a in sources.values()
                              for p, (h, _) in a['files'].items()]))
