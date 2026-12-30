import json, os, pathlib, urllib.request, urllib.error
key = os.environ.get('REVENUECAT_DEV_KEY','')
def call(method, path, body=None):
    req = urllib.request.Request('https://api.revenuecat.com'+path, method=method,
        data=json.dumps(body).encode() if body else None,
        headers={'Authorization':'Bearer '+key,'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        try: return e.code, json.loads(e.read() or b'{}')
        except Exception: return e.code, {}
# find or create project (paginate)
proj = None; url = '/v2/projects?limit=100'
while url:
    s,d = call('GET', url)
    for p in d.get('items',[]):
        if (p.get('name') or '').lower() == 'rentledger': proj = p
    url = d.get('next_page')
    if url and not url.startswith('/'): url = '/' + url.split('api.revenuecat.com/')[-1]
if not proj:
    s,d = call('POST','/v2/projects',{'name':'rentledger'})
    print('create project', s, d.get('id'), d.get('message',''))
    proj = d
pid = proj['id']; print('project', pid, proj.get('name'))
s,d = call('GET', f'/v2/projects/{pid}/apps?limit=50')
print('apps list', s, [(a.get('id'),a.get('name'),a.get('type')) for a in d.get('items',[])])
apps = {a.get('type'): a for a in d.get('items',[])}
for typ, body in [
  ('play_store', {'name':'rentledger','type':'play_store','play_store':{'package_name':'com.roidnet.rentledger'}}),
  ('app_store', {'name':'rentledger','type':'app_store','app_store':{'bundle_id':'com.roidnet.rentledger'}}),
]:
    if typ not in apps:
        s,d = call('POST', f'/v2/projects/{pid}/apps', body)
        print('create app', typ, s, d.get('id'), d.get('message',''), list(d.keys()))
        if s in (200,201): apps[typ] = d
keys = {}
for typ, a in apps.items():
    aid = a['id']
    for path in [f'/v2/projects/{pid}/apps/{aid}/public_api_keys', f'/v2/projects/{pid}/apps/{aid}/keys', f'/v2/projects/{pid}/api_keys', f'/v2/projects/{pid}/apps/{aid}']:
        s,d = call('GET', path)
        print('keys probe', typ, path.rsplit('/',1)[-1], s, list(d.keys()) if isinstance(d,dict) else type(d))
        items = d.get('items',[]) if isinstance(d,dict) else []
        for it in items:
            print(' key item fields', list(it.keys()), it.get('type'), it.get('environment'))
            v = it.get('key') or it.get('api_key') or it.get('value') or ''
            if v: keys[typ] = v
        if isinstance(d,dict):
            for f in ('api_key','public_api_key','key'):
                if d.get(f): keys[typ] = d[f]
print('keys found', {k: '...'+v[-4:] for k,v in keys.items()})
if keys.get('play_store') and keys.get('app_store'):
    pathlib.Path('lib/core/billing_keys.dart').write_text(
      "// Public RevenueCat SDK keys, pinned by CI from the live project.\n"
      "class BillingKeys {\n"
      f"  static const String android = '{keys['play_store']}';\n"
      f"  static const String ios = '{keys['app_store']}';\n"
      "}\n")
    print('WROTE billing_keys.dart')
