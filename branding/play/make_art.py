#!/usr/bin/env python3
"""Play Store art from the app's own screens (app/test/store/*.png, demo data):
framed 1080x1920 screenshots with a headline, and the 1024x500 feature
graphic. Rendered with Chrome headless. Run: python3 -I branding/play/make_art.py"""
import os, subprocess, tempfile, html

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SHOTS = os.path.join(ROOT, 'app', 'test', 'store')
OUT = os.path.join(HERE, 'screenshots')
FONTS = f'''
@font-face {{ font-family: Fraunces; src: url(file://{HERE}/fonts/fraunces-latin-wght-normal.woff2); font-weight: 100 900; }}
@font-face {{ font-family: Figtree; src: url(file://{HERE}/fonts/figtree-latin-wght-normal.woff2); font-weight: 300 900; }}
'''
LOCK = '<svg width="34" height="34" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>'

SLIDES = [
    ('1_home', 'Private by design.<br>Works offline.', 'Billing, costing, stock and profit — nothing ever leaves your phone.', True),
    ('2_billing', 'GST bills<br>in seconds', 'CGST + SGST or IGST worked out for you. Print or share as PDF.', False),
    ('3_recipe_costing', 'The true cost of<br>every product', 'Ingredients, wastage, packing and labour — down to the paisa.', True),
    ('4_bill_read', 'Snap the<br>supplier’s bill', 'Read on your phone, every line and the total checked.', False),
    ('5_stock', 'Stock you<br>can trust', 'Live value, batches, expiry and stock counts.', True),
    ('6_reports', 'See your<br>real profit', 'Profit & loss — and exports for your accountant.', False),
]

def chrome(page, out, w, h):
    with tempfile.NamedTemporaryFile('w', suffix='.html', delete=False) as f:
        f.write(page)
    subprocess.run(['google-chrome', '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    f'--window-size={w},{h}', '--virtual-time-budget=3000', f'--screenshot={out}', f'file://{f.name}'],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.unlink(f.name)

def slide(name, title, sub, dark):
    bg, fg, subc, pill_bg, pill_fg = (('#143D31', '#FFFFFF', '#E9E1CC', 'rgba(255,255,255,.12)', '#F2C46B') if dark
                                      else ('#F7F1E3', '#143D31', '#4F5E56', '#1F5C4A', '#FFFFFF'))
    return f'''<html><head><style>{FONTS}
    html,body{{margin:0;width:1080px;height:1920px;overflow:hidden;background:{bg}}}
    .top{{padding:110px 90px 0}}
    h1{{font:600 96px/1.02 Fraunces,serif;color:{fg};margin:0;letter-spacing:-1.5px}}
    p{{font:500 40px/1.35 Figtree,sans-serif;color:{subc};margin:34px 0 0;max-width:880px}}
    .pill{{display:inline-flex;align-items:center;gap:14px;margin-top:40px;padding:14px 28px;border-radius:999px;background:{pill_bg};color:{pill_fg};font:600 30px Figtree,sans-serif}}
    .phone{{position:absolute;left:50%;transform:translateX(-50%);top:640px;width:760px;border-radius:70px;border:20px solid #0E1714;background:#0E1714;box-shadow:0 40px 80px rgba(0,0,0,.35);overflow:hidden}}
    .phone img{{display:block;width:100%;border-radius:50px}}
    </style></head><body>
    <div class="top"><h1>{title}</h1><p>{html.escape(sub)}</p>
    <div class="pill">{LOCK}No internet · No account · No tracking</div></div>
    <div class="phone"><img src="file://{SHOTS}/{name}.png"></div></body></html>'''

def feature():
    chips = ''.join(f'<span>{c}</span>' for c in ['GST billing', 'Recipe costing', 'Purchases', 'Stock', 'Production', 'Profit'])
    return f'''<html><head><style>{FONTS}
    html,body{{margin:0;width:1024px;height:500px;overflow:hidden;background:#143D31}}
    .l{{position:absolute;left:60px;top:58px;width:600px}}
    .brand{{display:flex;align-items:center;gap:18px}}
    .brand b{{font:650 46px Fraunces,serif;color:#fff}}
    h1{{font:600 44px/1.08 Fraunces,serif;color:#fff;margin:26px 0 0;letter-spacing:-.5px}}
    .chips{{display:flex;flex-wrap:wrap;gap:10px;margin-top:24px}}
    .chips span{{font:600 19px Figtree,sans-serif;color:#143D31;background:#F7F1E3;border-radius:999px;padding:7px 15px}}
    .priv{{display:flex;align-items:center;gap:10px;margin-top:24px;font:700 21px Figtree,sans-serif;color:#F2C46B}}
    .priv svg{{width:24px;height:24px}}
    .ph{{position:absolute;right:58px;top:46px;width:270px;border-radius:36px;border:9px solid #0E1714;background:#0E1714;box-shadow:0 24px 50px rgba(0,0,0,.45);overflow:hidden;transform:rotate(-4deg)}}
    .ph img{{display:block;width:100%;border-radius:27px}}
    </style></head><body>
    <div class="l"><div class="brand"><img src="file://{ROOT}/branding/icon-rounded.svg" width="64" height="64"><b>Rieki</b></div>
    <h1>Costing, billing &amp; stock for food businesses</h1>
    <div class="chips">{chips}</div>
    <div class="priv">{LOCK}Works offline · No internet · No ads · No tracking</div></div>
    <div class="ph"><img src="file://{SHOTS}/2_billing.png"></div></body></html>'''

os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT):
    os.unlink(os.path.join(OUT, f))
for name, title, sub, dark in SLIDES:
    chrome(slide(name, title, sub, dark), os.path.join(OUT, name + '.png'), 1080, 1920)
chrome(feature(), os.path.join(HERE, 'feature-graphic.png'), 1024, 500)
print('done:', sorted(os.listdir(OUT)))
