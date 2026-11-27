import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'server.dart' show cloudVersion;
import 'stats.dart';
import 'store.dart';

/// The cloud admin (docs/10-cloud.md "Admin"): admin.rieki.app, its own
/// port, never reachable through cloud.rieki.app. Login: password + 6-digit
/// code from an authenticator app. Shows counts and routing data only — the
/// cloud cannot read any business's book. Pages carry no scripts.

// ---------------------------------------------------------------------------
// Login: PBKDF2 password + TOTP (RFC 6238), sessions, slowing wrong tries.
// ---------------------------------------------------------------------------

final _rnd = Random.secure();
Uint8List _random(int n) => Uint8List.fromList(List.generate(n, (_) => _rnd.nextInt(256)));

const _b32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

String base32(List<int> bytes) {
  var bits = 0, value = 0;
  final out = StringBuffer();
  for (final b in bytes) {
    value = (value << 8) | b;
    bits += 8;
    while (bits >= 5) {
      out.write(_b32[(value >> (bits - 5)) & 31]);
      bits -= 5;
    }
  }
  if (bits > 0) out.write(_b32[(value << (5 - bits)) & 31]);
  return out.toString();
}

Uint8List unbase32(String s) {
  var bits = 0, value = 0;
  final out = <int>[];
  for (final c in s.toUpperCase().replaceAll(RegExp(r'[\s=]'), '').split('')) {
    final v = _b32.indexOf(c);
    if (v < 0) throw const FormatException('not base32');
    value = (value << 5) | v;
    bits += 5;
    if (bits >= 8) {
      out.add((value >> (bits - 8)) & 255);
      bits -= 8;
    }
  }
  return Uint8List.fromList(out);
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var d = 0;
  for (var i = 0; i < a.length; i++) {
    d |= a[i] ^ b[i];
  }
  return d == 0;
}

class AdminAuth {
  /// `pbkdf2-sha256$<iterations>$<salt b64>$<hash b64>`.
  final String passwordHash;
  final Uint8List totpSecret;
  final DateTime Function() now;
  AdminAuth(this.passwordHash, this.totpSecret, {DateTime Function()? now}) : now = now ?? DateTime.now;

  static const sessionFor = Duration(hours: 12);
  final _sessions = <String, (DateTime, String)>{}; // token → (expires, form token)
  final _fails = <String, List<DateTime>>{};
  int _lastCounter = -1;

  static String hashPassword(String password, {int iterations = 210000}) {
    final salt = _random(16);
    return 'pbkdf2-sha256\$$iterations\$${base64.encode(salt)}\$${base64.encode(_pbkdf2(password, salt, iterations))}';
  }

  static Uint8List _pbkdf2(String password, Uint8List salt, int iterations) =>
      (PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))..init(Pbkdf2Parameters(salt, iterations, 32)))
          .process(Uint8List.fromList(utf8.encode(password)));

  bool checkPassword(String password) {
    final p = passwordHash.split('\$');
    if (p.length != 4 || p[0] != 'pbkdf2-sha256') return false;
    return _same(_pbkdf2(password, base64.decode(p[2]), int.parse(p[1])), base64.decode(p[3]));
  }

  static String totp(Uint8List secret, int counter) {
    final msg = Uint8List(8);
    var c = counter;
    for (var i = 7; i >= 0; i--) {
      msg[i] = c & 0xff;
      c >>= 8;
    }
    final d = (HMac(SHA1Digest(), 64)..init(KeyParameter(secret))).process(msg);
    final o = d[d.length - 1] & 0xf;
    final bin = ((d[o] & 0x7f) << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3];
    return (bin % 1000000).toString().padLeft(6, '0');
  }

  /// The code now, or one step either side (phone clocks drift); each code
  /// works once.
  bool checkCode(String code) {
    final c = code.replaceAll(' ', '');
    final t = now().millisecondsSinceEpoch ~/ 30000;
    for (final step in [t - 1, t, t + 1]) {
      if (step > _lastCounter && _same(utf8.encode(totp(totpSecret, step)), utf8.encode(c))) {
        _lastCounter = step;
        return true;
      }
    }
    return false;
  }

  /// Too many wrong tries: from this address (5 in 15 min) or from anywhere
  /// (30 in an hour).
  bool blocked(String ip) {
    final t = now();
    _fails.forEach((_, l) => l.removeWhere((x) => t.difference(x) > const Duration(hours: 1)));
    final mine = (_fails[ip] ?? const []).where((x) => t.difference(x) < const Duration(minutes: 15)).length;
    final all = _fails.values.fold(0, (a, l) => a + l.length);
    return mine >= 5 || all >= 30;
  }

  void failed(String ip) => (_fails[ip] ??= []).add(now());

  String startSession() {
    final token = base64Url.encode(_random(32));
    _sessions[token] = (now().add(sessionFor), base64Url.encode(_random(18)));
    return token;
  }

  /// The form token of a live session, or null.
  String? session(String? token) {
    if (token == null) return null;
    final s = _sessions[token];
    if (s == null) return null;
    if (now().isAfter(s.$1)) {
      _sessions.remove(token);
      return null;
    }
    return s.$2;
  }

  void endSession(String? token) => _sessions.remove(token);
}

