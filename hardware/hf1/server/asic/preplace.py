"""KLayout CAD exporter for the HF1S floorplan study. Run from server/.
Not a router. Does not emit a mask-ready die. Coordinates are in nm.
"""
from collections import Counter, defaultdict
from pathlib import Path
import hashlib
import json
import math
import re
import klayout.db as db

BUILD = Path("build")
OUT = Path("asic")
for ext, digest in {
    "gds": "15240e34c50e42419336c0f3f498aaeac1e1e403c62134c0eee088225b69dc13",
    "lef": "44180aaa0068b1fcb0789f128b090304c01ad48f511d3f7afa66c90b3e176ec5",
    "lib": "ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9",
}.items():
    assert hashlib.sha256((BUILD / ("hd."+ext)).read_bytes()).hexdigest() == digest

net = json.loads((BUILD / "hf1s.json").read_text())["modules"]["hf1s"]
cells = net["cells"]
drivers = {}
for ident, cell in cells.items():
    for pin, bits in cell["connections"].items():
        if cell["port_directions"][pin] == "output":
            for bit in bits:
                assert bit not in drivers
                drivers[bit] = ident

# Find each output cone. Use the shared strip for drivers reaching multiple lanes.
users = defaultdict(set)
def trace(bit, lane):
    name = drivers.get(bit)
    if name is None or lane in users[name]:
        return
    users[name].add(lane)
    cell = cells[name]
    for pin, bits in cell["connections"].items():
        if cell["port_directions"][pin] == "input":
            for b in bits:
                trace(b, lane)

for port, stride in [("results",32), ("returned",1), ("out_valid",0), ("in_ready",0)]:
    for index, bit in enumerate(net["ports"][port]["bits"]):
        trace(bit, index//stride if stride else 16)
assert set(users) == set(cells)
groups = [[] for _ in range(17)]
for name, ids in users.items():
    groups[next(iter(ids)) if len(ids)==1 else 16].append(name)

src = db.Layout()
src.read(str(BUILD/"hd.gds"))
assert abs(src.dbu-0.001)<1e-10
layout = db.Layout()
layout.dbu = 0.001
top = layout.create_cell("HF1S_UNROUTED")
lef = (BUILD/"hd.lef").read_text()
widths, masters = {}, {}
for kind in sorted({c["type"] for c in cells.values()}):
    assert kind.startswith("sky130_fd_sc_hd__")
    macro = lef.split("MACRO "+kind+"\n",1)[1].split("END "+kind,1)[0]
    dims = re.search(r"SIZE\s+([.0-9]+)\s+BY\s+([.0-9]+)",macro)
    w,h = [round(float(x)*1000) for x in dims.groups()]
    assert h==2720 and w%460==0
    widths[kind] = w
    masters[kind] = layout.create_cell(kind)
    masters[kind].copy_tree(src.cell(kind))

# 4 x 4 lane regions, row heights and widths come from the LEF sites.
top.shapes(layout.layer(200,0)).insert(db.Box(0,0,480000,480000))
expected = Counter()
rects = []
for n, group in enumerate(groups):
    tile = layout.create_cell("LANE_%02d"%n if n<16 else "COMMON")
    bx = 18400 + (n%4)*112240
    by = 10880 + (n//4)*108800
    rows, span = (36, 101200) if n<16 else (6, 437920)
    assert bx+span<=480000 and by+rows*2720<=480000
    tile.shapes(layout.layer(201,0)).insert(db.Box(0,0,span,rows*2720))
    top.insert(db.CellInstArray(tile.cell_index(),db.Trans(bx,by)))
    used = [0]*rows
    for name in group:
        k = cells[name]["type"]
        w = widths[k]
        row = min(range(rows),key=used.__getitem__)
        x = used[row]
        y = row*2720
        assert x+w<=span and x%460==0
        tr = db.Trans(0,bool(row%2),x,y+(row%2)*2720)
        tile.insert(db.CellInstArray(masters[k].cell_index(),tr))
        expected[(tile.name,k,tr.to_s())]+=1
        rects.append((bx+x,by+y,w,k))
        used[row] += w
    print(tile.name,len(group),"cells")

def save(lay, filename):
    opts = db.SaveLayoutOptions()
    opts.gds2_write_timestamps = False
    lay.write(str(OUT/filename),opts)
    check = db.Layout()
    check.read(str(OUT/filename))
    return check

readback = save(layout,"HF1S-preplace.gds")
root = readback.top_cell()
assert root.name=="HF1S_UNROUTED"
seen = Counter()
site_boxes = db.Region()
for inst in root.each_inst():
    for obj in inst.cell.each_inst():
        seen[(inst.cell.name,obj.cell.name,obj.trans.to_s())]+=1
        bounds = db.Box(0,0,widths[obj.cell.name],2720)
        site_boxes.insert(inst.trans * (obj.trans * bounds))
assert seen==expected and sum(seen.values())==len(cells)
area = sum(w*2720 for _,_,w,_ in rects)
assert site_boxes.merged().area()==area
print("LEF area um^2",area/1e6,"verified placements",len(rects))

# Planning-only hierarchy with abstract footprints, not mask artwork.
wafer = db.Layout()
wafer.dbu = 0.001
wtop = wafer.create_cell("WAFER_PLAN_ONLY")
field = wafer.create_cell("FIELD_10MM")
site = wafer.create_cell("SITE_900UM")
site.shapes(wafer.layer(200,0)).insert(db.Box(50000,50000,950000,950000))
site.shapes(wafer.layer(201,0)).insert(db.Box(260000,260000,740000,740000))
field.insert(db.CellInstArray(site.cell_index(),db.Trans(),db.Vector(1000000,0),
                              db.Vector(0,1000000),10,10))
for radius, layer in [(100,202),(97,203)]:
    points = [db.Point(round(radius*1e6*math.cos(math.radians(i))),
                       round(radius*1e6*math.sin(math.radians(i)))) for i in range(361)]
    wtop.shapes(wafer.layer(layer,0)).insert(db.Path(points,10000))
fields = []
for x in range(-100,100,10):
    for y in range(-100,100,10):
        if max(i*i+j*j for i in (x,x+10) for j in (y,y+10))<=97**2:
            fields.append((x,y))
            wtop.insert(db.CellInstArray(field.cell_index(),db.Trans(x*1000000,y*1000000)))
check = save(wafer,"HF1S-wafer-plan.gds")
assert {(i.trans.disp.x,i.trans.disp.y) for i in check.top_cell().each_inst()}=={
    (x*1000000,y*1000000) for x,y in fields}
assert sum(i.na*i.nb for i in check.cell("FIELD_10MM").each_inst())==100
print(len(fields),"whole fields;",100*len(fields),"geometric sites; no yield prediction")

svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 1000" width="1600" height="1000" font-family="Arial,sans-serif">',
       '<rect width="1600" height="1000" fill="#0b1e2e"/>']
def label(x,y,text,size,color="#e8f2f5"):
    svg.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}">{text}</text>')
