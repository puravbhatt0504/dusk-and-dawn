import json, math, random, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
P = json.load(open(os.path.join(HERE, 'parts.json')))

def stars(seed, n, colours=('#ffffff',), rmax=1.3, box=(0, 0, 330, 190)):
	r = random.Random(seed)
	out = []
	for _ in range(n):
		x = r.uniform(box[0], box[2]); y = r.uniform(box[1], box[3])
		out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r.uniform(0.35, rmax):.2f}" style="fill: {r.choice(colours)};"></circle>')
	return ''.join(out)

def rays(cx, cy, r1, r2lo, r2hi, n, a0=0, a1=360, seed=1):
	r = random.Random(seed)
	d = ''
	for i in range(n):
		a = math.radians(a0 + (a1 - a0) * (i + 0.5) / n)
		r2 = r.uniform(r2lo, r2hi)
		d += f'M{cx + r1 * math.cos(a):.1f} {cy + r1 * math.sin(a):.1f}L{cx + r2 * math.cos(a):.1f} {cy + r2 * math.sin(a):.1f}'
	return d

def noise(id, freq, seed, rgb, a, b, octaves=4, kind='fractalNoise'):
	return (f'<filter id="{id}" x="0" y="0" width="1" height="1"><feTurbulence type="{kind}" baseFrequency="{freq}" numOctaves="{octaves}" seed="{seed}"></feTurbulence>'
		f'<feColorMatrix type="matrix" values="0 0 0 0 {rgb[0]} 0 0 0 0 {rgb[1]} 0 0 0 0 {rgb[2]} {a} 0 0 0 {b}"></feColorMatrix></filter>')

def lin(id, stops, x2=0, y2=1, x1=0, y1=0):
	s = ''.join(f'<stop offset="{o}" style="stop-color: {c}; stop-opacity: {op};"></stop>' for o, c, op in [(t + (1,))[:3] if len(t) == 2 else t for t in stops])
	return f'<linearGradient id="{id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>'

def rad(id, stops, cx=0.5, cy=0.5, r=0.5):
	s = ''.join(f'<stop offset="{o}" style="stop-color: {c}; stop-opacity: {op};"></stop>' for o, c, op in [(t + (1,))[:3] if len(t) == 2 else t for t in stops])
	return f'<radialGradient id="{id}" cx="{cx}" cy="{cy}" r="{r}">{s}</radialGradient>'

FULL = '<rect x="-10" y="-10" width="350" height="210" style="fill: {};"></rect>'
NZ = '<rect x="0" y="0" width="330" height="190" filter="url(#{})" style="fill: #000;"></rect>'
def part(name, style, clip=None):
	c = f' clip-path="url(#c{clip})"' if clip else ''
	return f'<use href="#p{name}" style="{style}"{c}></use>'

SKINS = []
def skin(**k):
	SKINS.append(k)

# ---------------- Legendary ----------------
skin(id='galaxy', name='Galaxy', tier='L', src='Portal Crate', style='Anodized candy · nebula',
	look='Midnight-blue candy coat with cyan and cobalt nebula clouds, star specks and sparkles.',
	hw='Polished silver rings and claws, cyan core.',
	sw=['071226', '1FB5C9', '2F6BFF'], det=('#c9d6e8', '#b8c6da', '#0b1630', '#0b1630', '#5ce1e6'),
	defs=noise('gx1', '0.016', 4, (0.11, 0.85, 0.9), 3.2, -1.45) + noise('gx2', '0.022', 11, (0.18, 0.36, 1), 3, -1.4)
		+ rad('gxc', [(0, '#5ce1e6', 0.45), (1, '#5ce1e6', 0)]),
	art=FULL.format('#071226') + NZ.format('gx2') + NZ.format('gx1')
		+ '<ellipse cx="118" cy="58" rx="64" ry="24" style="fill: url(#gxc);"></ellipse>'
		+ stars(1, 46, ('#ffffff', '#cfefff', '#5ce1e6'))
		+ ''.join(f'<path d="M{x} {y-6}L{x+1.2} {y-1.2}L{x+6} {y}L{x+1.2} {y+1.2}L{x} {y+6}L{x-1.2} {y+1.2}L{x-6} {y}L{x-1.2} {y-1.2}Z" style="fill: #ffffff;"></path>' for x, y in [(96, 48), (150, 74), (232, 58), (40, 64)])
		+ part('Grip', 'fill: #040a16; fill-opacity: .72;'))

def pour():
	d = 'M-10 -10L300 -10L300 46'
	for x, L in [(250, 58), (214, 72), (176, 62), (150, 80), (120, 58), (92, 88), (58, 62), (30, 74)]:
		d += f'L{x+5} 46L{x+4} {L-4}A4 4 0 0 1 {x-4} {L-4}L{x-5} 46'
	return d + 'L-10 46Z'
POUR = pour()
skin(id='molten', name='Molten Gold', tier='L', src='Portal Crate', style='Liquid metal · pour',
	look='Liquid gold poured over black forged steel, running down the sides in drips that still glow orange at the edges.',
	hw='Black rings, gold claws, orange core.',
	sw=['FFD34A', 'FF8A1F', '141110'], det=('#141110', '#ffd34a', '#141110', '#141110', '#ff8a1f'),
	defs=lin('mos', [(0, '#2a2420'), (0.5, '#141110'), (1, '#070605')])
		+ lin('mog', [(0, '#fff6c8'), (0.35, '#ffd34a'), (0.62, '#b86a0a'), (0.8, '#ffcf4a'), (1, '#fff0b0')])
		+ lin('mob', [(0, '#fff6c8'), (0.35, '#ffcf4a'), (0.7, '#b8741a'), (1, '#ffd86a')]),
	art=FULL.format('url(#mos)')
		+ f'<path d="{POUR}" transform="translate(0 2.5)" filter="url(#soft)" style="fill: #ff8a1f;"></path>'
		+ f'<path d="{POUR}" style="fill: url(#mog);"></path>'
		+ ''.join(f'<path d="M{x-1} 48V{L-7}" style="stroke: #ffffff; stroke-width: 1.2; stroke-linecap: round; opacity: .6;"></path>' for x, L in [(214, 72), (150, 80), (92, 88), (30, 74)])
		+ '<ellipse cx="60" cy="34" rx="26" ry="3.5" filter="url(#soft)" style="fill: #ffffff; opacity: .55;"></ellipse>'
		+ part('Barrel', 'fill: url(#mob);') + part('Grip', 'fill: url(#mos);'))

