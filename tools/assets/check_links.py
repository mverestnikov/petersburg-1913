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

# Public download search. Only report metadata.
import re
import html
from urllib.parse import urljoin

def notice(data):
    print("::notice::" + json.dumps(data, ensure_ascii=False).replace("%", "%25")[:8000])

for url, value in result.items():
    if 'models/0e4' in url or 'models/db4' in url:
        notice(value)
for url in ['https://piter3d.ru/zdanija/kazanskij-sobor-suvenir.html','https://piter3d.ru/sitemap.xml']:
    try:
        with urlopen(url, timeout=20) as r:
            raw = r.read(3000000).decode('utf8', errors='replace')
        links = re.findall(r'(?:href="|<loc>)([^"<> ]+)', raw)
        matches = sorted(set(s for s in links if re.search('zinger|singer|kazansk|licen|uslov|download|sketchfab',s,re.I)))
        clean = re.sub(r'<(script|style).*?</\1>', '', raw, flags=re.S | re.I)
        body = ' '.join(html.unescape(re.sub('<[^>]*>', ' ', clean)).split())
        notice([url, matches[:20], body[:3500] if '.xml' not in url else ''])
    except Exception as e:
        notice([url, str(e)])

for query in ['St Petersburg','Saint Petersburg','Kazan Cathedral','Zinger','Singer House','Казанский','Зингер','Kazansky']:
    url = api + 'search?' + urlencode(dict(type='models', q=query, downloadable='true', count=24))
    try:
        with urlopen(url, timeout=20) as response:
            result[query] = [[m['name'],m['viewerUrl'],(m.get('license') or {}).get('label')]
                             for m in json.load(response)['results']]
    except Exception as e:
        result[query] = str(e)
notice({q: v if isinstance(v,str) else [m for m in v if re.search('cathedral|kazan|singer|zinger|собор|казан|зингер|nevsky|невск',m[0],re.I)]
        for q,v in result.items() if not q.startswith('https')})
Path('report.json').write_text(json.dumps(result, indent=2, ensure_ascii=False))
