"""gh_release.py <tag> <title> <notes.md> <asset>... -- create a GitHub release on MrChamiks/REPAIN at main and upload
the assets (no gh CLI needed); an existing release gets the title and notes too. Authenticates with the credential git already uses for github.com (git credential
fill); the token is never printed. An existing release with that tag is reused (assets of the same name replaced)."""
import json, os, subprocess, sys, urllib.request, urllib.error

REPO = 'MrChamiks/REPAIN'
tag, title, notes_path, assets = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
cred = subprocess.run(['git', 'credential', 'fill'], input='protocol=https\nhost=github.com\n\n',
                      capture_output=True, text=True, check=True).stdout
token = dict(l.split('=', 1) for l in cred.splitlines() if '=' in l).get('password')
if not token: sys.exit('no github.com credential in git')
H = {'Authorization': f'Bearer {token}', 'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'}


def api(method, url, body=None, headers=None, data=None):
    h = dict(H); h.update(headers or {})
    if body is not None: data = json.dumps(body).encode(); h['Content-Type'] = 'application/json'
    req = urllib.request.Request(url, data=data, headers=h, method=method)
    with urllib.request.urlopen(req, timeout=7200) as r:
        t = r.read()
        return json.loads(t) if t else None


try:
    rel = api('GET', f'https://api.github.com/repos/{REPO}/releases/tags/{tag}')
    # an existing release takes the given title and notes too
    rel = api('PATCH', f'https://api.github.com/repos/{REPO}/releases/{rel["id"]}',
              {'name': title, 'body': open(notes_path, encoding='utf-8').read()})
    print('release exists (title and notes updated):', rel['html_url'])
except urllib.error.HTTPError as e:
    if e.code != 404: raise
    rel = api('POST', f'https://api.github.com/repos/{REPO}/releases',
              {'tag_name': tag, 'target_commitish': 'main', 'name': title,
               'body': open(notes_path, encoding='utf-8').read(), 'draft': False, 'prerelease': False})
    print('release created:', rel['html_url'])
have = {a['name']: a for a in rel.get('assets', [])}
up = rel['upload_url'].split('{')[0]
for path in assets:
    name = os.path.basename(path); size = os.path.getsize(path)
    if name in have:
        api('DELETE', f'https://api.github.com/repos/{REPO}/releases/assets/{have[name]["id"]}')
    print(f'uploading {name} ({size / 1e9:.2f} GB)...', flush=True)
    with open(path, 'rb') as f:
        a = api('POST', f'{up}?name={urllib.request.quote(name)}', data=f,
                headers={'Content-Type': 'application/zip', 'Content-Length': str(size)})
    print('  ->', a['browser_download_url'], a['state'], flush=True)
print('done:', rel['html_url'])