FLAME = 'M4 93Q12 70 18 80Q24 58 32 76Q40 50 48 74Q56 56 62 78Q72 54 80 76Q88 60 96 80Q106 58 114 78Q122 62 130 82Q140 60 148 80Q158 64 166 82Q172 70 178 84L178 100L4 100Z'
SERP = 'M2 66C30 34 58 92 92 60S140 34 150 54'
skin(id='wyrm', name='Wyrmfire', tier='L', src='Portal Crate', style='Custom paint · illustrated',
	look='A red serpent coils the length of the body over a wall of flame and breathes fire down the barrel.',
	hw='Gold rings, black claws, ember core. Scaled grip.',
	sw=['C1121F', 'FFB000', '140404'], det=('#ffb000', '#1a0505', '#140404', '#140404', '#ff5a1f'),
	defs=rad('wyb', [(0, '#8a1a0c'), (1, '#2a0503')], 0.35, 0.4, 0.6)
		+ '<pattern id="wys" width="10" height="8" patternUnits="userSpaceOnUse"><rect width="10" height="8" style="fill: #140404;"></rect><path d="M0 8Q5 0 10 8" style="fill: none; stroke: #7a1208; stroke-width: 1.6;"></path></pattern>',
	art=FULL.format('url(#wyb)')
		+ f'<path d="{FLAME}" style="fill: #ffb000;"></path><path d="{FLAME}" transform="translate(0 7)" style="fill: #ff5a1f;"></path><path d="{FLAME}" transform="translate(0 14)" style="fill: #c1121f;"></path>'
		+ f'<path d="{SERP}" style="fill: none; stroke: #0a0202; stroke-width: 24; stroke-linecap: round;"></path>'
		+ f'<path d="{SERP}" transform="translate(0 -12)" style="fill: none; stroke: #0a0202; stroke-width: 5; stroke-dasharray: 3 6;"></path>'
		+ f'<path d="{SERP}" style="fill: none; stroke: #c1121f; stroke-width: 19; stroke-linecap: round;"></path>'
		+ f'<path d="{SERP}" style="fill: none; stroke: #6a0a06; stroke-width: 19; stroke-dasharray: 1.5 5;"></path>'
		+ f'<path d="{SERP}" transform="translate(0 6)" style="fill: none; stroke: #ffb000; stroke-width: 4;"></path>'
		+ f'<path d="{SERP}" transform="translate(0 -6)" style="fill: none; stroke: #ff6a5a; stroke-width: 2.5; opacity: .8;"></path>'
		+ '<path d="M186 58Q210 44 236 52Q256 40 276 50L276 70Q256 80 236 68Q210 76 186 62Z" style="fill: #ffb000;"></path>'
		+ '<path d="M186 59Q214 52 240 57Q260 52 276 57L276 63Q258 68 240 63Q214 66 186 61Z" style="fill: #fff2a0;"></path>'
		+ '<path d="M146 44L134 28L154 41Z" style="fill: #0a0202;"></path>'
		+ '<path d="M140 44C152 38 168 40 178 48L190 52L178 56L186 62L170 64C158 68 146 64 140 58Z" style="fill: #c1121f; stroke: #0a0202; stroke-width: 2.5; stroke-linejoin: round;"></path>'
		+ '<path d="M178 56L181 59L184 56L187 59" style="fill: none; stroke: #ffffff; stroke-width: 1.2;"></path>'
		+ '<ellipse cx="162" cy="48" rx="3.4" ry="2.2" style="fill: #ffe066;"></ellipse><ellipse cx="163" cy="48" rx="1" ry="2" style="fill: #0a0202;"></ellipse>'
		+ part('Shroud', 'fill: #140404;') + '<path d="M30 31H162" style="stroke: #ffb000; stroke-width: 1;"></path>'
		+ part('Grip', 'fill: url(#wys);'))

skin(id='sunfade', name='Sunfade', tier='L', src='Portal Crate', style='Anodized fade',
	look='Rose to tangerine to gold across the whole gun, with a fine brushed-metal grain.',
	hw='Pale-gold rings and claws, warm white core.',
	sw=['FF4F8A', 'FFA53A', 'FFF0A8'], det=('#fff4d6', '#ffe9b0', '#4a1624', '#4a1624', '#fff4d6'),
	defs=lin('sfg', [(0.1, '#ff3d7f'), (0.32, '#ff6a4a'), (0.5, '#ff9a2a'), (0.68, '#ffc81f'), (0.85, '#ffe680')], x1=0, y1=0.8, x2=1, y2=0.2)
		+ noise('sfb', '0.003 0.5', 2, (1, 1, 1), 0.7, -0.38, 2),
	art=FULL.format('url(#sfg)') + NZ.format('sfb')
		+ '<rect x="0" y="43" width="330" height="5" style="fill: #ffffff; opacity: .22;"></rect><rect x="0" y="72" width="330" height="10" style="fill: #000000; opacity: .08;"></rect>')

BRUSH = ('<filter id="rnbr"><feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" seed="3" result="t"></feTurbulence>'
	'<feDisplacementMap in="SourceGraphic" in2="t" scale="5" xChannelSelector="R" yChannelSelector="G"></feDisplacementMap></filter>')
skin(id='ronin', name='Ronin', tier='L', src='Portal Crate', style='Ink wash',
	look='Rice-paper body painted with ink mountains, a pine branch and a red sun. Black lacquer barrel, red cord wrap on the grip.',
	hw='Red lacquer rings, black claws, red core.',
	sw=['EFE8DA', 'C1121F', '151312'], det=('#c1121f', '#151312', '#151312', '#151312', '#ff3a3a'),
	defs=noise('rnp', '0.9', 5, (0.5, 0.4, 0.3), 0.6, -0.25, 1) + BRUSH
		+ '<pattern id="rnw" width="10" height="10" patternUnits="userSpaceOnUse"><rect width="10" height="10" style="fill: #151312;"></rect><path d="M0 5L5 0L10 5L5 10Z" style="fill: none; stroke: #c1121f; stroke-width: 1.3;"></path></pattern>',
	art=FULL.format('#efe8da') + NZ.format('rnp')
		+ '<circle cx="122" cy="50" r="24" style="fill: #c1121f;"></circle>'
		+ '<path d="M4 93L28 74L40 80L62 60L80 74L96 66L118 82L140 70L160 80L178 72L178 100L4 100Z" filter="url(#rnbr)" style="fill: #9a938a; opacity: .6;"></path>'
		+ '<path d="M4 98L20 84L34 90L52 76L72 92L92 82L112 94L178 86L178 100Z" filter="url(#rnbr)" style="fill: #151312;"></path>'
		+ '<g filter="url(#rnbr)" style="fill: none; stroke: #151312; stroke-linecap: round;"><path d="M2 30C30 34 50 30 74 40M40 33C46 42 52 46 60 48" style="stroke-width: 2.6;"></path>'
		+ '<path d="M58 38l6-6M58 38l8-2M58 38l7 3M72 40l6-5M72 40l7 0M72 40l5 5M30 33l4-6M30 33l7-3M30 33l6 3M60 48l6-3M60 48l6 2" style="stroke-width: 1.5;"></path></g>'
		+ '<rect x="150" y="62" width="12" height="14" style="fill: #c1121f;"></rect><path d="M153 66h6M156 66v8M153 71h6" style="fill: none; stroke: #efe8da; stroke-width: 1.2;"></path>'
		+ part('Barrel', 'fill: #151312;') + part('Shroud', 'fill: #151312;') + part('Grip', 'fill: url(#rnw);'))

skin(id='aurora', name='Aurora', tier='L', src='Spark Crate', style='Custom paint · night sky',
	look='Green, cyan and lime aurora curtains hanging over a mountain horizon under the stars.',
	hw='Frosted teal rings, dark claws, green core.',
	sw=['031018', '3EFFB0', 'B8FF5A'], det=('#9fe8d8', '#0e3440', '#020a0e', '#020a0e', '#3effb0'),
	defs=lin('aus', [(0, '#031018'), (0.7, '#0a2c36'), (1, '#052028')])
		+ lin('au1', [(0, '#3effb0', 0), (0.5, '#3effb0', 0.45), (1, '#3effb0', 1)])
		+ lin('au2', [(0, '#5ce1e6', 0), (0.6, '#5ce1e6', 0.3), (1, '#5ce1e6', 0.85)])
		+ lin('au3', [(0, '#b8ff5a', 0), (1, '#b8ff5a', 0.7)])
		+ '<pattern id="aust" width="4" height="10" patternUnits="userSpaceOnUse"><rect width="1" height="10" style="fill: #ffffff;"></rect></pattern>'
		+ lin('aub', [(0, '#2a6a70'), (0.45, '#0a2228'), (1, '#1c4a52')]),
	art=FULL.format('url(#aus)') + stars(2, 34, ('#dffcff', '#ffffff'), 1.0)
		+ '<path d="M0 78C40 64 80 86 120 70S200 60 260 72L260 18C200 8 120 30 60 16S10 24 0 22Z" style="fill: url(#au1);"></path>'
		+ '<path d="M20 66C70 52 110 72 160 58S240 50 290 60L290 24C230 16 170 34 110 20S40 28 20 28Z" style="fill: url(#au2);"></path>'
		+ '<path d="M60 56C100 48 130 60 170 50L170 28C130 34 100 26 60 32Z" style="fill: url(#au3);"></path>'
		+ '<g filter="url(#glow)" style="fill: none; stroke-width: 1.6;"><path d="M0 78C40 64 80 86 120 70S200 60 260 72" style="stroke: #c8ffe8;"></path><path d="M20 66C70 52 110 72 160 58S240 50 290 60" style="stroke: #bff6ff; opacity: .8;"></path></g>'
		+ '<rect x="0" y="0" width="330" height="190" style="fill: url(#aust); opacity: .1;"></rect>'
		+ '<path d="M0 100L0 84L18 80L30 86L52 78L70 88L96 82L120 90L150 80L178 86L178 100Z" style="fill: #020a0e;"></path>'
		+ part('Barrel', 'fill: url(#aub);') + part('Grip', 'fill: #031014;'))