// ---------------------------------------------------------------------------
// Pages
// ---------------------------------------------------------------------------

String esc(Object? v) => '${v ?? ''}'
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// India time, with how long ago.
String when(DateTime? t, {DateTime? now}) {
  if (t == null) return '—';
  final i = t.toUtc().add(const Duration(hours: 5, minutes: 30));
  final d = (now ?? DateTime.now()).difference(t);
  final ago = d.inMinutes < 1
      ? 'just now'
      : d.inMinutes < 60
      ? '${d.inMinutes} min ago'
      : d.inHours < 48
      ? '${d.inHours} h ago'
      : '${d.inDays} days ago';
  return '${i.day} ${_months[i.month - 1]} ${i.hour.toString().padLeft(2, '0')}:${i.minute.toString().padLeft(2, '0')} ($ago)';
}

String size(int? b) => b == null
    ? '—'
    : b < 1024
    ? '$b B'
    : b < 1024 * 1024
    ? '${(b / 1024).toStringAsFixed(1)} KB'
    : b < 1024 * 1024 * 1024
    ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB'
    : '${(b / 1024 / 1024 / 1024).toStringAsFixed(2)} GB';

/// Why a business needs a look (empty: fine).
List<String> attention(AdminBusiness b, DateTime now) => [
  if (b.suspended) 'paused',
  if (b.mainSeen == null || now.difference(b.mainSeen!) > const Duration(hours: 24)) 'main device silent over 24 h',
  if (b.oldestWaiting != null && now.difference(b.oldestWaiting!) > const Duration(hours: 1)) 'entries waiting over 1 h',
];

const _css = '''
:root{--bg:#f6f7f9;--card:#fff;--text:#1b1f24;--muted:#5b6470;--line:#e3e6ea;--accent:#0b6bcb;--bad:#c62828;--ok:#2e7d32;--warn:#a15c00}
@media (prefers-color-scheme:dark){:root{--bg:#111418;--card:#1a1f25;--text:#e6e9ed;--muted:#9aa4b0;--line:#2a3139;--accent:#5aa9f5;--bad:#ef6b6b;--ok:#69c06e;--warn:#e0a040}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.5 system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
header{display:flex;flex-wrap:wrap;gap:12px;align-items:center;padding:12px 16px;border-bottom:1px solid var(--line);background:var(--card)}
a{color:var(--accent)}a:visited{color:var(--accent)}header b{margin-right:auto}header a{text-decoration:none}main{max-width:1100px;margin:0 auto;padding:16px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px}
.card{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px;margin-bottom:12px}
.card h3{margin:0 0 6px;font-size:13px;color:var(--muted);font-weight:600;text-transform:uppercase;letter-spacing:.04em}
.big{font-size:22px;font-weight:650}.muted{color:var(--muted)}.ok{color:var(--ok)}.bad{color:var(--bad)}.warn{color:var(--warn)}
table{width:100%;border-collapse:collapse;font-size:14px}th,td{text-align:left;padding:7px 6px;border-bottom:1px solid var(--line);vertical-align:top}
th{color:var(--muted);font-weight:600}.scroll{overflow-x:auto}code{font-size:13px}
input,button{font:inherit;padding:8px 10px;border:1px solid var(--line);border-radius:8px;background:var(--card);color:var(--text)}
button{cursor:pointer}button.primary{background:var(--accent);border-color:var(--accent);color:#fff}button.danger{border-color:var(--bad);color:var(--bad)}
form.inline{display:inline}.tag{display:inline-block;padding:1px 8px;border-radius:999px;font-size:12px;border:1px solid currentColor;margin:1px 4px 1px 0}
.login{max-width:360px;margin:12vh auto}.login input{width:100%;margin:6px 0 12px}
''';

