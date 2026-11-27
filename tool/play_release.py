#!/usr/bin/env python3
"""Rieki release on Google Play, through the shared helper
~/Google Play/tools/playapi.py (guide: ~/Google Play/tools/PLAY-API-GUIDE.md;
the service-account key never enters this repo and is never printed).

  python3 -I tool/play_release.py --check      # read Play only
  python3 -I tool/play_release.py --validate   # make every change in an edit, validate, then DELETE the edit
  python3 -I tool/play_release.py --commit     # the same, then commit (sends to Google review) — only after
                                               # the owner's "yes, push it" for this release

What it sends: app/build/app/outputs/bundle/release/app-release.aab (tool/build_play.sh)
to production at 100%, release notes, short/full description, 8 phone
screenshots and the feature graphic — all from branding/play/ (LISTING.md).
"""
import os, re, sys

os.environ['PLAY_PACKAGE'] = 'com.gajangi.rieki'
sys.path.insert(0, os.path.expanduser('~/Google Play/tools'))
import playapi as p  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AAB = os.path.join(ROOT, 'app/build/app/outputs/bundle/release/app-release.aab')
PLAY = os.path.join(ROOT, 'branding/play')
VERSION = '2.0.0'


def texts():
    md = open(os.path.join(PLAY, 'LISTING.md'), encoding='utf-8').read()
    short = re.search(r'\*\*Short description\*\*[^\n]*\n\n> ([^\n]+)\n', md).group(1).strip()
    full_block = re.search(r'\*\*Full description\*\*[^\n]*\n\n((?:>[^\n]*\n)+)', md).group(1)
    full = '\n'.join(l[2:] if l.startswith('> ') else '' for l in full_block.splitlines()).strip()
    notes_block = re.search(r'\*\*Release notes \(v' + re.escape(VERSION) + r'\)\*\*[^\n]*\n\n((?:>[^\n]*\n?)+)', md).group(1)
    notes = '\n'.join(l[2:] for l in notes_block.splitlines() if l.startswith('> ')).strip()
    return short, full, notes


def ok(st, body, what):
    if st not in (200, 204):
        raise SystemExit(f'{what}: HTTP {st} {p.err(body)}')
    return body


def main():
    mode = (sys.argv[1:] or ['--check'])[0]
    short, full, notes = texts()
    shots = sorted((f for f in os.listdir(os.path.join(PLAY, 'screenshots')) if f.endswith('.png')),
                   key=lambda f: int(f.split('_')[0]))
    feature = os.path.join(PLAY, 'feature-graphic.png')
    assert len(short) <= 80 and len(full) <= 4000 and len(notes) <= 500, (len(short), len(full), len(notes))
    assert 2 <= len(shots) <= 8
    print(f'texts: short {len(short)}/80, full {len(full)}/4000, release notes {len(notes)}/500')
    print(f'screenshots ({len(shots)}): {", ".join(shots)}')

    tok = p.token()
    st, e = p.call(tok, 'POST', p.API + '/edits', {})
    eid = ok(st, e, 'open edit')['id']
    E = p.API + f'/edits/{eid}'
    committed = False
    try:
        prod = ok(*p.call(tok, 'GET', E + '/tracks/production'), 'read production')
        for r in prod.get('releases', []):
            print(f"production now: {r.get('name')} (code {', '.join(r.get('versionCodes', []))}) {r.get('status')}")
        langs = [l['language'] for l in ok(*p.call(tok, 'GET', E + '/listings'), 'listings').get('listings', [])]
        for lang in langs:
            n = len(ok(*p.call(tok, 'GET', E + f'/listings/{lang}/phoneScreenshots'), 'screenshots').get('images', []))
            print(f'listing {lang}: {n} phone screenshots now')
        if mode == '--check':
            return

        # A bundle already in Play's library (uploaded earlier) is reused: the
        # same version code can't be uploaded twice.
        want = re.search(r'^version: [^+]+\+(\d+)', open(os.path.join(ROOT, 'app/pubspec.yaml')).read(), re.M).group(1)
        have = [str(x['versionCode']) for x in ok(*p.call(tok, 'GET', E + '/bundles'), 'bundles').get('bundles', [])]
        if want in have:
            vc = want
            print(f'bundle version code {vc} is already on Play: using it')
        else:
            print('uploading bundle…')
            st, b = p.upload_resumable(tok, p.UPLOAD + f'/edits/{eid}/bundles', AAB)
            vc = str(ok(st, b, 'bundle upload')['versionCode'])
            print(f'  bundle uploaded: version code {vc}')
        release = {'name': VERSION, 'versionCodes': [vc], 'status': 'completed',
                   'releaseNotes': [{'language': lang, 'text': notes} for lang in langs]}
        ok(*p.call(tok, 'PUT', E + '/tracks/production', {'track': 'production', 'releases': [release]}), 'track')
        for lang in langs:
            cur = ok(*p.call(tok, 'GET', E + f'/listings/{lang}'), 'listing')
            ok(*p.call(tok, 'PUT', E + f'/listings/{lang}', {'language': lang, 'title': cur.get('title'),
                                                            'shortDescription': short, 'fullDescription': full}), 'texts')
            ok(*p.call(tok, 'DELETE', E + f'/listings/{lang}/phoneScreenshots'), 'clear screenshots')
            for f in shots:
                ok(*p.call(tok, 'POST', p.UPLOAD + f'/edits/{eid}/listings/{lang}/phoneScreenshots?uploadType=media',
                           open(os.path.join(PLAY, 'screenshots', f), 'rb').read(), 'image/png'), f)
            ok(*p.call(tok, 'DELETE', E + f'/listings/{lang}/featureGraphic'), 'clear feature graphic')
            ok(*p.call(tok, 'POST', p.UPLOAD + f'/edits/{eid}/listings/{lang}/featureGraphic?uploadType=media',
                       open(feature, 'rb').read(), 'image/png'), 'feature graphic')
            print(f'  {lang}: title "{cur.get("title")}", new texts, {len(shots)} screenshots, feature graphic')
        ok(*p.call(tok, 'POST', E + ':validate'), 'validate')
        print(f'VALID: production {VERSION} (code {vc}) at 100%, release notes in {", ".join(langs)}')
        if mode == '--commit':
            ok(*p.call(tok, 'POST', E + ':commit'), 'commit')
            committed = True
            print('COMMITTED: sent to Google review; goes live automatically after review')
        else:
            print('validate only: edit deleted, nothing changed on Play')
    finally:
        if not committed:
            p.call(tok, 'DELETE', E)


if __name__ == '__main__':
    main()
