"""Read only public metadata. Never download marketplace files."""
import json
from html.parser import HTMLParser
from pathlib import Path
from urllib.request import urlopen
from urllib.parse import urlencode

class Title(HTMLParser):
    active = False
    title = ''

    def handle_starttag(self, tag, attrs):
        self.active = tag == 'title'

    def handle_data(self, data):
        if self.active:
            self.title += data

    def handle_endtag(self, tag):
        self.active = False

api = 'https://api.sketchfab.com/v3/'
urls = Path('tools/assets/links.txt').read_text().splitlines()
urls += [api + 'models/' + url[-32:] for url in urls if 'sketchfab.com/' in url]
urls += [api + 'search?' + urlencode(dict(type='models', q=q)) for q in
         ['Kazan Cathedral', 'Казанский собор', 'Singer House', 'Дом Зингера']]
result = {}
for url in urls:
    try:
        with urlopen(url, timeout=25) as response:
            data = response.read(4000000)
            if url.startswith(api):
                doc = json.loads(data)
                result[url] = [dict(name=m['name'], url=m['viewerUrl'],
                                    author=m['user']['displayName'],
                                    downloadable=m.get('isDownloadable'),
                                    license=(m.get('license') or {}).get('label'),
                                    faces=m.get('faceCount'),
                                    archives=list((m.get('archives') or {}).keys()))
                               for m in doc.get('results', [doc])]
            else:
                parser = Title()
                parser.feed(data.decode('utf8', errors='replace'))
                result[url] = dict(status=response.status, url=response.url,
                                   title=parser.title.strip()[:160])
    except Exception as error:
        result[url] = dict(error=str(error))
Path('report.json').write_text(json.dumps(result, indent=2, ensure_ascii=False))

# Surface results in the check even when artifact storage is inaccessible.
for url, value in result.items():
    line = json.dumps([url, value], ensure_ascii=True).replace('%', '%25')
    print('::notice::' + line[:12000])

# Inspect the public product descriptions and terms, without copying files.
import re
import html
from urllib.parse import urljoin

def notice(data):
    print("::notice::" + json.dumps(data, ensure_ascii=False).replace("%", "%25").replace("\n", " ")[:9000])

def inspect_page(url):
    try:
        with urlopen(url, timeout=20) as r:
            raw = r.read(3000000).decode('utf8', errors='replace')
        links = [urljoin(url, s) for s in re.findall(r'(?:href=["\']|<loc>)([^"\'<> ]+)', raw)]
        matches = sorted(set(s for s in links if re.search('zinger|singer|kazansk|licen|licen[sz]|litsenz|kontakt|contact|ofer|prav|uslov|sitemap|download|sketchfab',s,re.I)))
        clean = re.sub(r'<(script|style).*?</\1>', '', raw, flags=re.S | re.I)
        body = ' '.join(html.unescape(re.sub('<[^>]*>', ' ', clean)).split())
        notice([url, matches[:30], body[:4800] if '.xml' not in url else ''])
        return matches
    except Exception as e:
        notice([url, str(e)])
        return []

links = inspect_page('https://piter3d.ru/zdanija/kazanskij-sobor-suvenir.html')
links += inspect_page('https://piter3d.ru/sitemap.xml')
for link in sorted(set(links)):
    if link.startswith('https://piter3d.ru/') and re.search('zinger|singer|licen|kontakt|contact|ofert|uslov', link, re.I):
        inspect_page(link)
with urlopen(api + 'models/0e4afd578af748ceb5844c4d12a76b49', timeout=20) as response:
    model = json.load(response)
    notice([model['description'], model['user']['profileUrl']])