String _page(String title, String body, {String? form}) => '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow"><title>${esc(title)} · Rieki Cloud admin</title><style>$_css</style></head><body>
${form == null ? '' : '''<header><b>Rieki Cloud admin</b><a href="/">Overview</a><a href="/businesses">Businesses</a>
<form class="inline" method="post" action="/logout"><input type="hidden" name="form" value="${esc(form)}"><button>Log out</button></form></header>'''}
<main>$body</main></body></html>''';

/// admin.rieki.app before a login is set.
const notSetUpPage = '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
    '<meta name="robots" content="noindex"><title>Rieki Cloud admin</title></head><body style="font:16px system-ui,sans-serif;max-width:520px;margin:15vh auto;padding:0 16px">'
    '<h2>Rieki Cloud admin</h2><p>The admin login is not set up yet.</p><p>On the main PC, in a terminal: <code>tool/cloud_admin_setup.sh</code></p></body></html>';

class AdminSite {
  final CloudStore store;
  final AdminAuth auth;
  final ServerStats stats;
  final Directory? dataDir;
  AdminSite(this.store, this.auth, this.stats, {this.dataDir});

  static const _cookie = 'rieki_admin';
  static final _id = RegExp(r'^[A-Za-z0-9_-]{6,64}$');

  static Response _html(String html, {int status = 200, Map<String, String> headers = const {}}) => Response(
    status,
    body: html,
    headers: {
      'content-type': 'text/html; charset=utf-8',
      'cache-control': 'no-store',
      'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
      'x-frame-options': 'DENY',
      'referrer-policy': 'no-referrer',
      'x-content-type-options': 'nosniff',
      'x-robots-tag': 'noindex, nofollow',
      ...headers,
    },
  );

  static Response _to(String where, {Map<String, String> headers = const {}}) =>
      Response(303, headers: {'location': where, 'cache-control': 'no-store', ...headers});

  static String? _token(Request r) {
    for (final c in (r.headers['cookie'] ?? '').split(';')) {
      final c2 = c.trim();
      final i = c2.indexOf('=');
      if (i > 0 && c2.substring(0, i) == _cookie) return c2.substring(i + 1); // tokens may end in '='
    }
    return null;
  }

  static String _ip(Request r) =>
      r.headers['cf-connecting-ip'] ??
      r.headers['x-forwarded-for']?.split(',').first.trim() ??
      (r.context['shelf.io.connection_info'] as HttpConnectionInfo?)?.remoteAddress.address ??
      '?';

  static Future<Map<String, String>> _form(Request r) async {
    final body = await r.readAsString();
    return body.length > 4096 ? const {} : Uri.splitQueryString(body);
  }

  Handler get handler {
    final r = Router();
    r.get('/robots.txt', (Request _) => Response.ok('User-agent: *\nDisallow: /\n'));
    r.get('/login', (Request req) => _loginPage());
    r.post('/login', _login);
    r.post('/logout', (Request req) async {
      auth.endSession(_token(req));
      return _to('/login', headers: {'set-cookie': '$_cookie=; Path=/; Max-Age=0; HttpOnly; Secure; SameSite=Strict'});
    });
    r.get('/', _signedIn(_overview));
    r.get('/businesses', _signedIn(_businesses));
    r.get('/b/<id>', (Request req, String id) => _signedIn((q, f) => _business(q, f, id))(req));
    r.post('/b/<id>/<action>', (Request req, String id, String action) => _signedIn((q, f) => _act(q, f, id, action, null))(req));
    r.post('/b/<id>/device/<dev>/remove', (Request req, String id, String dev) => _signedIn((q, f) => _act(q, f, id, 'remove-device', dev))(req));
    return r.call;
  }

  /// Pages for a signed-in admin; anyone else goes to the login page.
  Handler _signedIn(Future<Response> Function(Request req, String form) page) => (Request req) async {
    final form = auth.session(_token(req));
    if (form == null) return _to('/login');
    if (req.method == 'POST') {
      // Forms carry the session's form token: no other site can post here.
      final f = await _form(req);
      if (!_same(utf8.encode(f['form'] ?? ''), utf8.encode(form))) return _html(_page('Refused', '<p>Refused.</p>'), status: 403);
      return page(req.change(context: {'form': f}), form);
    }
    return page(req, form);
  };

  Response _loginPage({String? error, int status = 200}) => _html(
    _page('Sign in', '''<div class="login card"><h2>Rieki Cloud admin</h2>