skin(id='obsidian', name='Obsidian', tier='L', src='Spark Crate', style='Volcanic glass',
	look='Glossy black glass with glowing lava cracks running through it and soft reflections.',
	hw='Gunmetal rings, black claws, orange core.',
	sw=['050505', 'FF7A1A', 'FFB04A'], det=('#2a2a2a', '#0a0a0a', '#000000', '#000000', '#ff7a1a'),
	defs=lin('obg', [(0, '#2e2e2e'), (0.35, '#0b0b0b'), (1, '#020202')])
		+ ('<filter id="obv" x="0" y="0" width="1" height="1"><feTurbulence type="turbulence" baseFrequency="0.03" numOctaves="3" seed="8" result="t"></feTurbulence>'
		'<feColorMatrix in="t" type="matrix" values="0 0 0 0 1 0 0 0 0 0.55 0 0 0 0 0.15 -1 0 0 0 1"></feColorMatrix>'
		'<feComponentTransfer result="v"><feFuncA type="table" tableValues="0 0 0 0 0 0 0 0 0 0 0.2 0.6 1"></feFuncA></feComponentTransfer>'
		'<feGaussianBlur in="v" stdDeviation="2.5" result="g"></feGaussianBlur><feMerge><feMergeNode in="g"></feMergeNode><feMergeNode in="v"></feMergeNode></feMerge></filter>'),
	art=FULL.format('url(#obg)') + NZ.format('obv')
		+ '<path d="M30 20L62 20L22 100L-10 100Z" style="fill: #ffffff; opacity: .07;"></path><path d="M120 20L132 20L92 100L80 100Z" style="fill: #ffffff; opacity: .05;"></path>')

skin(id='dawn', name='Dawnbreaker', tier='L', src='Day 21 login', style='Engraved ivory and gold',
	look='Ivory pearl with a gold-leaf border, an engraved sunrise and rays. Gold barrel, leather grip with gold stitching.',
	hw='Gold rings and claws, warm white core.',
	sw=['FFF4DE', 'F2B53A', '5A3A20'], det=('#f2b53a', '#f2b53a', '#8a5a1a', '#8a5a1a', '#fff4d6'),
	defs=lin('dbg', [(0, '#fffaf0'), (1, '#f0e0c2')]) + lin('dbp', [(0, '#ffe9f0', 0.45), (0.5, '#e6f6ff', 0.4), (1, '#ffffff', 0)], x2=1, y2=1)
		+ rad('dbs', [(0, '#ffe08a'), (1, '#f2b53a')])
		+ lin('dbb', [(0, '#fff0b0'), (0.4, '#f2b53a'), (0.75, '#a8741a'), (1, '#f7cf6a')]),
	art=FULL.format('url(#dbg)') + '<rect x="0" y="0" width="330" height="190" style="fill: url(#dbp);"></rect>'
		+ f'<path d="{rays(96, 93, 40, 70, 120, 15, 192, 348)}" style="fill: none; stroke: #d9a441; stroke-width: 1.3;"></path>'
		+ '<circle cx="96" cy="93" r="36" style="fill: none; stroke: #d9a441; stroke-width: 1;"></circle>'
		+ '<circle cx="96" cy="93" r="28" style="fill: url(#dbs);"></circle>'
		+ part('Shroud', 'fill: url(#dbb);') + '<path d="M34 28c6-8 14-8 18 0s12 8 18 0 12-8 18 0 12 8 18 0 12-8 18 0 12 8 18 0" style="fill: none; stroke: #8a5a1a; stroke-width: 1.2;"></path>'
		+ part('Body', 'fill: none; stroke: #c98a2a; stroke-width: 4;', 'Body')
		+ part('Barrel', 'fill: url(#dbb);') + part('Grip', 'fill: #5a3a20;')
		+ part('Grip', 'fill: none; stroke: #f2b53a; stroke-width: 2.4; stroke-dasharray: 3 3;', 'Grip'))

ARA = ('<pattern id="cra" width="28" height="28" patternUnits="userSpaceOnUse"><g style="fill: none; stroke: #c9973a; stroke-width: 1.1; stroke-linecap: round;">'
	'<path d="M14 2C20 6 20 12 14 14C8 16 8 22 14 26"></path><path d="M14 14C18 12 22 14 22 18C22 21 19 22 18 20"></path><path d="M14 14C10 12 6 14 6 10C6 7 9 6 10 8"></path>'
	'<path d="M0 0C4 2 4 6 0 8M28 0C24 2 24 6 28 8M0 28C4 26 4 22 0 20M28 28C24 26 24 22 28 20"></path></g>'
	'<path d="M2 14C6 10 10 12 8 16C6 18 4 16 2 14Z" style="fill: #c9973a;"></path><path d="M26 14C22 10 18 12 20 16C22 18 24 16 26 14Z" style="fill: #c9973a;"></path></pattern>')
# ---------------- Mythic (custom models, v3) ----------------
def piece(d, fill, cls='', rule=''):
	fr = ' fill-rule: evenodd;' if rule else ''
	c = f' class="{cls}"' if cls else ''
	return (f'<path{c} d="{d}" style="fill: {fill};{fr}"></path>'
		f'<path d="{d}" style="fill: url(#shade);{fr}"></path>'
		f'<path d="{d}" style="fill: none; stroke: #000000; stroke-opacity: .55; stroke-width: 1.1; stroke-linejoin: round;"></path>')

def star4(cx, cy, R, r, rot=0):
	pts = []
	for i in range(8):
		a = math.radians(rot + i * 45 - 90)
		rr = R if i % 2 == 0 else r
		pts.append(f'{cx + rr * math.cos(a):.1f} {cy + rr * math.sin(a):.1f}')
	return 'M' + 'L'.join(pts) + 'Z'

def helix(phase):
	d = ''; pen = False
	for i in range(0, 97):
		x = 130 + i * 2
		h = (9 - (x - 128) / 194 * 5.8) * 0.9
		t = (x - 128) / 8 + phase
		y = 100 + h * math.sin(t)
		front = math.cos(t) > 0
		if front:
			d += ('L' if pen else 'M') + f'{x} {y:.1f}'
		pen = front
	return d

