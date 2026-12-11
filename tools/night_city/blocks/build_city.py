"""Bake the game city and the seeded street routing table from one survey."""
import subprocess
import sys
import json
import math
from pathlib import Path

from shapely.geometry import LineString, mapping

from city_after_dark import night_landmarks
from city_details import model_landmarks, rail_structure
from city_mesh import Scene
from ground_materials import KINDS, tile
from city_surfaces import facade, ground, lettering, SIGNS
from night_architecture import architecture, Lot
from night_edges import build_edges
from city_outskirts import build_outskirts
from night_frontages import venue, waterfront, STORE_SIGNS
from night_streetwalls import build_neighborhoods
from street_courts import fill_courts
from city_blocks import dress_blocks
from block_estates import design_blocks
from skyline import GLASS, glass_image, media_image
from street_trades import STREETS, facade_art, sign_art
from night_plan import plan, compact_network

OUT=Path(__file__).resolve().parent
PLAN=OUT.parent
s=Scene()

OUTPUT=Path(__file__).resolve().parents[3]
base=json.loads((PLAN/'street_plan.json').read_text(encoding='utf8'))
net,data,blocks=plan(base)
for word in list(STORE_SIGNS.values())+['LAST INNING','HOME  3    GUEST  2','THREE SISTERS','ROUNDHOUSE 7','UNION TERMINAL','FISH EXCHANGE','GLASSWORKS','LANTERN SCHOOL','NIGHT EDITION','DYNAMO','BLUE COMET','SILVER RIBBON','PEACOCK','VELVET BOWL','NEON BATHS']:
    SIGNS.setdefault(word,('#18203a','#ffe6a1'))
for kind in ['Brick','Tenement','Glass','Factory','Deco','Hotel']:s.image(kind,facade(kind))
# Neutral pixel panels multiply the authored vertex colors. The same texel pitch
# is used on the smallest shop awning and the largest tower panels.
import numpy as np
from PIL import Image
rng=np.random.default_rng(47)
grain=rng.choice([239,243,247,250,254],(64,64)).astype('uint8')
grain[::32]=226;grain[31::32]=249
grain[:32,::48]=229;grain[32:,24::48]=229
for y,x in [(2,2),(29,46),(34,26),(61,22)]:grain[y:y+2,x]=217
s.image('Paint',Image.fromarray(grain).convert('RGB'))
for kind in KINDS:
    s.image(kind,tile(kind).convert('RGB'))
s.image('Lettering',lettering())
s.image('Shop enamel',sign_art())
s.image('Sky media',media_image())
for i,material in enumerate(GLASS):s.image(material,glass_image(i))
for style,(_,_,_,material,_) in STREETS.items():s.image(material,facade_art(style))
model_landmarks(s,net['landmarks'])
night_landmarks(s,net)
# Orient both bridge towers and deck trusses along the surveyed rail tangent.
bridge=next(m for m in net['landmarks'] if m['id']=='lift');bx,bz=bridge['at']
angle=net['bridgeAngle']-math.atan2(-30,41);co,si=math.cos(angle),math.sin(angle)
for (layer,_),batch in s.batches.items():
    if layer!=bridge['name']:continue
    for i,(x,y,z,nx,ny,nz,*rest) in enumerate(batch.vertices):
        u,v=x-bx,z-bz
        batch.vertices[i]=(bx+co*u-si*v,y,bz+si*u+co*v,co*nx-si*nz,ny,si*nx+co*nz,*rest)
for block in blocks:
    architecture(block,s,net)
design_blocks(s,data,net)
build_neighborhoods(s,data,net)

vmap={v['id']:v for v in net['venues']}
for lease in net['leases']:
    venue(s,lease)
    if lease['id'] in vmap:vmap[lease['id']]['height']=lease['height']