${error == null ? '' : '<p class="bad">${esc(error)}</p>'}
<form method="post" action="/login"><label>Password<input type="password" name="password" autocomplete="current-password" required autofocus></label>
<label>6-digit code from your authenticator app<input name="code" inputmode="numeric" autocomplete="one-time-code" pattern="[0-9 ]{6,7}" required></label>
<button class="primary">Sign in</button></form></div>'''),
    status: status,
  );

  Future<Response> _login(Request req) async {
    final ip = _ip(req);
    if (auth.blocked(ip)) return _loginPage(error: 'Too many wrong tries. Wait 15 minutes, then try again.', status: 429);
    final f = await _form(req);
    // One answer for either mistake: it never tells which one was wrong.
    final okPassword = auth.checkPassword(f['password'] ?? '');
    final okCode = okPassword && auth.checkCode(f['code'] ?? '');
    if (!okPassword || !okCode) {
      auth.failed(ip);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return _loginPage(error: 'Wrong password or code.', status: 401);
    }
    await store.adminLog('signed in from $ip', '');
    return _to('/', headers: {'set-cookie': '$_cookie=${auth.startSession()}; Path=/; Max-Age=${AdminAuth.sessionFor.inSeconds}; HttpOnly; Secure; SameSite=Strict'});
  }

  Future<(int, int)?> _disk() async {
    final d = dataDir;
    if (d == null || !d.existsSync()) return null;
    try {
      final r = await Process.run('df', ['-P', '-B1', d.path]);
      final p = (r.stdout as String).trim().split('\n').last.split(RegExp(r'\s+'));
      return (int.parse(p[2]), int.parse(p[1])); // used, total
    } catch (_) {
      return null;
    }
  }

  Future<Response> _overview(Request req, String form) async {
    final o = await store.overview();
    final list = await store.adminBusinesses();
    final now = DateTime.now();
    final needs = [for (final b in list) if (attention(b, now).isNotEmpty) b];
    final disk = await _disk();
    final up = now.difference(stats.started);
    final (avg, p95) = stats.times;
    final err24 = stats.errorsSince(const Duration(hours: 24));
    final log = await store.adminLogRecent(limit: 15);
    final diskPct = disk == null ? null : disk.$1 * 100 ~/ disk.$2;
    return _html(_page('Overview', '''