# Crown: royal hand-cannon
CW_SLIDE = 'M44 34H300L326 40L334 52V80H44L36 72V42Z'
CW_GRIP = 'M92 98H152L134 196Q132 204 122 204H58Q48 204 50 194L72 106Z'
CW_PANEL = 'M100 110H142L128 190H66Z'
CW_FRAME = 'M86 80H316V94L302 102H206L200 98H150L124 104H92Z'
CW_GUARD = 'M150 98H202Q208 98 206 106L200 130Q198 138 188 138H160Q146 138 146 126ZM158 104H194L189 124Q187 130 181 130H165Q156 130 156 122Z'
skin(id='crown', name='Crown', tier='M', src='Portal Crate', style='Custom model · royal hand-cannon',
	look='A heavy hand-cannon in black lacquer and gold arabesque, with a gold frame and trigger guard and a crowned medallion on the grip.',
	hw='New mesh. A gold crown floats above the rear sight and turns; the gold seam along the slide glows.',
	sw=['0B0A08', 'FFD24A', 'FF2E4D'], det=None,
	defs=lin('cwb', [(0, '#2a241c'), (1, '#0b0a08')]) + lin('cwg', [(0, '#fff1b8'), (0.4, '#ffd24a'), (0.8, '#a8741a'), (1, '#e8b84a')])
		+ ARA.replace('id="cra"', 'id="cwa"')
		+ f'<clipPath id="cwsc"><path d="{CW_SLIDE}"></path></clipPath><clipPath id="cwpc"><path d="{CW_PANEL}"></path></clipPath>',
	model=piece('M28 40L44 36V58L32 56Z', '#0b0a08')
		+ piece(CW_GRIP, 'url(#cwb)')
		+ f'<g clip-path="url(#cwpc)"><rect x="60" y="100" width="90" height="100" style="fill: #0b0a08;"></rect><rect x="60" y="100" width="90" height="100" style="fill: url(#cwa);"></rect></g>'
		+ f'<path d="{CW_PANEL}" style="fill: none; stroke: #ffd24a; stroke-width: 1.6;"></path>'
		+ '<circle cx="110" cy="150" r="15" style="fill: #0b0a08; stroke: url(#cwg); stroke-width: 2.4;"></circle>'
		+ '<path d="M101 155L99 143L105 148L110 139L115 148L121 143L119 155Z" style="fill: url(#cwg);"></path><circle cx="110" cy="158.5" r="2" style="fill: #ff2e4d;"></circle>'
		+ piece(CW_FRAME, 'url(#cwg)') + '<path d="M212 97H298" style="stroke: #6a4a12; stroke-width: 3; stroke-dasharray: 4 4;"></path>'
		+ piece(CW_GUARD, 'url(#cwg)', rule=1)
		+ piece('M172 104Q166 116 172 126L177 126Q173 115 178 104Z', '#0b0a08')
		+ piece(CW_SLIDE, 'url(#cwb)')
		+ '<g clip-path="url(#cwsc)"><rect x="30" y="30" width="310" height="60" style="fill: url(#cwa); opacity: .9;"></rect></g>'
		+ '<path d="M56 44V74M62 44V74M68 44V74M74 44V74M80 44V74M86 44V74" style="stroke: #c9973a; stroke-width: 1.8;"></path>'
		+ '<rect x="190" y="45" width="56" height="13" rx="2" style="fill: #050403; stroke: #ffd24a; stroke-width: 1;"></rect>'
		+ '<rect x="250" y="62" width="66" height="11" style="fill: #0b0a08; stroke: #c9973a; stroke-width: .7;"></rect>'
		+ '<text x="255" y="70.5" style="font-family: \'Barlow Condensed\', sans-serif; font-weight: 700; font-size: 8px; letter-spacing: 2px; fill: #ffd24a;">SOVEREIGN</text>'
		+ piece('M60 28H318V34H60Z', 'url(#cwg)') + piece('M306 18H316L320 28H304Z', 'url(#cwg)') + piece('M50 18H66V28H48Z', 'url(#cwg)')
		+ '<path class="pulse" d="M44 79.5H334" filter="url(#glow)" style="stroke: #ffd24a; stroke-width: 1.6;"></path>'
		+ '<circle class="pulse" cx="340" cy="62" r="7" filter="url(#soft)" style="fill: #ffd24a;"></circle>'
		+ '<g class="bob"><ellipse cx="85" cy="12" rx="30" ry="4" filter="url(#soft)" style="fill: #ffd24a; opacity: .55;"></ellipse>'
		+ '<g class="prot"><path d="M62 6L58 -16L72 -6L85 -24L98 -6L112 -16L108 6Z" style="fill: url(#cwg); stroke: #8a5a10; stroke-width: .8; stroke-linejoin: round;"></path>'
		+ '<rect x="61" y="6" width="48" height="6" style="fill: url(#cwg);"></rect><circle cx="72" cy="9" r="1.8" style="fill: #ff2e4d;"></circle><circle cx="85" cy="9" r="1.8" style="fill: #5ce1e6;"></circle><circle cx="98" cy="9" r="1.8" style="fill: #ff2e4d;"></circle></g></g>')

# Starforged: astral wand
SW_HANDLE = 'M46 87Q56 84 70 85L128 91V109L70 115Q56 116 46 113Z'
SW_SHAFT = 'M128 91L322 96.8Q331 100 322 103.2L128 109Z'
skin(id='star', name='Starforged', tier='M', src='Spark Crate', style='Custom model · astral wand',
	look='A long navy wand wrapped in a gold spiral, carved with constellations, with a star-sapphire pommel in a gold cage.',
	hw='New mesh. No gem on the tip: a four-point star floats ahead of it, turning, with tiny stars orbiting.',
	sw=['0A1630', 'FFD24A', '8FD0FF'], det=None,
	defs=rad('swo', [(0, '#ffffff'), (0.35, '#8fd0ff'), (0.7, '#2f6bff'), (1, '#0a1630')], 0.4, 0.38, 0.6)
		+ lin('swn', [(0, '#24479a'), (0.5, '#0f2248'), (1, '#050b1a')]) + lin('sws', [(0, '#1d3a7a'), (1, '#060c1c')])
		+ lin('swg', [(0, '#fff1b8'), (0.4, '#ffd24a'), (0.8, '#a8741a'), (1, '#e8b84a')])
		+ rad('swh', [(0, '#ffe9a8', 0.75), (1, '#ffe9a8', 0)])
		+ f'<clipPath id="swhc"><path d="{SW_HANDLE}"></path></clipPath>',
	model='<g transform="rotate(-9 190 100)">'
		+ piece('M36 90L46 92V108L36 110Z', 'url(#swg)')
		+ '<circle cx="24" cy="100" r="15" filter="url(#glow)" style="fill: url(#swo);"></circle>'
		+ '<ellipse cx="24" cy="100" rx="15" ry="6" style="fill: none; stroke: url(#swg); stroke-width: 1.8;"></ellipse><ellipse cx="24" cy="100" rx="6" ry="15" style="fill: none; stroke: url(#swg); stroke-width: 1.4;"></ellipse>'
		+ piece(SW_HANDLE, 'url(#swn)')
		+ '<g clip-path="url(#swhc)"><path d="M70 84L76 116M88 84L94 116M102 84L108 116M114 84L120 116" style="stroke: #050b1a; stroke-width: 2; opacity: .7;"></path>'
		+ '<rect x="62" y="80" width="5" height="40" style="fill: url(#swg);"></rect><rect x="96" y="80" width="3" height="40" style="fill: url(#swg);"></rect><rect x="121" y="80" width="7" height="40" style="fill: url(#swg);"></rect><circle cx="82" cy="100" r="3" style="fill: #8fd0ff; stroke: url(#swg); stroke-width: 1;"></circle><circle cx="110" cy="100" r="2.6" style="fill: #8fd0ff; stroke: url(#swg); stroke-width: 1;"></circle></g>'
		+ ''.join(f'<circle class="tw d{i % 6 + 1}" cx="{x}" cy="{y}" r="1.1" style="fill: #ffd24a;"></circle>' for i, (x, y) in enumerate([(74, 92), (90, 108), (104, 92), (116, 108)]))
		+ piece(SW_SHAFT, 'url(#sws)')
		+ f'<path d="{helix(0)}" style="fill: none; stroke: #ffd24a; stroke-width: 1.6; stroke-linecap: round;"></path>'
		+ f'<path d="{helix(math.pi)}" style="fill: none; stroke: #fff4d6; stroke-width: .8; stroke-linecap: round; opacity: .8;"></path>'
		+ piece('M318 96L336 89L328 98Z', 'url(#swg)') + piece('M318 104L336 111L328 102Z', 'url(#swg)')
		+ '<circle cx="358" cy="100" r="24" style="fill: url(#swh);"></circle>'
		+ '<ellipse cx="358" cy="100" rx="28" ry="9" style="fill: none; stroke: #ffd24a; stroke-width: .7; opacity: .45;"></ellipse>'
		+ f'<g class="spin" filter="url(#glow)"><path d="{star4(358, 100, 17, 3.6)}" style="fill: #ffffff;"></path><path d="{star4(358, 100, 9, 2.4, 45)}" style="fill: #ffd24a;"></path></g>'
		+ '<g transform="translate(358 100) scale(1 0.32)"><g class="spinfast"><circle cx="28" cy="0" r="2.6" style="fill: #ffd24a;"></circle><circle cx="-28" cy="0" r="2" style="fill: #ffffff;"></circle><circle cx="0" cy="28" r="2.2" style="fill: #8fd0ff;"></circle><circle cx="0" cy="-28" r="1.8" style="fill: #ffffff;"></circle></g></g>'
		+ ''.join(f'<circle class="p drift d{i + 1}" cx="{x}" cy="{y}" r="1.2" style="fill: #fff4d6;"></circle>' for i, (x, y) in enumerate([(340, 86), (372, 112), (350, 118), (378, 90)]))
		+ '</g>')