room=vmap['room'];x,z=room['ref'];wing=Lot(s,x,z,'#ff9594','#68dbcb','Motel west wing')
wing.shell(0,0,8,9,4,'Hotel','#cbad95');wing.sign('MOTEL',0,4,4.6,7)
waterfront(s,vmap['queen'],vmap['beach'],net['gangway'])
rail_structure(s,data['rail'][0][0],data,net)
s.layer='Crossings and bus stops'
for g,_,_ in data['signals']:
    x,z=g.coords[0]
    for f in [-1,1]:
        s.pole(x+f*5.5,z-f*4.,0,3.5,.2,'#686983',sides=5)
        s.box(x+f*5.5,3.2,z-f*4,.8,1.4,.6,'#263549')
        s.box(x+f*5.5,4,z-f*4+.32,.44,.4,.1,'#f3aa66' if f<0 else '#65e4b3',mat='Neon')
for x,z,angle in data['shelters']:
    for end in (-2.9,2.9):
        s.pole(x+end*math.cos(angle),z+end*math.sin(angle),0,3,.15,'#aac1be',sides=5)
    s.box(x,2.9,z,6.7,.4,2.4,'#5f9197',angle=angle)
    s.box(x,.7,z,4,.25,.8,'#d7a86f',angle=angle)
build_edges(s,net,data)
fill_courts(s,data,net)
data['landmarks']=[(g,'','','','') for g in data['reservations']]
data['footprints']=s.footprints
net['blockFrontages']=dress_blocks(s,data,net)
net['civicSites']=[{k:b[k] for k in ('name','style','at','color')} for b in blocks]

build_outskirts(s,net,data)
xmin,zmin,xmax,zmax=net['bounds']
s.layer='Survey terrain'
s.image('Ground',ground(data,net,data['footprints']))
s.face([(xmin,-.10,zmin),(xmin,-.10,zmax),(xmax,-.10,zmax),(xmax,-.10,zmin)],'#ffffff','Ground',[(0,0),(0,1),(1,1),(1,0)],(0,1,0))
# Connect visible shoreline furniture to the actual basin contour.
for water,name,kind in data['water_landscape']:
    if kind!='water':continue
    ring=water.exterior
    for d in range(4,int(ring.length),12):
        g=ring.interpolate(d)
        if min(g.x-xmin,xmax-g.x,g.y-zmin,zmax-g.y)<5:continue
        s.pole(g.x,g.y,.1,1.8,.33,'#826f63',sides=6);s.pole(g.x,g.y,1.8,.5,.34,'#51e0c7','Neon',sides=6)
net['survey']={table:[[mapping(g),fields] for g,*fields in data[table]] for table in ['land_use','water_landscape','footprints','bus_service','signals']}
net['meshCount']=len(data['footprints']);net['signRows']=len(SIGNS)
plan_scale,origin=compact_network(net)

assets=OUTPUT/'assets/city'
assets.mkdir(parents=True,exist_ok=True)
(assets/'night_city.glb').write_bytes(s.glb(net['metersPerUnit'],plan_scale,origin))
network={k:net[k] for k in ('venues','leases','leaseGroups','nodes','edges','bus','metersPerUnit','bounds','terrainBounds','rail','alleys')}
network['survey']={'bus_service':net['survey']['bus_service']}
subprocess.run(['node',str(PLAN/'bake_routes.js'),str(OUTPUT/'data/city_streets.json')],input=json.dumps(network),text=True,check=True)

# Survey annotations used by the HTML map. All geometry, doors and directions
# are loaded separately from the exact files consumed by the game.
atlas_keys = ('camera', 'landmarks', 'civicSites', 'districts', 'skyline',
              'sightlines', 'streetLife', 'shopWalks', 'blockFrontages',
              'edges', 'bus', 'planScale')
atlas = {key: net[key] for key in atlas_keys}
atlas['venueIds'] = [venue['id'] for venue in net['venues']]
(PLAN/'atlas'/'districts.json').write_text(json.dumps(atlas, separators=(',', ':')), encoding='utf8')

# Refresh the portable site page whenever the game city is baked.
subprocess.run([sys.executable, str(PLAN/'export_atlas.py')], check=True)