<div class="grid">
<div class="card"><h3>Server</h3><div class="big ok">● Up</div><div class="muted">version $cloudVersion · running ${up.inDays} d ${up.inHours % 24} h</div>
<div class="muted">memory ${size(ProcessInfo.currentRss)}${diskPct == null ? '' : ' · disk <span class="${diskPct > 80 ? 'bad' : ''}">$diskPct% used</span>'}</div></div>
<div class="card"><h3>Businesses</h3><div class="big">${o.businesses}</div><div class="muted">${o.activeDay} active today · ${o.activeWeek} this week · ${o.newWeek} new this week</div></div>
<div class="card"><h3>Devices</h3><div class="big">${o.devices}</div><div class="muted">${o.devicesHour} seen in the last hour</div></div>
<div class="card"><h3>Storage</h3><div class="big">${size(o.storedBytes)}</div><div class="muted">locked copies${o.databaseBytes == null ? '' : ' · database ${size(o.databaseBytes)}'}</div></div>
<div class="card"><h3>Mailbox</h3><div class="big ${o.waiting > 0 ? 'warn' : ''}">${o.waiting}</div><div class="muted">entries waiting for a main device</div></div>
<div class="card"><h3>Problems</h3><div class="big ${err24 > 0 ? 'bad' : 'ok'}">$err24</div><div class="muted">errors in 24 h · ${stats.requests} requests · answers avg $avg ms, 95% under $p95 ms</div></div>
</div>
<div class="card"><h3>Needs attention (${needs.length})</h3>${needs.isEmpty ? '<p class="muted">Nothing — all businesses look fine.</p>' : '<div class="scroll"><table><tr><th>Business</th><th>Why</th><th>Last seen</th></tr>${needs.map((b) => '<tr><td><a href="/b/${esc(b.id)}"><code>${esc(b.id)}</code></a></td><td>${attention(b, now).map((a) => '<span class="tag warn">${esc(a)}</span>').join()}</td><td>${when(b.lastSeen)}</td></tr>').join()}</table></div>'}</div>
<div class="card"><h3>Last errors</h3>${stats.errors.isEmpty ? '<p class="muted">None since the last start.</p>' : '<div class="scroll"><table>${stats.errors.take(15).map((e) => '<tr><td>${when(e.$1)}</td><td><code>${esc(e.$2)}</code></td></tr>').join()}</table></div>'}</div>
<div class="card"><h3>Admin actions</h3>${log.isEmpty ? '<p class="muted">None yet.</p>' : '<div class="scroll"><table>${log.map((l) => '<tr><td>${when(l.$1)}</td><td>${esc(l.$2)}</td><td>${l.$3.isEmpty ? '' : '<code>${esc(l.$3)}</code>'}</td></tr>').join()}</table></div>'}</div>
<p class="muted">The cloud keeps only locked copies it cannot open: no business names, bills, items or amounts are known here. A customer's phone number or email is in the Firebase console (Authentication → Users), found by the login id.</p>
''', form: form));
  }

  Future<Response> _businesses(Request req, String form) async {
    final q = (req.url.queryParameters['q'] ?? '').trim();
    final list = await store.adminBusinesses(search: q.length > 128 ? '' : q);
    final now = DateTime.now();
    final rows = list.map((b) {
      final why = attention(b, now);
      return '<tr><td><a href="/b/${esc(b.id)}"><code>${esc(b.id)}</code></a></td><td>${when(b.created)}</td><td>${b.devices}</td>'
          '<td>${when(b.lastSeen)}</td><td>${size(b.bookSize)}</td><td>${b.waiting}</td>'
          '<td>${why.isEmpty ? '<span class="ok">OK</span>' : why.map((a) => '<span class="tag warn">${esc(a)}</span>').join()}</td></tr>';
    }).join();
    return _html(_page('Businesses', '''
<form method="get" action="/businesses" class="card"><input name="q" value="${esc(q)}" placeholder="Business id, or the owner's login id"> <button>Search</button></form>
<div class="card scroll"><h3>${list.length} business${list.length == 1 ? '' : 'es'}</h3>
<table><tr><th>Business</th><th>Signed up</th><th>Devices</th><th>Last seen</th><th>Copy</th><th>Waiting</th><th>State</th></tr>$rows</table></div>
''', form: form));
  }

  Future<Response> _business(Request req, String form, String id) async {
    final b = (await store.adminBusinesses(search: id)).where((x) => x.id == id).firstOrNull;
    if (b == null) return _html(_page('Not found', '<p>No such business.</p><p><a href="/businesses">All businesses</a></p>', form: form), status: 404);
    final devices = await store.adminDevices(id);
    final books = await store.adminBooks(id);
    final waiting = await store.adminWaiting(id);
    String hidden() => '<input type="hidden" name="form" value="${esc(form)}">';
    final eid = esc(id);
    return _html(_page('Business $id', '''
