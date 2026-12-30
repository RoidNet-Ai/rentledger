import json, os, urllib.request, urllib.error
key = os.environ.get('REVENUECAT_DEV_KEY','')
print('dev key present', bool(key), 'len', len(key))
def call(method, path, body=None):
    req = urllib.request.Request('https://api.revenuecat.com'+path, method=method,
        data=json.dumps(body).encode() if body else None,
        headers={'Authorization':'Bearer '+key,'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b'{}')
s,d = call('GET','/v2/projects?limit=100')
print('projects', s)
items = d.get('items',[]) if isinstance(d,dict) else []
for p in items:
    print('project', p.get('id'), p.get('name'))
