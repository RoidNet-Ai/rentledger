# Fetch rentledger AdMob app/unit IDs by exact name + platform and pin them
# in code/config. Logs show only last 4 digits. Secrets from env, never printed.
import os, json, urllib.request, urllib.parse, collections, pathlib, re, sys

NAMES = {"rent ledger: landlord records", "rentledger", "rent ledger"}
data = urllib.parse.urlencode({
    "client_id": os.environ["ADMOB_CLIENT_ID"],
    "client_secret": os.environ["ADMOB_CLIENT_SECRET"],
    "refresh_token": os.environ["ADMOB_REFRESH_TOKEN"],
    "grant_type": "refresh_token",
}).encode()
tok = json.load(urllib.request.urlopen("https://oauth2.googleapis.com/token", data=data))["access_token"]

def get(path):
    r = urllib.request.Request("https://admob.googleapis.com" + path,
                               headers={"Authorization": "Bearer " + tok})
    return json.load(urllib.request.urlopen(r))

acc = get("/v1/accounts")["account"][0]["name"]

def listall(kind, key):
    out, page = [], ""
    while True:
        q = "?pageSize=1000" + (("&pageToken=" + urllib.parse.quote(page)) if page else "")
        d = get(f"/v1/{acc}/{kind}{q}")
        out += d.get(key, [])
        page = d.get("nextPageToken", "")
        if not page:
            return out

apps = listall("apps", "apps")
units = listall("adUnits", "adUnits")
byapp = collections.defaultdict(list)
for u in units:
    byapp[u.get("appId")].append(u)

found = {}
for a in apps:
    man = a.get("manualAppInfo") or {}
    name = (a.get("displayName") or man.get("displayName") or "").strip()
    if name.lower() not in NAMES:
        continue
    platform = a.get("platform")
    if platform in found:
        print(f"AMBIGUOUS platform={platform} name={name!r}")
        sys.exit(1)
    found[platform] = a
    print(f"FOUND platform={platform} name={name!r} app_tail=...{a.get('appId','')[-4:]} approval={a.get('appApprovalState')}")

if set(found) != {"ANDROID", "IOS"}:
    print("MISSING", sorted(set(found)))
    sys.exit(1)

fmt_key = {"BANNER": "banner", "INTERSTITIAL": "interstitial", "REWARDED": "rewarded",
           "NATIVE": "native", "APP_OPEN": "appOpen"}
ids = {}
for platform, a in found.items():
    own = byapp.get(a["appId"], [])
    m = {}
    for u in own:
        k = fmt_key.get(u.get("adFormat"))
        if k:
            if k in m:
                print(f"AMBIGUOUS unit platform={platform} format={k}")
                sys.exit(1)
            m[k] = u["adUnitId"]
            print(f"UNIT platform={platform} format={k} tail=...{u['adUnitId'][-4:]}")
    if set(m) != set(fmt_key.values()):
        print(f"UNITS_INCOMPLETE platform={platform} have={sorted(m)}")
        sys.exit(1)
    ids[platform] = {"app": a["appId"], **m}

def dart(platform, key):
    return ids[platform][key]

content = f'''import 'package:flutter/foundation.dart';

/// AdMob ids pinned from the live AdMob records for rentledger (Android and
/// iOS, five units each), fetched by CI by exact name and platform.
/// Release builds serve the real ids; proof builds (ADMOB_PROOF and not
/// release) serve Google test units so formats can be proven on an emulator.
/// No test id is ever in the release path.
class AdConfig {{
  AdConfig._();

  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const String _testPublisher = 'ca-app-pub-3940256099942544';

  static const String _appAndroid = '{dart("ANDROID", "app")}';
  static const String _appIos = '{dart("IOS", "app")}';
  static const String _bannerAndroid = '{dart("ANDROID", "banner")}';
  static const String _bannerIos = '{dart("IOS", "banner")}';
  static const String _interAndroid = '{dart("ANDROID", "interstitial")}';
  static const String _interIos = '{dart("IOS", "interstitial")}';
  static const String _openAndroid = '{dart("ANDROID", "appOpen")}';
  static const String _openIos = '{dart("IOS", "appOpen")}';
  static const String _nativeAndroid = '{dart("ANDROID", "native")}';
  static const String _nativeIos = '{dart("IOS", "native")}';
  static const String _rewardedAndroid = '{dart("ANDROID", "rewarded")}';
  static const String _rewardedIos = '{dart("IOS", "rewarded")}';

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static String _unit(String real, String proofAndroid, String proofIos) {{
    if (proofMode) return _ios ? proofIos : proofAndroid;
    return kReleaseMode ? real : '';
  }}

  static String get appId => _ios ? _appIos : _appAndroid;
  static String get bannerUnitId => _unit(
        _ios ? _bannerIos : _bannerAndroid,
        'ca-app-pub-3940256099942544/6300978111',
        'ca-app-pub-3940256099942544/2934735716',
      );
  static String get interstitialUnitId => _unit(
        _ios ? _interIos : _interAndroid,
        'ca-app-pub-3940256099942544/1033173712',
        'ca-app-pub-3940256099942544/4411468910',
      );
  static String get appOpenUnitId => _unit(
        _ios ? _openIos : _openAndroid,
        'ca-app-pub-3940256099942544/9257395921',
        'ca-app-pub-3940256099942544/5575463023',
      );
  static String get nativeUnitId => _unit(
        _ios ? _nativeIos : _nativeAndroid,
        'ca-app-pub-3940256099942544/2247696110',
        'ca-app-pub-3940256099942544/3986624511',
      );
  static String get rewardedUnitId => _unit(
        _ios ? _rewardedIos : _rewardedAndroid,
        'ca-app-pub-3940256099942544/5224354917',
        'ca-app-pub-3940256099942544/1712485313',
      );

  static final RegExp _shape = RegExp(r'^ca-app-pub-\\d{{16}}[~/]\\d+$');

  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(_testPublisher));

  static bool get isConfigured =>
      proofMode || (kReleaseMode && isUsable(appId));
}}
'''
pathlib.Path("lib/core/ads/ad_config.dart").write_text(content)

# Android manifest placeholder fallback: real app id when CI env is absent.
gradle = pathlib.Path("android/app/build.gradle.kts")
t = gradle.read_text()
t = re.sub(r'val pinnedAdmobAppId = "[^"]*"',
           f'val pinnedAdmobAppId = "{ids["ANDROID"]["app"]}"', t)
if "pinnedAdmobAppId" not in t:
    t = t.replace("val admobAppId: String =",
                  f'val pinnedAdmobAppId = "{ids["ANDROID"]["app"]}"\nval admobAppId: String =')
    t = t.replace('?.takeIf { it.startsWith("ca-app-pub-") && !it.startsWith("ca-app-pub-3940256099942544") }',
                  '?.takeIf { it.startsWith("ca-app-pub-") && !it.startsWith("ca-app-pub-3940256099942544") }\n        ?: pinnedAdmobAppId.takeIf { System.getenv("ALLOW_TEST_ADMOB") != "true" }')
gradle.write_text(t)

# iOS Release xcconfig: real app id. Debug keeps the Google test app id.
rel = pathlib.Path("ios/Flutter/Release.xcconfig")
t = rel.read_text()
t = re.sub(r"ADMOB_APPLICATION_ID=.*", f'ADMOB_APPLICATION_ID={ids["IOS"]["app"]}', t)
rel.write_text(t)
print("PINNED android_app_tail=...%s ios_app_tail=...%s units=5+5" % (ids["ANDROID"]["app"][-4:], ids["IOS"]["app"][-4:]))