# Prism: faceted crystal
def facets(pts, inner, tris, seed):
	pal = ['#ffffff', '#d4e9ff', '#f3fbff', '#bcd4ee', '#e8f8ff', '#d2f5e6', '#ffe8de', '#c8dcf4']
	r = random.Random(seed); out = ''
	P2 = dict(pts); P2.update(inner)
	for t in tris.split():
		a, b, c = (P2[k] for k in t)
		out += f'<path d="M{a[0]} {a[1]}L{b[0]} {b[1]}L{c[0]} {c[1]}Z" style="fill: {r.choice(pal)}; stroke: #ffffff; stroke-width: .7; stroke-linejoin: round;"></path>'
	return out
PZ_REAR = dict(A=(30, 60), B=(60, 48), C=(150, 52), D=(156, 80), E=(150, 110), F=(60, 112), G=(26, 92))
PZ_FRONT = dict(H=(190, 60), I=(300, 64), J=(338, 79), K=(300, 96), L=(190, 98), M=(182, 80))
PZ_GRIP = dict(N=(70, 112), O=(122, 110), T=(104, 196), U=(56, 192))
def poly(pts):
	return 'M' + 'L'.join(f'{x} {y}' for x, y in pts.values()) + 'Z'
PZ_SPEC = ''.join(f'<path d="M182 80L338 {68 + i * 4}L338 {72 + i * 4}Z" style="fill: {c};"></path>' for i, c in enumerate(['#ff4d4d', '#ff9a2a', '#ffe066', '#3effb0', '#5ce1e6', '#4b9bff']))
skin(id='prism', name='Prism', tier='M', src='Portal Crate', style='Custom model · crystal',
	look='The whole gun cut from faceted crystal on a silver spine, with a holographic shimmer across every facet.',
	hw='New mesh. A prism floats in the gap mid-gun, turning, and splits a white beam into a spectrum down the barrel.',
	sw=['F5F6FA', 'A8E8FF', 'FFE066'], det=None,
	defs=lin('pzh', [(0, '#ff9ab5'), (0.25, '#ffe08a'), (0.5, '#9dffcf'), (0.75, '#8fe0ff'), (1, '#ffb89a')], x2=1, y2=1)
		+ lin('pzs', [(0, '#ffffff'), (0.5, '#9aa8bb'), (1, '#e8eef6')])
		+ f'<clipPath id="pzfc"><path d="{poly(PZ_FRONT)}"></path></clipPath>',
	model=facets(PZ_GRIP, {'V': (88, 150)}, 'NOV OTV TUV UNV', 3)
		+ f'<path d="{poly(PZ_GRIP)}" style="fill: url(#pzh); opacity: .35;"></path>'
		+ piece('M40 42H300L310 48L300 52H40Z', 'url(#pzs)')
		+ facets(PZ_REAR, {'P': (90, 78), 'Q': (126, 72)}, 'ABP BCQ BQP CDQ DEQ QEP EFP FGP GAP', 1)
		+ f'<path d="{poly(PZ_REAR)}" style="fill: url(#pzh); opacity: .5;"></path>'
		+ facets(PZ_FRONT, {'R': (240, 76), 'S': (290, 80)}, 'HIR IJS ISR JKS KLR KRS LMR MHR', 2)
		+ f'<path d="{poly(PZ_FRONT)}" style="fill: url(#pzh); opacity: .5;"></path>'
		+ f'<g clip-path="url(#pzfc)" class="pulse" style="opacity: .85;">{PZ_SPEC}</g>'
		+ ''.join(f'<path d="{poly(p)}" style="fill: url(#shade); stroke: #6f86a6; stroke-width: 1.3; stroke-linejoin: round;"></path>' for p in (PZ_GRIP, PZ_REAR, PZ_FRONT))
		+ '<path d="M140 79H160" filter="url(#glow)" style="stroke: #ffffff; stroke-width: 2.4;"></path>'
		+ '<g class="bob"><g class="prot"><path d="M168 58L188 96H148Z" filter="url(#glow)" style="fill: #ffffff; opacity: .95; stroke: #bff6ff; stroke-width: 1;"></path>'
		+ '<path d="M168 66L180 90H156Z" style="fill: url(#pzh); opacity: .8;"></path></g></g>'
		+ '<circle class="pulse" cx="338" cy="79" r="6" filter="url(#soft)" style="fill: #ffffff;"></circle>'
		+ ''.join(f'<circle class="tw d{i + 1}" cx="{x}" cy="{y}" r="1.3" style="fill: {c};"></circle>' for i, (x, y, c) in enumerate([(70, 66, '#4b9bff'), (120, 96, '#3effb0'), (232, 70, '#ffb020'), (280, 88, '#ff4d4d'), (90, 160, '#5ce1e6')])))

# Void: singularity between floating plates
VD_REAR = 'M30 56L60 44H132L140 60V100L132 112H64L34 102Z'
VD_GRIP = 'M64 112H118L100 196H46Z'
VD_FRONT = 'M204 58L214 50H300L330 66V92L300 104H214L204 98Z'
skin(id='void', name='Void', tier='M', src='Portal Crate', style='Custom model · singularity',
	look='Black armour plates with red edge lights, held apart around a black hole with a glowing accretion disc.',
	hw='New mesh. The plates drift in and out like breathing; sparks spiral into the singularity.',
	sw=['07060A', 'FF2E4D', 'FFB020'], det=None,
	defs=lin('vdp', [(0, '#221a20'), (1, '#060508')]) + lin('vdr', [(0, '#ff2e4d'), (0.5, '#ffb020'), (1, '#ff2e4d')], x2=1, y2=0)
		+ rad('vdo', [(0.3, '#ff2e4d', 0.55), (1, '#ff2e4d', 0)]),
	model='<circle cx="170" cy="80" r="60" style="fill: url(#vdo);"></circle>'
		+ '<g class="brL">' + piece(VD_GRIP, 'url(#vdp)') + piece(VD_REAR, 'url(#vdp)')
		+ '<path d="M44 70H128M44 90H128M86 112L76 190" style="stroke: #2e242c; stroke-width: 1;"></path>'
		+ '<path class="pulse" d="M48 62H96L104 70H124M48 98H92L100 90H124M70 120L64 160L70 176" filter="url(#glow)" style="fill: none; stroke: #ff2e4d; stroke-width: 1;"></path>'
		+ '<path d="M132 46L140 60V100L132 112" filter="url(#glow)" style="fill: none; stroke: #ff2e4d; stroke-width: 1.6;"></path></g>'
		+ '<g class="brR">' + piece('M296 52L358 56L340 68L300 64Z', 'url(#vdp)') + piece('M296 104L358 100L340 88L300 92Z', 'url(#vdp)') + piece(VD_FRONT, 'url(#vdp)')
		+ '<path d="M220 70H300M220 88H300" style="stroke: #2e242c; stroke-width: 1;"></path>'
		+ '<path class="pulse d3" d="M220 62H256L264 70H296M220 96H250L258 88H296" filter="url(#glow)" style="fill: none; stroke: #ff2e4d; stroke-width: 1;"></path>'
		+ '<path d="M214 50L204 58V98L214 104" filter="url(#glow)" style="fill: none; stroke: #ff2e4d; stroke-width: 1.6;"></path>'
		+ '<circle class="pulse" cx="342" cy="78" r="6" filter="url(#soft)" style="fill: #ff2e4d;"></circle></g>'
		+ '<g class="brU">' + piece('M118 40Q170 6 222 40L214 48Q170 20 126 48Z', 'url(#vdp)') + '</g>'
		+ '<g class="brD">' + piece('M126 118Q170 140 214 118L218 126Q170 152 122 126Z', 'url(#vdp)') + '</g>'
		+ '<g transform="rotate(-12 170 80)"><ellipse cx="170" cy="80" rx="50" ry="10" filter="url(#glow)" style="fill: none; stroke: url(#vdr); stroke-width: 5;"></ellipse>'
		+ '<circle cx="170" cy="80" r="20" style="fill: #000000;"></circle><circle cx="170" cy="80" r="21.5" style="fill: none; stroke: #ffb020; stroke-width: 1.2;"></circle>'
		+ '<path d="M120 80A50 10 0 0 0 220 80" filter="url(#glow)" style="fill: none; stroke: url(#vdr); stroke-width: 5;"></path></g>'
		+ '<path class="flow" d="M140 70Q150 62 156 72M184 92Q194 100 204 90" filter="url(#glow)" style="fill: none; stroke: #ff2e4d; stroke-width: 1.2;"></path>'
		+ ''.join(f'<circle class="suck k{i + 1}" cx="170" cy="80" r="1.6" style="fill: {c};"></circle>' for i, c in enumerate(['#ffb020', '#ff2e4d', '#ffffff', '#ffb020'])))

