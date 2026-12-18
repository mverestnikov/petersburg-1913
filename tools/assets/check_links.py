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


def notice(data):
    print("::notice::" + json.dumps(data, ensure_ascii=False).replace("%", "%25")[:8000])

for url, value in result.items():
    if 'models/0e4' in url or 'models/db4' in url:
        notice(value)
for url in ['https://piter3d.ru/zdanija/dom-kompanii-zinger.html']:
    try:
        with urlopen(url, timeout=20) as r:
            raw = r.read(3000000).decode('utf8', errors='replace')
        links = re.findall(r'(?:href="|<loc>)([^"<> ]+)', raw)
        matches = sorted(set(s for s in links if re.search('zinger|singer|kazansk|licen|uslov|download|sketchfab',s,re.I)))
        clean = re.sub(r'<(script|style).*?</\1>', '', raw, flags=re.S | re.I)
        body = ' '.join(html.unescape(re.sub('<[^>]*>', ' ', clean)).split())
        notice([url, matches[:2], body[420:900] if '.xml' not in url else ''])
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

for uid in ['b309d4f8ff4040aba5cfb0b64f30213d', 'f63be236646745ccbaf657ba5e599a79', 'b608d693abd44c02aa6bb32a9b29a497',
            '0e4afd578af748ceb5844c4d12a76b49']:
    try:
        with urlopen(api + 'models/' + uid, timeout=20) as response:
            m = json.load(response)
        notice([m['viewerUrl'], m['user']['displayName'], m['user']['username'],
                m['isDownloadable'], m['faceCount'], m.get('license'), m.get('archives'),
                m.get('description','')[:600]])
    except Exception as error:
        notice([uid, str(error)])
matches = {}
for q in ['Dom Zingera','Zingera','Zinger House','House of Books','Dom Knigi',
          'Nevsky prospect','Nevskiy','SPB','Kazanskiy','Kafedralniy','Sankt Peterburg','Singer Building']:
    try:
        with urlopen(api+'search?'+urlencode(dict(type='models', q=q, downloadable='true', count=24)), timeout=15) as response:
            matches[q] = [[m['name'],m['uid']] for m in json.load(response)['results']
                          if re.search('zing|sing|kaz|sobor|spb|knig|nevsk|петер|зинг|невск|книг',m['name'],re.I)]
    except Exception as error:
        matches[q] = str(error)
result['alternate_names'] = matches
downloads = {}
for uid in ['b608d693abd44c02aa6bb32a9b29a497','f63be236646745ccbaf657ba5e599a79',
            'db4460e67e164cdcb33b0c3ba31c641d']:
    try:
        with urlopen(api + 'models/' + uid + '/download', timeout=20) as response:
            downloads[uid] = list(json.load(response).keys())
    except Exception as error:
        downloads[uid] = str(error)
notice(downloads)
result['anonymous_download'] = downloads
Path('report.json').write_text(json.dumps(result, indent=2, ensure_ascii=False))