label(64,66,"H F 1 S     /     S K Y 1 3 0 H D      •      P H Y S I C A L   D E S I G N   S T U D Y",19,"#77d6c1")
label(64,130,"16-lane lattice accelerator",49)
label(65,190,"01    /    Standard-cell placement",27)
label(870,190,"02    /    200 mm wafer plan",27)
svg.append('<rect x="65" y="225" width="600" height="600" fill="#102c40" stroke="#6695a2"/>')
for x,y,w,k in rects:
    color = "#f1b559" if "dfxtp" in k else "#5fd7bb" if "mux" in k else "#76a9d9"
    svg.append(f'<rect x="{65+x/800:.2f}" y="{825-(y+2720)/800:.2f}" width="{w/800-.32:.2f}" height="2.95" fill="{color}"/>')
for r,c in [(300,"#94c7d4"),(291,"#e5ae59")]:
    svg.append(f'<circle cx="1170" cy="525" r="{r}" fill="none" stroke="{c}" stroke-width="1.7"/>')
for x,y in fields:
    svg.append(f'<rect x="{1170+3*x+1}" y="{525+3*y+1}" width="28" height="28" rx="2" fill="#46b9aa"/>')
label(65,871,f"{len(rects):,} cells   /   480 × 480 µm core envelope",24)
label(65,908,"Registers in gold, multiplexers in green, logic in blue",19,"#bdd0de")
label(870,871,f"{len(fields)} fields   /   {len(fields)*100:,} candidate sites",24)
label(870,908,"10 × 10 sites per field   /   3 mm radial exclusion",19,"#bdd0de")
label(65,966,"UNROUTED     •     No power grid, clock tree, I/O ring or sign-off. Site count is geometric only.",21,"#f1b559")
(OUT/"HF1S-wafer.svg").write_text("\n".join(svg+["</svg>"])+"\n")
