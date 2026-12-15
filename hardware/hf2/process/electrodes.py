"""Single-level Ti/Au mask and matching Sculta scenes. Units here are micrometres."""
from pathlib import Path
import klayout.db as db

OUT = Path("process")
layout = db.Layout()
layout.dbu = 0.001
top = layout.create_cell("HF2_GLASS")
metal, outline = (layout.layer(n, 0) for n in (1, 90))
die = db.Box(-2000000, -1000000, 1000000, 1000000)
top.shapes(outline).insert(die)
# Pad north to south; each lead ends in a 50 um wide finger.
routes = {
    "N": [(-1780,750), (0,750), (0,100)],
    "W": [(-1780,250), (-1250,250), (-1250,0), (-100,0)],
    "S": [(-1780,-250), (0,-250), (0,-100)],
    "E": [(-1780,-750), (600,-750), (600,0), (100,0)],
}
tips = {"N":(-25,40,25,160), "W":(-160,-25,-40,25),
        "S":(-25,-160,25,-40), "E":(40,-25,160,25)}
def rect(coords):
    return db.Box(*(v*1000 for v in coords))

pads = {}
polys = {}
for name, path in routes.items():
    x, y = path[0]
    pads[name] = (x-100,y-100,x+100,y+100)
    r = db.Region(rect(pads[name])) + db.Region(rect(tips[name]))
    for (x,y),(u,v) in zip(path,path[1:]):
        r.insert(rect((min(x,u)-10,min(y,v)-10,max(x,u)+10,max(y,v)+10)))
    r.merge()
    assert r.count()==1
    polys[name] = next(r.each()).dup()
    top.shapes(metal).insert(r)
options = db.SaveLayoutOptions()
options.gds2_write_timestamps = False
gds = OUT/"HF2-mask.gds"
layout.write(str(gds), options)

# Independent pad/finger connectivity check after GDS round trip.
check = db.Layout()
check.read(str(gds))
actual = db.Region(check.top_cell().begin_shapes_rec(check.layer(1,0))).merged()
def verify(region):
    islands = list(region.merged().each())
    assert len(islands)==4, "open or short"
    assert region.width_check(20000).is_empty(), "metal narrower than 20 um"
    assert region.space_check(20000).is_empty(), "spacing below 20 um"
    assert (region-db.Region(die).sized(-100000)).is_empty(), "edge margin"
    for key in pads:
        wanted = db.Region(rect(pads[key])) + db.Region(rect(tips[key]))
        assert sum((wanted-db.Region(p)).is_empty() for p in islands)==1, key
verify(actual)
assert not actual.space_check(22000).is_empty()
for change in (actual-db.Region(rect((-1000,720,-960,780))),
               actual+db.Region(rect((-60,-10,60,10)))):
    try:
        verify(change)
    except AssertionError:
        continue
    raise RuntimeError("fault injection escaped")
print("GDS PASS: four isolated pad-to-tip nets, 20 um width/space, 100 um border; open/short detected")

# Generate the exact stack and a separated presentation with metal facing up.
def scene(exploded):
    lines = ['units("mm")']
    def block(tag, x, y, z, w, h, t, color):
        vals = [f"{v/1000:.7f}" for v in (w,h,t,x,y,z)]
        lines.append(f'{tag} = box({",".join(vals[:3])},at=({",".join(vals[3:])})) | mat("{tag}",color=({color}))')
    for side in (0,1):
        mirror = -1 if side else 1
        z = (1450 if exploded else 50) if side else 0
        up = 1 if exploded else mirror
        offset = 650 * (-mirror) if exploded else 0
        block(f"glass{side}",offset-500*mirror,0,z-250*up,3000,2000,500,"0.055,0.235,0.32")
        for name,poly in polys.items():
            for j,p in enumerate(db.Region(poly).decompose_trapezoids_to_region().each()):
                box = p.bbox()
                assert box.area()==p.area()
                block(f"metal{side}{name}{j}",offset+mirror*box.center().x/1000,box.center().y/1000,
                      z+0.08*up,box.width()/1000,box.height()/1000,0.16,"0.98,0.65,0.19")
    for j,y in enumerate((-925,925)):
        block(f"shim{j}",0,y,320 if exploded else 25,1600,90,50,"0.45,0.85,0.79")
    path = "HF2.sculta" if exploded else "HF2-stack.sculta"
    (OUT/path).write_text("\n".join(lines)+"\n")
scene(True)
scene(False)

# Mask overview and pin map. Positive Y is north on the metal side.
svg = ['''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1240 820" width="1240" height="820">
<rect width="1240" height="820" fill="#f6f8f7"/>
<g font-family="Helvetica,Arial,sans-serif" fill="#102f3a">
<text x="54" y="58" font-size="19" letter-spacing="3">HF2   /   PHASE INTERFACE                                      01    ·    MASK</text>
<text x="52" y="117" font-size="42" font-weight="bold">Four electrodes, one metal level</text>
<text x="54" y="157" font-size="21">Metal side up   /   Each plate 3.00 × 2.00 mm   /   Dimensions in µm</text>
<rect x="52" y="200" width="780" height="520" rx="2" fill="#103747"/>
<g transform="translate(572 460) scale(0.26 -0.26)" fill="#f7c667">''']
for p in polys.values():
    points = " ".join(f"{v.x/1000:g},{v.y/1000:g}" for v in p.each_point_hull())
    svg.append(f'<polygon points="{points}"/>')
svg.append('</g>')
for k,(name,path) in enumerate(routes.items()):
    svg.append(f'<text x="109" y="{272+130*k}" text-anchor="middle" font-size="20" font-weight="bold">{name}</text>')
svg.append('''<circle cx="572" cy="460" r="64" fill="none" stroke="#91d5cd" stroke-dasharray="5 4" stroke-width="2"/>
<path d="M 623 418 L 710 350 H 851" stroke="#73bcb7" stroke-width="2" fill="none"/>
<g transform="translate(872 225)" font-size="20">
<text font-size="16" letter-spacing="2" fill="#377973">CENTRAL APERTURE</text>
<text y="52" font-size="38" font-weight="bold">80 µm</text>
<text y="86">Opposing tips</text>
<text y="160">50 × 120     fingers</text><text y="199">20               traces</text>
<text y="238">200 × 200   pads</text><text y="277">500             pad pitch</text>
<path d="M0 312 H310" stroke="#aac5c7"/>
<text y="359" font-size="16" letter-spacing="2" fill="#377973">PADS   /   TOP TO BOTTOM</text>
<text y="401">Lower    N   W   S   E</text><text y="441">Upper    N   E   S   W</text>
<text y="479" font-size="16">Upper plate flipped about Y</text></g>
<path d="M615 617 h130" stroke="#eaf5f5" stroke-width="4"/><text x="680" y="602" font-size="19" text-anchor="middle" fill="#eaf5f5">500 µm</text>
<text x="52" y="776" font-size="19">1/0   Ti 10 nm + Au 150 nm</text><text x="463" y="776" font-size="19">90/0   Die outline only</text>
<text x="1184" y="776" text-anchor="end" font-size="19" fill="#377973">TEST COUPON   /   REV A</text></g></svg>''')
(OUT/"HF2-mask.svg").write_text("\n".join(svg)+"\n")