<div class="card"><h3>Business</h3><div class="big"><code>$eid</code> ${b.suspended ? '<span class="tag bad">paused</span>' : '<span class="tag ok">active</span>'}</div>
<div class="muted">signed up ${when(b.created)} · owner's login id <code>${esc(b.owner)}</code></div></div>
<div class="card scroll"><h3>Devices (${devices.length})</h3><table><tr><th>Name</th><th>Role</th><th>Last seen</th><th></th></tr>
${devices.map((d) => '<tr><td>${esc(d.name.isEmpty ? 'Device' : d.name)}<br><code class="muted">${esc(d.id)}</code></td><td>${d.main ? 'main' : 'helper'}</td><td>${when(d.lastSeen)}</td>'
        '<td><form class="inline" method="post" action="/b/$eid/device/${esc(d.id)}/remove">${hidden()}<button class="danger">Remove</button></form></td></tr>').join()}</table>
<p class="muted">Remove a lost or stolen device: it is locked out of the cloud at once (it keeps what is already on it).</p></div>
<div class="card scroll"><h3>Locked copies</h3>${books.isEmpty ? '<p class="muted">None yet.</p>' : '<table><tr><th>Made</th><th>Size</th></tr>${books.map((k) => '<tr><td>${when(k.$3)}</td><td>${size(k.$2)}</td></tr>').join()}</table>'}</div>
<div class="card scroll"><h3>Entries waiting for the main device</h3>${waiting.isEmpty ? '<p class="muted">None.</p>' : '<table><tr><th>From device</th><th>How many</th><th>Oldest</th></tr>${waiting.map((w) => '<tr><td><code>${esc(w.$1)}</code></td><td>${w.$2}</td><td>${when(w.$3)}</td></tr>').join()}</table>'}</div>
<div class="card"><h3>Manage</h3>
${b.suspended ? '<form class="inline" method="post" action="/b/$eid/resume">${hidden()}<button class="primary">Resume</button></form> <span class="muted">Its devices sync again.</span>' : '<form class="inline" method="post" action="/b/$eid/suspend">${hidden()}<button>Pause</button></form> <span class="muted">Its devices stop syncing through the cloud (Wi-Fi sync keeps working); nothing is deleted.</span>'}
<hr style="border:0;border-top:1px solid var(--line);margin:14px 0">
<form method="post" action="/b/$eid/delete">${hidden()}<p><b class="bad">Delete this business from the cloud</b> — its devices, locked copies and waiting entries. Only when the owner asks. Their devices keep their own books. Cannot be undone.</p>
<label>Type the business id to confirm <input name="confirm" autocomplete="off"></label> <button class="danger">Delete</button></form></div>
<p><a href="/businesses">← All businesses</a></p>
''', form: form));
  }

  Future<Response> _act(Request req, String form, String id, String action, String? device) async {
    if (!_id.hasMatch(id) || (device != null && !_id.hasMatch(device))) return _html(_page('Refused', '<p>Refused.</p>'), status: 400);
    if (await store.ownerOf(id) == null) return _to('/businesses');
    final f = req.context['form'] as Map<String, String>? ?? const {};
    switch (action) {
      case 'suspend':
        await store.setSuspended(id, true);
        await store.adminLog('paused', id);
      case 'resume':
        await store.setSuspended(id, false);
        await store.adminLog('resumed', id);
      case 'remove-device':
        await store.removeDevice(id, device!);
        await store.adminLog('removed device $device', id);
      case 'delete':
        if (f['confirm']?.trim() != id) {
          return _html(_page('Not deleted', '<p class="bad">Not deleted: the id typed did not match.</p><p><a href="/b/${esc(id)}">Back</a></p>', form: form), status: 400);
        }
        await store.deleteBusiness(id);
        await store.adminLog('deleted business', id);
        return _to('/businesses');
      default:
        return _html(_page('Refused', '<p>Refused.</p>'), status: 400);
    }
    return _to('/b/$id');
  }
}