# Solar Flare: sun cannon
SO_BODY = 'M30 62Q34 46 52 44H200L232 54H318L336 62V90L318 98H232L200 108H52Q34 106 30 92Z'
skin(id='solar', name='Solar Flare', tier='M', src='Spark Crate', style='Custom model · sun cannon',
	look='White ceramic and orange enamel with a live sun behind a gold window and glowing heat fins along the barrel.',
	hw='New mesh. Two gold gyro rings spin round the sun; plasma loops rise off the window.',
	sw=['F3EEE6', 'FF7A1A', 'FFD24A'], det=None,
	defs=lin('soc', [(0, '#ffffff'), (0.5, '#e9e4dc'), (1, '#b9b1a6')]) + lin('soe', [(0, '#ff7a1a'), (1, '#c2300a')])
		+ lin('sog', [(0, '#fff1b8'), (0.4, '#ffd24a'), (0.8, '#a8741a'), (1, '#e8b84a')])
		+ rad('sos', [(0, '#fff6c8'), (0.3, '#ffd04a'), (0.7, '#ff7a1a'), (1, '#c2300a')])
		+ noise('sor', '0.16', 13, (0.6, 0.1, 0), 1.6, -0.82, 2)
		+ f'<clipPath id="sobc"><path d="{SO_BODY}"></path></clipPath><clipPath id="sosc"><circle cx="112" cy="74" r="21"></circle></clipPath>',
	model=piece('M60 106H122L106 196H48Z', 'url(#soc)') + piece('M70 116H114L102 186H60Z', 'url(#soe)')
		+ piece('M138 44L148 30H212L222 44Z', 'url(#sog)')
		+ piece(SO_BODY, 'url(#soc)')
		+ '<g clip-path="url(#sobc)"><rect x="20" y="88" width="330" height="24" style="fill: url(#soe);"></rect><path d="M20 88H340" style="stroke: #ffd24a; stroke-width: 1.4;"></path><path d="M40 50H200L232 60H330" style="fill: none; stroke: #ffd24a; stroke-width: 1.2;"></path><path d="M160 46V106M200 46V106M232 56V96" style="stroke: #9a9188; stroke-width: .8;"></path></g>'
		+ ''.join(f'<rect x="{x}" y="52" width="7" height="48" style="fill: #2a1a10;"></rect><rect class="pulse d{i + 1}" x="{x + 2.5}" y="56" width="2" height="40" filter="url(#glow)" style="fill: #ff8a1f;"></rect>' for i, x in enumerate(range(244, 316, 12)))
		+ piece('M336 62L352 56L346 68Z', 'url(#sog)') + piece('M336 76L356 76L342 82Z', 'url(#sog)') + piece('M336 90L352 96L346 84Z', 'url(#sog)')
		+ f'<path d="{rays(112, 74, 30, 36, 40, 24, 0, 360, 2)}" style="fill: none; stroke: #c9973a; stroke-width: 1.2;"></path>'
		+ '<circle cx="112" cy="74" r="27" style="fill: #1a0d05; stroke: url(#sog); stroke-width: 3;"></circle>'
		+ '<circle cx="112" cy="74" r="21" filter="url(#glow)" style="fill: url(#sos);"></circle>'
		+ '<g clip-path="url(#sosc)"><rect x="86" y="48" width="52" height="52" filter="url(#sor)" style="fill: #000;"></rect></g>'
		+ '<circle class="gyx" cx="112" cy="74" r="32" style="fill: none; stroke: #ffd24a; stroke-width: 2.4;"></circle>'
		+ '<circle class="gyy" cx="112" cy="74" r="35" style="fill: none; stroke: #ffe9a8; stroke-width: 1.4;"></circle>'
		+ '<g filter="url(#glow)" style="fill: none; stroke-linecap: round;"><path class="flare" d="M96 50C92 24 124 22 122 48" style="stroke: #fff2b0; stroke-width: 2.6;"></path><path class="flare d3" d="M118 52C122 34 144 34 140 56" style="stroke: #ffd86a; stroke-width: 2;"></path></g>'
		+ '<circle class="pulse" cx="350" cy="76" r="8" filter="url(#soft)" style="fill: #ffb020;"></circle>')

