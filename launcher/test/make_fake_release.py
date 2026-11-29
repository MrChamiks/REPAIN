"""make_fake_release.py <serve dir> <tag> [base url=http://127.0.0.1:8765] -- writes <serve dir>/latest.json, a
GitHub-like "releases/latest" answer whose two assets point at the zips in <serve dir> (sizes taken from the files).
Serve the folder with  python -m http.server 8765 --bind 127.0.0.1 --directory <serve dir>  and start the launcher
with REPAIN_UPDATE_URL=http://127.0.0.1:8765/latest.json to test the whole update flow locally."""
import json, os, sys

serve, tag = sys.argv[1], sys.argv[2]
base = (sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8765').rstrip('/')
assets = []
for name in ('REPAIN-760-1-programme.zip', 'REPAIN-760-2-update.zip'):
    path = os.path.join(serve, name)
    if os.path.isfile(path):
        assets.append({'name': name, 'size': os.path.getsize(path), 'state': 'uploaded',
                       'content_type': 'application/zip', 'uploader': {'login': 'test', 'id': 1},
                       'browser_download_url': f'{base}/{name}'})
rel = {'tag_name': tag, 'name': f'REPAIN {tag} (local test)', 'html_url': f'{base}/notes.html',
       'body': 'Local test release.\r\n- "quotes", \\ backslashes and é \U0001F600 unicode to exercise the parser',
       'draft': False, 'prerelease': False, 'assets': assets}
with open(os.path.join(serve, 'latest.json'), 'w', encoding='utf-8') as f:
    json.dump(rel, f, indent=2)
print(json.dumps({a['name']: a['size'] for a in assets}))
