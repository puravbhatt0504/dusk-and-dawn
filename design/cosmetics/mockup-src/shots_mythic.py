"""Mythic signature shots board (MythicShots.dc.html). Reuses the Mythic models from skins.py.
Run: python -I shots_mythic.py <canvas folder>  (writes <canvas folder>/project/MythicShots.dc.html)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skins
from skins import lin, rad, rays, star4, CSS, FONTS, shared_defs

M = {s['id']: s for s in skins.SKINS if s.get('model')}
# where each model's muzzle is, in its own coordinates
MUZZLE = {'crown': (340, 62), 'star': (356, 74), 'prism': (338, 79), 'void': (352, 79), 'solar': (350, 76), 'eclipse': (346, 77)}
SCALE = 0.5
MX, MY, HX = 200, 112, 560  # muzzle on the stage, hit x

def model(id):
	mx, my = MUZZLE[id]
	return f'<g transform="translate({MX - SCALE * mx:.1f} {MY - SCALE * my:.1f}) scale({SCALE})">{M[id]["model"]}</g>'

WALL = f'<rect x="{HX}" y="48" width="16" height="128" style="fill: #b08d57;"></rect><rect x="{HX}" y="48" width="16" height="128" style="fill: url(#shade);"></rect>'
def burst(cls, colour, n, r1, r2, width=2):
	return f'<path class="{cls}" d="{rays(HX, MY, r1, r2 * 0.7, r2, n, 0, 360, 3)}" style="fill: none; stroke: {colour}; stroke-width: {width}; stroke-linecap: round;"></path>'
def sparks(colours, n=8, seed=1):
	out = ''
	for i in range(n):
		a = math.radians(100 + i * 160 / (n - 1))  # spray back off the wall
		out += f'<circle class="spk" cx="{HX}" cy="{MY}" r="2" style="--dx: {44 * math.cos(a):.0f}px; --dy: {-44 * math.sin(a) * -1:.0f}px; fill: {colours[i % len(colours)]};"></circle>'
	return out
def at(x):  # seconds until the bolt reaches x
	return f'animation-delay: {1.26 * (x - MX) / (HX - MX):.2f}s;'
def trail(cls_colour, n=6, y=MY, r=1.6):
	return ''.join(f'<circle class="ember" cx="{MX + 40 + i * 64}" cy="{y + (6 if i % 2 else -6)}" r="{r}" style="{at(MX + 40 + i * 64)} fill: {cls_colour[i % len(cls_colour)]};"></circle>' for i in range(n))
def ribbon(phase, amp=7, wl=36):
	d = f'M{MX} {MY}'
	for i in range(1, 61):
		x = MX + (HX - MX) * i / 60
		d += f'L{x:.0f} {MY + amp * math.sin((x - MX) / wl * 2 * math.pi + phase):.1f}'
	return d

SHOTS = []
def shot(**k):
	SHOTS.append(k)

shot(id='crown', name='Royal Decree', defs=lin('rdg', [(0, '#fff1b8'), (0.5, '#ffd24a'), (1, '#a8741a')]),
	bolt='A heavy gold slug, spinning, trailed by two ribbons: gold and ruby.',
	trail='Gold flecks fall off the ribbons and fade.',
	hit='A gold crown seal stamps onto the wall and bursts into coins.',
	build='Slug part, two Beam ribbons between moving Attachments, coin burst emitter, crown decal of Neon wedges for 0.4 s.',
	svg=f'<path class="flash" d="M{MX} {MY + 10}L{MX + 2} {MY - 10}L{MX + 8} {MY - 2}L{MX + 14} {MY - 16}L{MX + 20} {MY - 2}L{MX + 26} {MY - 10}L{MX + 28} {MY + 10}Z" filter="url(#glow)" style="fill: #ffd24a;"></path>'
		+ f'<path class="rib" pathLength="100" d="{ribbon(0)}" style="fill: none; stroke: #ffd24a; stroke-width: 3;"></path>'
		+ f'<path class="rib" pathLength="100" d="{ribbon(math.pi)}" style="fill: none; stroke: #ff2e4d; stroke-width: 2.4;"></path>'
		+ trail(['#ffd24a', '#fff1b8'], 5)
		+ f'<g class="fly"><ellipse cx="{MX}" cy="{MY}" rx="10" ry="4.5" filter="url(#glow)" style="fill: url(#rdg);"></ellipse></g>'
		+ f'<g class="hit"><path d="M{HX - 14} {MY + 10}L{HX - 16} {MY - 8}L{HX - 7} {MY}L{HX} {MY - 14}L{HX + 7} {MY}L{HX + 16} {MY - 8}L{HX + 14} {MY + 10}Z" filter="url(#glow)" style="fill: url(#rdg);"></path></g>'
		+ sparks(['#ffd24a', '#fff1b8', '#ff2e4d']))

shot(id='star', name='Starfall', defs=rad('sfh', [(0, '#ffffff', 0.9), (1, '#8fd0ff', 0)]),
	bolt='A spinning four-point star that weaves gently toward the target.',
	trail='It leaves stars behind, joined into a constellation that fades.',
	hit='A starburst, then a small constellation glows on the wall for a moment.',
	build='Star Neon part (two crossed wedges) with a spin, star sparkles dropped every 4 studs, Beams joining them, burst emitter.',
	svg=f'<path class="draw" pathLength="100" d="M{MX} {MY}L{MX + 70} {MY - 14}L{MX + 150} {MY + 10}L{MX + 230} {MY - 12}L{MX + 310} {MY + 8}L{HX} {MY}" style="fill: none; stroke: #ffd24a; stroke-width: 1; opacity: .7;"></path>'
		+ ''.join(f'<path class="tw" d="{star4(MX + 70 + i * 80, MY + (-14 if i % 2 == 0 else 10), 5, 1.2)}" filter="url(#glow)" style="{at(MX + 70 + i * 80)} fill: #ffffff;"></path>' for i in range(4))
		+ f'<g class="fly"><circle cx="{MX}" cy="{MY}" r="12" style="fill: url(#sfh);"></circle><g class="spinfast"><path d="{star4(MX, MY, 10, 2.2)}" style="fill: #ffffff;"></path></g></g>'
		+ f'<g class="hit">{burst("", "#ffe9a8", 16, 8, 34, 1.4)}</g>'
		+ f'<g class="glyph"><path d="M{HX - 4} {MY - 30}L{HX + 6} {MY - 12}L{HX - 2} {MY + 6}L{HX + 8} {MY + 26}" style="fill: none; stroke: #ffd24a; stroke-width: 1.2;"></path>'
		+ ''.join(f'<circle cx="{x}" cy="{y}" r="2" style="fill: #ffffff;"></circle>' for x, y in [(HX - 4, MY - 30), (HX + 6, MY - 12), (HX - 2, MY + 6), (HX + 8, MY + 26)]) + '</g>')

SPEC = ['#ff4d4d', '#ff9a2a', '#ffe066', '#3effb0', '#5ce1e6', '#4b9bff']
shot(id='prism', name='Refraction', defs='',
	bolt='A white beam that splits into six colours halfway, then the colours bend back together on the target.',
	trail='The spectrum lingers for a beat, then fades out from the muzzle end.',
	hit='Crystal shards burst off the wall with rainbow glints.',
	build='One white Beam to the split point, six coloured Beams with CurveSize to the hit, shard emitter (wedge particles).',
	svg=f'<path class="draw1" pathLength="100" d="M{MX} {MY}H{MX + 120}" style="fill: none; stroke: #ffffff; stroke-width: 3;"></path>'
		+ ''.join(f'<path class="draw2" pathLength="100" d="M{MX + 120} {MY}Q{(MX + 120 + HX) / 2} {MY + (i - 2.5) * 22} {HX} {MY}" style="fill: none; stroke: {c}; stroke-width: 2;"></path>' for i, c in enumerate(SPEC))
		+ f'<g class="hit">' + ''.join(f'<path d="M{HX} {MY}L{HX - 30 * math.cos(math.radians(a)):.0f} {MY - 30 * math.sin(math.radians(a)):.0f}L{HX - 24 * math.cos(math.radians(a + 8)):.0f} {MY - 24 * math.sin(math.radians(a + 8)):.0f}Z" style="fill: {SPEC[j % 6]}; opacity: .9;"></path>' for j, a in enumerate(range(-80, 81, 32))) + '</g>'
		+ f'<circle class="hit" cx="{HX}" cy="{MY}" r="10" filter="url(#glow)" style="fill: #ffffff;"></circle>')

shot(id='void', name='Event Horizon', defs=lin('ehr', [(0, '#ff2e4d'), (0.5, '#ffb020'), (1, '#ff2e4d')], x2=1, y2=0),
	bolt='A small black hole with a glowing ring, slower than other shots and heavy-looking.',
	trail='Space ripples behind it in rings, and red sparks spiral into it.',
	hit='It implodes to a point, then a red shockwave rings out.',
	build='Black ball part with a tilted Neon ring, ring parts left every 5 studs and tweened out, implode then shockwave tween on hit.',
	svg=''.join(f'<ellipse class="ripple" cx="{MX + 60 + i * 90}" cy="{MY}" rx="5" ry="14" style="{at(MX + 60 + i * 90)} fill: none; stroke: #ff2e4d; stroke-width: 1.4;"></ellipse>' for i in range(4))
		+ f'<g class="fly"><g transform="rotate(-15 {MX} {MY})"><ellipse cx="{MX}" cy="{MY}" rx="16" ry="4" filter="url(#glow)" style="fill: none; stroke: url(#ehr); stroke-width: 2.6;"></ellipse></g>'
		+ f'<circle cx="{MX}" cy="{MY}" r="7" style="fill: #000000; stroke: #ffb020; stroke-width: 1;"></circle></g>'
		+ f'<circle class="implode" cx="{HX}" cy="{MY}" r="26" style="fill: none; stroke: #ff2e4d; stroke-width: 3;"></circle>'
		+ f'<circle class="shock" cx="{HX}" cy="{MY}" r="30" style="fill: none; stroke: #ff2e4d; stroke-width: 2.4;"></circle>')

shot(id='solar', name='Coronal Mass', defs=rad('cmo', [(0, '#fff6c8'), (0.4, '#ffd04a'), (1, '#ff5a1f')]) + lin('cmh', [(0, '#ff5a1f', 0), (1, '#ff8a1a', 0.55)], x2=1, y2=0),
	bolt='A small sun with plasma loops flickering round it.',
	trail='A wide heat haze and embers that drift down.',
	hit='A flare: an orange ring blasts out and plasma loops arc off the wall.',
	build='Neon ball with a ParticleEmitter for loops, wide low-opacity Beam for the haze, ring part tween and two curved Beams on hit.',
	svg=f'<rect class="grow" x="{MX}" y="{MY - 8}" width="{HX - MX}" height="16" filter="url(#soft)" style="fill: url(#cmh);"></rect>'
		+ trail(['#ffb020', '#ff5a1f'], 5, MY + 8, 1.8)
		+ f'<g class="fly"><circle cx="{MX}" cy="{MY}" r="8" filter="url(#glow)" style="fill: url(#cmo);"></circle>'
		+ f'<path class="flick" d="M{MX - 6} {MY - 4}C{MX - 8} {MY - 18} {MX + 6} {MY - 18} {MX + 4} {MY - 5}" style="fill: none; stroke: #fff2b0; stroke-width: 1.6;"></path></g>'
		+ f'<circle class="shock" cx="{HX}" cy="{MY}" r="30" filter="url(#glow)" style="fill: none; stroke: #ff8a1a; stroke-width: 4;"></circle>'
		+ f'<g class="hit" filter="url(#glow)" style="fill: none; stroke-linecap: round;"><path d="M{HX} {MY - 6}C{HX - 30} {MY - 50} {HX - 50} {MY - 10} {HX - 24} {MY - 4}" style="stroke: #fff2b0; stroke-width: 2.4;"></path>'
		+ f'<path d="M{HX} {MY + 6}C{HX - 36} {MY + 44} {HX - 54} {MY + 14} {HX - 26} {MY + 6}" style="stroke: #ffd86a; stroke-width: 2;"></path></g>')

shot(id='eclipse', name='Totality', defs=rad('tog', [(0.4, '#ffc21a', 0.7), (1, '#ffc21a', 0)]),
	bolt='A gold ring flies edge-on round a black core, like the muzzle corona fired off the gun.',
	trail='Thin gold crescents hang behind it like blade slashes, then fade.',
	hit='A black moon with a gold corona and a diamond-ring flash on the wall.',
	build='Black ball inside a thin Neon ring part (spinning), crescent Beams left behind, corona burst: black disc part, gold ray emitter, white flash.',
	svg=''.join(f'<path class="ripple" d="M{MX + 60 + i * 90} {MY - 14}Q{MX + 70 + i * 90} {MY} {MX + 60 + i * 90} {MY + 14}" style="{at(MX + 60 + i * 90)} fill: none; stroke: #ffc21a; stroke-width: 1.6;"></path>' for i in range(4))
		+ f'<g class="fly"><ellipse cx="{MX}" cy="{MY}" rx="5" ry="15" filter="url(#glow)" style="fill: none; stroke: #ffc21a; stroke-width: 2.4;"></ellipse><circle cx="{MX}" cy="{MY}" r="5" style="fill: #000000;"></circle></g>'
		+ f'<g class="hit"><circle cx="{HX}" cy="{MY}" r="34" style="fill: url(#tog);"></circle>{burst("", "#ffc21a", 28, 18, 40, 1.2)}'
		+ f'<circle cx="{HX}" cy="{MY}" r="16" style="fill: #000000; stroke: #fff4d6; stroke-width: 1;"></circle>'
		+ f'<path d="{star4(HX + 12, MY - 12, 12, 2)}" filter="url(#glow)" style="fill: #ffffff;"></path></g>')

SHOT_CSS = '''.rib{stroke-dasharray:46 300;animation:rib 1.8s linear infinite}
@keyframes rib{0%{stroke-dashoffset:46}70%{stroke-dashoffset:-54}100%{stroke-dashoffset:-100}}
.draw,.draw1,.draw2{stroke-dasharray:100 300}
.draw{animation:draw 1.8s linear infinite}
@keyframes draw{0%{stroke-dashoffset:100;opacity:1}70%{stroke-dashoffset:0;opacity:1}100%{stroke-dashoffset:0;opacity:0}}
.draw1{animation:draw1 1.8s linear infinite}
@keyframes draw1{0%{stroke-dashoffset:100;opacity:1}23%{stroke-dashoffset:0}80%{opacity:1}100%{stroke-dashoffset:0;opacity:0}}
.draw2{animation:draw2 1.8s linear infinite}
@keyframes draw2{0%,23%{stroke-dashoffset:100;opacity:1}70%{stroke-dashoffset:0}80%{opacity:1}100%{stroke-dashoffset:0;opacity:0}}
.fly{animation:fly 1.8s linear infinite}
@keyframes fly{0%{transform:translateX(0);opacity:1}70%{transform:translateX(438px);opacity:1}71%,100%{transform:translateX(438px);opacity:0}}
.hit{transform-box:fill-box;transform-origin:center;animation:hit 1.8s ease-out infinite}
@keyframes hit{0%,70%{opacity:0;transform:scale(.3)}76%{opacity:1;transform:scale(1)}100%{opacity:0;transform:scale(1.5)}}
.glyph{animation:glyph 1.8s ease-out infinite}
@keyframes glyph{0%,74%{opacity:0}82%{opacity:1}100%{opacity:0}}
.flash{transform-box:fill-box;transform-origin:0% 50%;animation:flash 1.8s ease-out infinite}
@keyframes flash{0%{opacity:1;transform:scale(1)}10%,100%{opacity:0;transform:scale(1.4)}}
.ember{opacity:0;animation:ember 1.8s ease-in infinite}
@keyframes ember{0%{opacity:1;transform:translateY(0)}50%,100%{opacity:0;transform:translateY(18px)}}
.tw{opacity:0;animation:twon 1.8s ease-out infinite}
@keyframes twon{0%{opacity:1}55%,100%{opacity:0}}
.ripple{opacity:0;transform-box:fill-box;transform-origin:center;animation:ripple 1.8s ease-out infinite}
@keyframes ripple{0%{opacity:1;transform:scale(.4)}40%,100%{opacity:0;transform:scale(1.8)}}
.implode{transform-box:fill-box;transform-origin:center;animation:implode 1.8s ease-in infinite}
@keyframes implode{0%,71%{opacity:0;transform:scale(1.6)}73%{opacity:1}84%{opacity:1;transform:scale(0)}85%,100%{opacity:0;transform:scale(0)}}
.shock{transform-box:fill-box;transform-origin:center;animation:shock 1.8s ease-out infinite}
@keyframes shock{0%,82%{opacity:0;transform:scale(.1)}84%{opacity:1}100%{opacity:0;transform:scale(1.8)}}
.spk{animation:spk 1.8s ease-out infinite}
@keyframes spk{0%,72%{opacity:0;transform:translate(0,0)}74%{opacity:1}100%{opacity:0;transform:translate(var(--dx),var(--dy))}}
.grow{transform-box:fill-box;transform-origin:0% 50%;animation:grow 1.8s linear infinite}
@keyframes grow{0%{transform:scaleX(0);opacity:1}70%{transform:scaleX(1);opacity:1}100%{transform:scaleX(1);opacity:0}}
.flick{animation:pulse .3s steps(2,end) infinite}'''

def card(s):
	m = M[s['id']]
	return f'''<article class="card">
<div class="bar" style="background: #ff4f7a;"></div>
<div class="stage" style="height: 260px; background: radial-gradient(ellipse at 50% 108%, rgba(255,79,122,.22) 0%, rgba(0,0,0,0) 55%), radial-gradient(ellipse at 50% 40%, #2b313c 0%, #181c23 60%, #101318 100%);">
<svg viewBox="0 0 600 224" role="img" aria-label="{s['name']} shot from the {m['name']} model">
<defs>{m['defs']}{s['defs']}</defs>
{WALL}
{model(s['id'])}
{s['svg']}
</svg>
</div>
<div class="info">
<div><p class="wpn">Comes with {m['name']}</p><h2 class="name">{s['name']}</h2><p class="tag" style="color: #ff4f7a;">Mythic signature shot</p></div>
<div class="rows">
<p class="row"><b>Bolt</b> {s['bolt']}</p>
<p class="row"><b>Trail</b> {s['trail']}</p>
<p class="row"><b>On hit</b> {s['hit']}</p>
<p class="row"><b>Build</b> {s['build']}</p>
</div>
</div>
</article>'''

def board():
	rows = 3
	h = 40 + 92 + 28 + rows * 470 + (rows - 1) * 16 + 40
	cards = '\n'.join(card(s) for s in SHOTS)
	body = f'''<div class="root" style="width: 1376px; height: {h}px; box-sizing: border-box; padding: 40px; display: flex; flex-direction: column; gap: 28px; background: #0d0f13;">
{shared_defs()}
<div style="display: flex; justify-content: space-between; align-items: flex-end; gap: 24px;">
<div>
<p class="kicker" style="color: #ff4f7a;">Mockup · not built yet</p>
<h1 class="h1">Mythic shots</h1>
</div>
<p class="note">Each Mythic model fires its own signature shot, like a top-tier Valorant skin. While a Mythic gun is equipped its shot replaces the Shot slot.</p>
</div>
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px;">
{cards}
</div>
</div>'''
	return h, body

if __name__ == '__main__':
	h, body = board()
	css = CSS + '\n' + skins.kcss() + '\n' + SHOT_CSS.replace('438px', f'{HX - MX}px')
	dc = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Mythic shots</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONTS}
<style>
{css}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1376,"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''
	out = sys.argv[1]
	open(os.path.join(out, 'project', 'MythicShots.dc.html'), 'w', encoding='utf-8').write(dc)
	open(os.path.join(out, 'shots_preview.html'), 'w', encoding='utf-8').write(f'<!doctype html><html><head><meta charset="utf-8">{FONTS}<style>{css}</style></head><body>{body}</body></html>')
	print(h)