# Eclipse: gold-hilted blade-gun
EC_BLADE = 'M24 76L60 58L250 54L302 64L322 77L302 90L250 100L60 96Z'
EC_GRIP = 'M76 106H118L110 168Q108 174 102 174H82Q76 174 76 168Z'
skin(id='eclipse', name='Eclipse', tier='M', src='Wheel jackpot', style='Custom model · gold-hilted blade',
	look='A long black blade-gun with gold filigree, a sword-style crossguard and pommel, and a gold corona at the muzzle.',
	hw='New mesh. The corona turns round a black moon with a diamond-ring flash; three gold shards float above the blade.',
	sw=['050505', 'FFC21A', 'FFF4D6'], det=None,
	defs=lin('ecb', [(0, '#2c2c2c'), (0.45, '#0a0a0a'), (1, '#000000')]) + lin('ecg', [(0, '#fff1b8'), (0.4, '#ffc21a'), (0.8, '#8a5a0a'), (1, '#e8b84a')])
		+ rad('ecc', [(0, '#ffc21a', 0.6), (1, '#ffc21a', 0)])
		+ '<pattern id="ecw" width="10" height="10" patternUnits="userSpaceOnUse"><rect width="10" height="10" style="fill: #0a0a0a;"></rect><path d="M0 5L5 0L10 5L5 10Z" style="fill: none; stroke: #ffc21a; stroke-width: 1.1;"></path></pattern>',
	model=piece(EC_GRIP, 'url(#ecw)') + piece('M86 174H108V182H86Z', 'url(#ecg)')
		+ '<circle cx="97" cy="189" r="8" style="fill: url(#ecg); stroke: #000000; stroke-opacity: .5;"></circle><circle cx="97" cy="189" r="3" style="fill: #000000;"></circle>'
		+ piece('M92 58L128 34H204L244 56Z', 'url(#ecb)') + '<path d="M92 58L128 34H204L244 56" style="fill: none; stroke: url(#ecg); stroke-width: 1.6;"></path>'
		+ piece(EC_BLADE, 'url(#ecb)')
		+ '<path d="M70 66c10-8 20-8 28 0s18 8 28 0 18-8 28 0 18 8 28 0 18-8 28 0 18 8 28 0" style="fill: none; stroke: #ffc21a; stroke-width: 1; opacity: .85;"></path>'
		+ '<path d="M70 88c10 8 20 8 28 0s18-8 28 0 18 8 28 0 18-8 28 0 18 8 28 0 18-8 28 0" style="fill: none; stroke: #ffc21a; stroke-width: 1; opacity: .85;"></path>'
		+ '<path class="pulse" d="M60 77H304" filter="url(#glow)" style="stroke: #ffc21a; stroke-width: 1.6;"></path>'
		+ piece('M62 94H130L138 106H54Z', 'url(#ecg)')
		+ '<ellipse cx="346" cy="77" rx="22" ry="62" style="fill: url(#ecc);"></ellipse>'
		+ '<g transform="translate(346 77) scale(0.36 1)"><circle cx="0" cy="0" r="27" style="fill: #000000;"></circle>'
		+ f'<g class="spinmid"><circle cx="0" cy="0" r="34" style="fill: none; stroke: #ffc21a; stroke-width: 4;"></circle><path d="{rays(0, 0, 36, 44, 60, 40, 0, 360, 5)}" style="fill: none; stroke: #ffc21a; stroke-width: 1.6; opacity: .8;"></path>'
		+ '<circle cx="24" cy="-24" r="5" filter="url(#glow)" style="fill: #ffffff;"></circle></g></g>'
		+ ''.join(f'<g class="bob d{i * 2 + 1}"><path d="M{x} 24L{x + 6} 4L{x + 12} 24L{x + 6} 30Z" filter="url(#glow)" style="fill: url(#ecg);"></path></g>' for i, x in enumerate([124, 156, 188]))
		+ ''.join(f'<circle class="p drift d{i + 1}" cx="{x}" cy="{y}" r="1.1" style="fill: #ffe9a8;"></circle>' for i, (x, y) in enumerate([(330, 30), (360, 120), (300, 40), (370, 60)])))


# ---------------- page ----------------
TIER = {'L': ('Legendary', '#ffc23a', 'rgba(255,194,58,.30)'), 'M': ('Mythic', '#ff4f7a', 'rgba(255,79,122,.30)')}
PAINT = ['Body', 'Shroud', 'Grip', 'Barrel']

def shared_defs():
	paths = ''.join(f'<path id="p{n}" d="{d}"></path>' for n, d in P.items())
	clips = '<clipPath id="cPaint">' + ''.join(f'<use href="#p{n}"></use>' for n in PAINT) + '</clipPath>'
	clips += ''.join(f'<clipPath id="c{n}"><use href="#p{n}"></use></clipPath>' for n in PAINT)
	shade = lin('shade', [(0, '#ffffff', 0.32), (0.22, '#ffffff', 0), (0.58, '#000000', 0), (1, '#000000', 0.5)])
	filt = ('<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="2.5" result="b"></feGaussianBlur><feMerge><feMergeNode in="b"></feMergeNode><feMergeNode in="SourceGraphic"></feMergeNode></feMerge></filter>'
		'<filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="3"></feGaussianBlur></filter>'
		'<filter id="blur6" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="6"></feGaussianBlur></filter>')
	details = ('<g id="details"><use href="#pVents" style="fill: var(--vent);"></use><use href="#pRings" style="fill: var(--ring);"></use>'
		'<use href="#pProngs" style="fill: var(--prong);"></use><use href="#pSight" style="fill: var(--sight);"></use>'
		'<circle cx="298" cy="60" r="16" filter="url(#blur6)" style="fill: var(--core); opacity: .7;"></circle><use href="#pCore" style="fill: var(--core);"></use></g>')
	shadeall = ('<g id="shadeAll">' + ''.join(f'<use href="#p{n}" style="fill: url(#shade);"></use>' for n in ['Grip', 'Body', 'Shroud', 'Barrel', 'Rings', 'Prongs'])
		+ '<path d="M18 34C60 30 120 29 172 40" clip-path="url(#cBody)" style="fill: none; stroke: #ffffff; stroke-opacity: .4; stroke-width: 2;"></path>'
		+ '<g style="fill: none; stroke: #000000; stroke-opacity: .55; stroke-width: 1.1; stroke-linejoin: round;">'
		+ ''.join(f'<use href="#p{n}"></use>' for n in ['Grip', 'Body', 'Shroud', 'Barrel', 'Rings', 'Prongs', 'Sight']) + '</g></g>')
	return f'<svg class="hide" aria-hidden="true"><defs>{paths}{clips}{shade}{filt}{details}{shadeall}</defs></svg>'

def svg(s):
	if s.get('model'):
		return f'''<svg viewBox="-20 -34 400 254" role="img" aria-label="{s['name']}, a custom gun model">
<defs>{s['defs']}</defs>
<ellipse cx="185" cy="214" rx="160" ry="7" filter="url(#soft)" style="fill: #000000; opacity: .55;"></ellipse>
{s['model']}
</svg>'''
	return f'''<svg viewBox="-24 -14 372 214" role="img" aria-label="{s['name']} finish on the Portal Gun">
<defs>{s['defs']}</defs>
<ellipse cx="160" cy="196" rx="150" ry="7" filter="url(#soft)" style="fill: #000000; opacity: .55;"></ellipse>
<g clip-path="url(#cPaint)">{s['art']}</g>
<use href="#details" class="k-{s['id']}"></use>
<use href="#shadeAll"></use>
</svg>'''

def card(s):
	tier, col, glow = TIER[s['tier']]
	sws = ''.join(f'<span><i style="background: #{h.lower()};"></i>{h}</span>' for h in s['sw'])
	return f'''<article class="card">
<div class="bar" style="background: {col};"></div>
<div class="stage{' tall' if s.get('model') else ''}" style="background: radial-gradient(ellipse at 50% 108%, {glow} 0%, rgba(0,0,0,0) 55%), radial-gradient(ellipse at 50% 40%, #2b313c 0%, #181c23 60%, #101318 100%);">
{svg(s)}
</div>
<div class="info">
<div><p class="wpn">{'Custom model' if s.get('model') else 'Portal Gun'}</p><h2 class="name">{s['name']}</h2><p class="tag" style="color: {col};">{tier} · {s['src']}</p>
<div class="sw">{sws}</div></div>
<div class="rows">
<p class="row"><b>Style</b> {s['style']}</p>
<p class="row"><b>Look</b> {s['look']}</p>
<p class="row"><b>{'Model' if s.get('model') else 'Parts'}</b> {s['hw']}</p>
</div>
</div>
</article>'''

