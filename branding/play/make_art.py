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
    # Shop first (release 1.2, owner 2026-11-26: Android first, any business that sells goods).
    ('s1_shop_home', 'Your shop,<br>on your phone', 'GST bills, stock and real profit. Android first, works offline.', True),
    ('s3_shop_bill', 'GST bills<br>in seconds', 'CGST + SGST or IGST, or a Bill of Supply. Sell by kg, piece or box.', False),
    ('s2_shop_items', 'Your margin on<br>every item', 'Buy and sell price side by side, from what you really paid.', True),
    ('s4_cloud', 'Your shop,<br>from anywhere', 'Optional Rieki Cloud: locked on your phone, so only you can read it.', False),
    ('3_recipe_costing', 'For makers:<br>the true cost', 'Ingredients, wastage, packing and labour — down to the paisa.', True),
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
    <div class="pill">{LOCK}Works offline · No ads · No tracking</div></div>
    <div class="phone"><img src="file://{SHOTS}/{name}.png"></div></body></html>'''

def crop(img, iw, ih, x, y, w, h, scale, style=''):
    """A piece of a real app screen, as a floating card."""
    return (f'<div class="card" style="width:{w*scale:.0f}px;height:{h*scale:.0f}px;'
            f'background-image:url(file://{img});background-size:{iw*scale:.0f}px {ih*scale:.0f}px;'
            f'background-position:-{x*scale:.0f}px -{y*scale:.0f}px;{style}"></div>')

def feature():
    chips = ''.join(f'<span>{c}</span>' for c in ['GST billing', 'Stock', 'Purchases', 'Costing', 'Profit'])
    desk = os.path.join(ROOT, 'app', 'test', 'screens', '05b_recipe_bread.png')
    cost = crop(desk, 1440, 960, 900, 233, 512, 298, 0.56, 'left:578px;top:34px;transform:rotate(-3deg)')
    pnl = crop(f'{SHOTS}/6_reports.png', 1080, 1920, 42, 842, 996, 666, 0.36, 'left:640px;top:170px;transform:rotate(2deg)')
    bill = crop(f'{SHOTS}/s3_shop_bill.png', 1080, 1920, 20, 1185, 1040, 225, 0.36, 'left:520px;top:398px;transform:rotate(-1.5deg)')
    return f'''<html><head><style>{FONTS}
    html,body{{margin:0;width:1024px;height:500px;overflow:hidden;background:radial-gradient(120% 140% at 85% 30%,#22614d 0%,#143D31 55%,#0f2f26 100%)}}
    .l{{position:absolute;left:56px;top:54px;width:480px}}
    .brand{{display:flex;align-items:center;gap:16px}}
    .brand b{{font:650 44px Fraunces,serif;color:#fff;letter-spacing:-.5px}}
    h1{{font:600 40px/1.1 Fraunces,serif;color:#fff;margin:24px 0 0;letter-spacing:-.5px}}
    .chips{{display:flex;flex-wrap:wrap;gap:9px;margin-top:22px}}
    .chips span{{font:600 18px Figtree,sans-serif;color:#143D31;background:#F7F1E3;border-radius:999px;padding:7px 14px}}
    .priv{{display:flex;align-items:center;gap:10px;margin-top:24px;font:700 20px Figtree,sans-serif;color:#F2C46B}}
    .priv svg{{width:22px;height:22px}}
    .card{{position:absolute;border-radius:18px;box-shadow:0 18px 40px rgba(0,0,0,.45);background-repeat:no-repeat}}
    </style></head><body>
    <div class="l"><div class="brand"><img src="file://{ROOT}/branding/icon-rounded.svg" width="60" height="60"><b>Rieki</b></div>
    <h1>GST billing, stock &amp; real profit for small businesses</h1>
    <div class="chips">{chips}</div>
    <div class="priv">{LOCK}Works offline · No ads · No tracking</div></div>
    {cost}{pnl}{bill}</body></html>'''

os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT):
    os.unlink(os.path.join(OUT, f))
for i, (name, title, sub, dark) in enumerate(SLIDES, 1):
    chrome(slide(name, title, sub, dark), os.path.join(OUT, f'{i}_{name}.png'), 1080, 1920)
chrome(feature(), os.path.join(HERE, 'feature-graphic.png'), 1024, 500)
print('done:', sorted(os.listdir(OUT)))