CSS = '''body{margin:0;background:#0d0f13}
a{color:#5ce1e6}a:hover{color:#f3f1ec}
.root{font-family:Barlow,system-ui,sans-serif;color:#f3f1ec}
.hide{position:absolute;width:0;height:0;overflow:hidden}
.kicker{margin:0 0 6px;font-size:12px;font-weight:600;letter-spacing:.14em;text-transform:uppercase}
.h1{margin:0;font-family:'Barlow Condensed',sans-serif;font-weight:700;font-size:64px;line-height:.95;text-transform:uppercase}
.note{margin:0;max-width:560px;font-size:15px;line-height:22px;color:#9099a6}
.card{background:#161a21;clip-path:polygon(0 0,calc(100% - 14px) 0,100% 14px,100% 100%,0 100%);display:flex;flex-direction:column}
.bar{height:4px}
.stage{height:320px}.stage.tall{height:380px}
.p{transform-box:fill-box;transform-origin:center}
.bob{animation:bob 3s ease-in-out infinite}
.spin{transform-box:fill-box;transform-origin:center;animation:spin 14s linear infinite}
.spinmid{transform-box:fill-box;transform-origin:center;animation:spin 9s linear infinite}
.spinfast{transform-box:fill-box;transform-origin:center;animation:spin 4s linear infinite}
.pulse{animation:pulse 2.2s ease-in-out infinite}
.tw{animation:tw 2.4s ease-in-out infinite}
.drift{animation:drift 3.4s ease-out infinite}
.prot{transform-box:fill-box;transform-origin:center;animation:prot 4s ease-in-out infinite}
.gyx{transform-box:fill-box;transform-origin:center;animation:gyx 3.2s linear infinite}
.gyy{transform-box:fill-box;transform-origin:center;animation:gyy 4.4s linear infinite}
.brL{animation:brL 3.6s ease-in-out infinite}.brR{animation:brR 3.6s ease-in-out infinite}.brU{animation:brU 3.6s ease-in-out infinite}.brD{animation:brD 3.6s ease-in-out infinite}
.suck{transform-box:fill-box;transform-origin:center;animation:suck 2.4s ease-in infinite}
.flare{transform-box:fill-box;transform-origin:50% 100%;animation:flare 2.6s ease-out infinite}
.flow{stroke-dasharray:6 10;animation:flow 1s linear infinite}
@keyframes bob{0%,100%{transform:translateY(0)}50%{transform:translateY(-5px)}}
@keyframes spin{to{transform:rotate(360deg)}}
@keyframes pulse{0%,100%{opacity:.45}50%{opacity:1}}
@keyframes tw{0%,100%{opacity:.15}50%{opacity:1}}
@keyframes drift{0%{transform:translate(0,0);opacity:0}30%{opacity:1}100%{transform:translate(14px,-16px);opacity:0}}
@keyframes prot{0%,100%{transform:scaleX(1)}50%{transform:scaleX(.2)}}
@keyframes gyx{0%{transform:scaleX(1)}25%{transform:scaleX(.08)}50%{transform:scaleX(-1)}75%{transform:scaleX(-.08)}100%{transform:scaleX(1)}}
@keyframes gyy{0%{transform:scaleY(1)}25%{transform:scaleY(.08)}50%{transform:scaleY(-1)}75%{transform:scaleY(-.08)}100%{transform:scaleY(1)}}
@keyframes brL{0%,100%{transform:translateX(0)}50%{transform:translateX(-4px)}}
@keyframes brR{0%,100%{transform:translateX(0)}50%{transform:translateX(4px)}}
@keyframes brU{0%,100%{transform:translateY(0)}50%{transform:translateY(-4px)}}
@keyframes brD{0%,100%{transform:translateY(0)}50%{transform:translateY(4px)}}
@keyframes suck{0%{transform:translate(var(--sx),var(--sy)) scale(1);opacity:0}20%{opacity:1}100%{transform:translate(0,0) scale(.2);opacity:0}}
@keyframes flare{0%{transform:scale(.3);opacity:0}30%{opacity:1}100%{transform:scale(1.15);opacity:0}}
@keyframes flow{to{stroke-dashoffset:-16}}
.k1{--sx:70px;--sy:-30px;animation-delay:-.3s}.k2{--sx:-64px;--sy:26px;animation-delay:-.9s}.k3{--sx:40px;--sy:40px;animation-delay:-1.5s}.k4{--sx:-50px;--sy:-36px;animation-delay:-2.1s}
.d1{animation-delay:-.4s}.d2{animation-delay:-.8s}.d3{animation-delay:-1.2s}.d4{animation-delay:-1.6s}.d5{animation-delay:-2s}.d6{animation-delay:-2.4s}
.stage svg{width:100%;height:100%;display:block}
.info{padding:16px 20px 20px;display:grid;grid-template-columns:210px minmax(0,1fr);gap:8px 24px}
.wpn{margin:0 0 2px;font-size:11px;font-weight:600;letter-spacing:.14em;text-transform:uppercase;color:#9099a6}
.name{margin:0;font-family:'Barlow Condensed',sans-serif;font-weight:700;font-size:34px;line-height:1;letter-spacing:.02em;text-transform:uppercase}
.tag{margin:4px 0 0;font-size:12px;font-weight:600;letter-spacing:.14em;text-transform:uppercase}
.rows{display:flex;flex-direction:column;gap:8px}
.row{margin:0;font-size:13px;line-height:18px;color:#f3f1ec}
.row b{display:inline-block;width:52px;color:#9099a6;font-size:11px;font-weight:600;letter-spacing:.12em;text-transform:uppercase}
.sw{display:flex;gap:10px;font-family:'JetBrains Mono',monospace;font-size:11px;color:#9099a6;margin-top:12px;flex-wrap:wrap}
.sw span{display:flex;align-items:center;gap:5px}
.sw i{width:12px;height:12px;border-radius:2px;display:inline-block;box-shadow:inset 0 0 0 1px rgba(255,255,255,.12)}'''
FONTS = '<link rel="preconnect" href="https://fonts.googleapis.com">\n<link href="https://fonts.googleapis.com/css2?family=Barlow:wght@400;500;600&amp;family=Barlow+Condensed:wght@600;700&amp;family=JetBrains+Mono:wght@500&amp;display=swap" rel="stylesheet">'

NOTE_M = 'Mythics get their own gun model, like the top skins in Valorant and CS2: a hand-cannon, a wand, a crystal gun, a black hole, a sun cannon and a gold-hilted blade, each with moving parts.'
NOTE = 'Styled after how CS2&#39;s top-tier skins are made: full-wrap painted artwork, not just colours. Shown on the real Portal Gun outline. In game each finish is a painted texture on the gun mesh.'
BOARDS = {
	'Main': ('Legendary finishes', 'L', 4),
	'Mythic': ('Mythic finishes', 'M', 3),
}

def kcss():
	return ''.join(f".k-{s['id']}{{--ring:{s['det'][0]};--prong:{s['det'][1]};--vent:{s['det'][2]};--sight:{s['det'][3]};--core:{s['det'][4]}}}" for s in SKINS if s['det'])

def board_body(title, tier, rows):
	col = TIER[tier][1]
	cards = '\n'.join(card(s) for s in SKINS if s['tier'] == tier)
	h = 40 + 92 + 28 + rows * (476 + (60 if tier == 'M' else 0)) + (rows - 1) * 16 + 40
	return h, f'''<div class="root" style="width: 1376px; height: {h}px; box-sizing: border-box; padding: 40px; display: flex; flex-direction: column; gap: 28px; background: #0d0f13;">
{shared_defs()}
<div style="display: flex; justify-content: space-between; align-items: flex-end; gap: 24px;">
<div>
<p class="kicker" style="color: {col};">Mockup {'v3' if tier == 'M' else 'v2'} · not built yet</p>
<h1 class="h1">{title}</h1>
</div>
<p class="note">{(NOTE_M if tier == 'M' else NOTE).replace('&#39;', "'")}</p>
</div>
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px;">
{cards}
</div>
</div>'''

def dc(name, title, tier, rows):
	h, body = board_body(title, tier, rows)
	return h, f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONTS}
<style>
{CSS}
{kcss()}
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

if __name__ == '__main__':
	out = sys.argv[1]
	sizes = {}
	prev = []
	for name, (title, tier, rows) in BOARDS.items():
		h, text = dc(name, title, tier, rows)
		sizes[name] = h
		open(os.path.join(out, 'project', name + '.dc.html'), 'w', encoding='utf-8').write(text)
		prev.append(board_body(title, tier, rows)[1])
	open(os.path.join(HERE, 'preview.html'), 'w', encoding='utf-8').write(
		f'<!doctype html><html><head><meta charset="utf-8">{FONTS}<style>{CSS}{kcss()}</style></head><body>' + '\n'.join(prev) + '</body></html>')
	print(json.dumps(sizes))
