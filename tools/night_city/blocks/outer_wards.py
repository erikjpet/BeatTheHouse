"""Street-front buildings, courtyard trades and skyline for the outer wards."""
import math
import random

from shapely import affinity
from shapely.geometry import Point, Polygon, box

from ground_materials import WALK
from city_mesh import Scene, parts, rect
from skyline import draw_tower
from street_trades import STREETS, storefront
from ward_buildings import BUILDINGS, building_model, pitched_roof


def tree(s, x, z, size):
    s.pole(x,z,.1,2.7,.24,'#766956',sides=5)
    s.pole(x,z,1.9,size,size*.65,'#506e64',sides=7,tip=size*.32)
    s.pole(x,z,1.9+size,size*.43,size*.32,'#6a8570',sides=7,tip=.08)


NEIGHBORS = {'loop':('lantern','stoop','iron'),'lantern':('stoop','loop','malt'),
             'stoop':('malt','lantern','quay'),'quay':('iron','malt','stoop'),
             'malt':('iron','stoop','lantern'),'iron':('malt','quay','loop')}


# Narrow terraces, a double shop, a corner anchor and four small stalls.
FRONTAGES = ((10,7,11),(13,15),(6,10,12),(9,12,7),
             (17,9),(7,18),(5.8,7.2,6.4,6.2),(12,5.8,8.2))
USES = {'loop':('picture house','parking decks','court flats','covered market','sky inn'),
        'lantern':('covered market','public baths','picture house','court flats','sky inn'),
        'malt':('grain elevator','court flats','covered market','public baths'),
        'quay':('boat shed','covered market','grain elevator','public baths'),
        'stoop':('court flats','public baths','picture house','covered market'),
        'iron':('grain elevator','parking decks','boat shed','court flats')}


def shop_row(style, variant, detailed):
    """Model a 32 by 18 metre lot facing local +Z, including its front walk."""
    s = Scene()
    rng = random.Random(131*list(STREETS).index(style)+variant)
    s.box(0,.012,0,32,.10,18,'#889098',mat=WALK[style])
    widths = FRONTAGES[variant]
    x = -15.3
    for i, width in enumerate(widths):
        depth = rng.uniform(10.5,14.4)
        front = 5.5-rng.uniform(0,1.3)
        if variant>=4:
            front = 6.1 - (2.45 if i==1 else .6)
            depth = min(front+8.0,rng.uniform(9.0,15.0))
        shape = rect(x+width/2,front-depth/2,width,depth)
        if variant>=4 and width>9:
            shape = shape.difference(box(x-.1,front-depth-.1,x+width*.38,front-depth*.55))
        bay = variant*3+i
        trade = NEIGHBORS[style][variant%3] if i == variant%len(widths) else style
        wall, light, roof, material, _ = STREETS[trade]
        if detailed:
            storefront(s,shape,[(x,front),(x+width,front)],trade,{'name':style},bay,rng,39,False)
        else:
            high = {'lantern':29,'loop':36,'iron':19,'malt':14,'stoop':13,'quay':11}[trade]
            h = rng.uniform(high*.48,high)
            s.extrude(shape,.1,h,'#ddd5cd',roof,material,2.65)
            if variant in (2,5,7):
                pitched_roof(s,x+width*.58,front-depth*.43,width*.66,depth*.54,h,2.1,roof)
            elif variant in (1,6):
                s.pole(x+width*.66,front-depth*.38,h,2.1,min(1.9,width*.2),'#92918c',sides=8)
            else:
                s.box(x+width/2,h,front-depth*.48,width*.62,2,depth*.46,roof)
            s.box(x+width/2,2.9,front+.58,width*.85,.43,1.35,wall)
            s.box(x+width*.65,3.25,front+1.1,width*.36,.22,.28,light,mat='Neon')
        x += width+rng.uniform(.8,1.55)
    if style in ('stoop','loop') and detailed:
        tree(s,-14.5,7.2,1.55)
    elif detailed:
        s.box(12.7,.12,7,1.9,.9,.75,'#90867c')
        s.box(-13,.1,6.9,1.1,1.8,.8,STREETS[style][0])
    return s


def public_court(kind):
    s = Scene()
    s.box(0,.015,0,31.5,.13,17.5,'#777f86',mat='Ballast' if kind=='machine hall' else 'Concrete')
    if kind=='glasshouse':
        # Two lantern-like conservatories alongside a fruit-tree court.
        for x in (-10,-1):
            s.box(x,.2,0,7,2.5,10,'#5a8c84',mat='Glass')
            for side in (-1,1):
                s.face([(x+side*3.5,2.7,-5),(x,5.4,-5),(x,5.4,5),(x+side*3.5,2.7,5)],'#86b8ac','Glass')
            for z in (-5,-2.5,0,2.5,5):
                for side in (-1,1):
                    s.beam((x+side*3.55,2.7,z),(x,5.5,z),.11,'#d0c49d')
        for x,z in ((7,-4),(12,2),(6,5)):
            s.box(x,.2,z,3.7,.45,3.7,'#9e8c75')
            tree(s,x,z,2.5)
    elif kind=='machine hall':
        s.box(-2,.15,-.8,25,7.4,12,'#d4c8af','#71676b',mat='Mill sash')
        for x in range(-14,10,4):
            for z in (-6.9,5.3):
                s.face([(x,7.5,z),(x+3.9,7.5,z),(x+3.9,10,z)],'#a27d64')
            s.face([(x,7.55,-7),(x+3.9,10,-7),(x+3.9,10,5.4),(x,7.55,5.4)],'#729499','Glass')
            s.box(x+3.9,7.55,-.8,.16,2.5,12.4,'#9aaab0')
        for x in (11.3,14):
            s.pole(x,-3,.2,12,1.0,'#966f66',sides=8,tip=.66)
            s.pole(x,-3,10.3,.85,.79,'#d4c4ab',sides=8)
        s.box(-1,1.4,6,18,.35,2.4,'#b89c76')
    else:
        # Open passenger concourse with a folded copper roof and ticket kiosks.
        for x in (-12,-4,4,12):
            for z in (-3.8,3.8):
                s.pole(x,z,.1,4,.25,'#c2ad86',sides=5)
        for side in (-1,1):
            s.face([(-14,4.2,0),(14,4.2,0),(14,6.3,side*6),(-14,6.3,side*6)],'#697e82')
            s.box(0,6.25,side*6,28,.22,.28,'#6fd5c8',mat='Neon')
        for x,col in ((-11,'#a65861'),(-2,'#77947e'),(8,'#c7965f')):
            s.box(x,.16,1,4.2,2.75,3.5,col)
            s.box(x,1.2,2.82,3.3,1.2,.14,'#b9c8ba',mat='Glass')
            s.box(x,2.85,1.5,4.6,.48,4.3,col)
    return s


# These sites occupy a single parcel each and can be recognized from the roofline.
CIVIC_SITES = {
    'Night radio exchange':(421,91), 'Water tower printworks':(152,316),
    'Rooftop ball club':(652,714), 'Harbor pump house':(1049,421),
}


def civic_site(name):
    s = Scene()
    if name=='Night radio exchange':
        s.box(0,.12,0,28,8,14,'#b3c2c0','#545168',mat='Laneway')
        s.box(-5,8.12,0,16,5,11,'#d4d7cc','#49546a',mat='Broadcast glass')
        # A braced transmission mast and illuminated rings identify the studio.
        for i in range(4):
            a=i*math.pi/2+math.pi/4
            b=a+math.pi/2
            def leg(level,angle):
                r=4.1-level*.12
                return (-6+r*math.cos(angle),13+level,r*math.sin(angle))
            s.beam(leg(0,a),leg(27,a),.33,'#ce736a')
            for level in (0,6,12,18):
                s.beam(leg(level,a),leg(level+6,b),.18,'#c79a88')
        for y,r in ((14,4.5),(24,3.3),(34,1.9)):
            s.pole(-6,0,y,.43,r,'#f6a36e','Neon',sides=12)
        s.pole(-6,0,39,5,.21,'#e3c3a1',sides=5)
        s.pole(-6,0,43.8,.7,.33,'#f57591','Neon',sides=6)
        for k in range(6):
            s.box(2+k*1.8,2,7.1,1,1.5+4*abs(math.sin(k)) , .25,'#76d8d2',mat='Neon')
    elif name=='Water tower printworks':
        s.box(0,.15,0,29,10,14,'#d9b198','#68566a',mat='Ward brick')
        for x in (-11,-5):
            for z in (-3,3):
                s.beam((x,10,z),(x,17,z),.35,'#777f86')
            s.beam((x,10,-3),(x,17,3),.19,'#a39791')
        s.pole(-8,0,17,7.8,4.9,'#af8265',sides=16)
        for h in (18,21,24):
            s.pole(-8,0,h,.28,4.98,'#534f59',sides=16)
        s.pole(-8,0,24.8,2.35,5.4,'#85a3a4',sides=16,tip=.22)
        for y in (5,8):
            s.box(5,y,7.2,12,.3,.5,'#e4b47b',mat='Neon')
    elif name=='Rooftop ball club':
        s.box(0,.15,0,30,5.6,16,'#b1a899','#52796e',mat='Cream brick')
        s.box(0,5.76,0,24,.05,12,'#947263')
        for sign in (-1,1):
            s.box(0,5.84,sign*5.6,23,.05,.14,'#f0d3a2')
            s.box(sign*11.5,5.84,0,.14,.05,11.3,'#f0d3a2')
            s.box(sign*9.3,5.82,0,4.1,.05,4.7,'#527e79')
            s.pole(sign*11.8,0,5.85,3.5,.14,'#a9a9a1',sides=6)
            s.box(sign*11.5,8.6,0,.28,1.08,2,'#e4c6a4')
        s.box(0,5.84,0,.14,.05,11.3,'#e6c397')
        for x in (-14,14):
            for z in (-7,7):
                s.pole(x,z,5.8,4.8,.13,'#9296a2',sides=5)
                s.box(x,10.5,z,1.3,.35,.6,'#f7c58d',mat='Neon')
    else:
        s.box(-7,.14,0,14,9,14,'#bfccc2','#577a80',mat='Wharf sash')
        for z in (-4,4):
            s.pole(6,z,.16,4.5,3.7,'#688e9a',sides=16)
            s.pole(6,z,4.66,.34,3.8,'#9bc8bb',sides=16)
            s.pole(6,z,5,.45,3.34,'#57767f',sides=16,tip=2.8)
            s.beam((-4,7,z),(6,7,z),.48,'#c79765',sides=8)
            s.pole(6,z,4.9,2.4,.48,'#c79765',sides=8)
    return s


DISTRICTS = (
    ('lantern',125,70),('loop',530,60),('iron',840,30),('stoop',105,450),
    ('malt',360,760),('loop',805,830),('quay',1075,480),('iron',-250,330),
    ('stoop',190,-255),('malt',950,-300),('lantern',1260,865),
)
HUBS = ((121,56,116),(538,44,136),(858,11,97),(76,483,103),
        (371,766,91),(832,798,115),(1110,455,105),(-320,10,146),(685,-397,168),
        (1550,800,165),(220,1280,172))
FORMS = ('signal','theatre','frame','gate','steps','oval','blade','split','spire')
COURTS = ('machine hall','glasshouse','concourse')


def models(scene):
    for style in STREETS:
        for variant in range(len(FRONTAGES)):
            for detailed in (False, True):
                name = f'Ward {style} {variant} '+('frontage' if detailed else 'skyline')
                scene.share_model(name,shop_row(style,variant,detailed))
    for i,form in enumerate(FORMS):
        model = Scene()
        draw_tower(model,0,0,24,15,0,-1,(52,64,72,58,44,55,69,58,81)[i],form,2*i+1,14311+i,Polygon())
        scene.share_model('Ward tower '+form,model)
    for kind in BUILDINGS:
        for v in range(3):
            scene.share_model(f'Ward {kind} {v}',building_model(kind,v))
    for name in CIVIC_SITES:
        scene.share_model(name,civic_site(name))
    for kind in COURTS:
        scene.share_model('Ward '+kind,public_court(kind))


def aligned_lots(block):
    """Rotate to the longest frontage, subdivide, then fit against the real curb."""
    corners = list(block.minimum_rotated_rectangle.exterior.coords)
    a,b = max(zip(corners,corners[1:]), key=lambda e:math.dist(*e))
    angle = math.atan2(b[1]-a[1],b[0]-a[0]) % math.pi
    local = affinity.rotate(block,-angle,origin=(0,0),use_radians=True)
    x0,z0,x1,z1 = local.bounds
    nx = max(1,round((x1-x0)/33))
    nz = max(1,round((z1-z0)/22))
    dw,dd = (x1-x0)/nx,(z1-z0)/nz
    c,s = math.cos(angle),math.sin(angle)
    for row in range(nz):
        for col in range(nx):
            x,z = x0+dw*(col+.5), z0+dd*(row+.5)
            shape = box(x-dw*.48,z-dd*.47,x+dw*.48,z+dd*.47)
            if local.covers(shape):
                width,depth = dw*.96,dd*.94
            else:
                cell = local.intersection(shape)
                if cell.area < 58:
                    continue
                x,z = cell.centroid.coords[0]
                bx,bz,ex,ez = cell.bounds
                width,depth = min(dw*.96,ex-bx),min(dd*.94,ez-bz)
                for _ in range(8):
                    if cell.covers(box(x-width/2,z-depth/2,x+width/2,z+depth/2)):
                        break
                    width *= .88
                    depth *= .88
                else:
                    continue
            if width < 8 or depth < 6:
                continue
            yield (x*c-z*s,x*s+z*c,angle+(math.pi if row<nz/2 else 0),width,depth)


class NeighborhoodPalette:
    """Keep copies and similar silhouettes apart, including across street corners."""
    def __init__(self):
        self.cells = {}
        self.rng = random.Random(200719)

    def choose(self, x, z, preferred, alternatives, gap=84):
        cx,cz = math.floor(x/84),math.floor(z/84)
        radius = math.ceil(gap/84)
        nearby = {}
        families = {}
        for i in range(cx-radius,cx+radius+1):
            for j in range(cz-radius,cz+radius+1):
                for px,pz,name,family in self.cells.get((i,j),()):
                    distance = math.hypot(px-x,pz-z)
                    nearby[name] = min(nearby.get(name,gap),distance)
                    families[family] = min(families.get(family,gap),distance)

        def spacing(option):
            name,family = option
            return min(1,nearby.get(name,gap)/gap,families.get(family,gap)/(gap*.43))

        for pool in (preferred,alternatives):
            clear = [option for option in pool if spacing(option)>=1]
            if clear:
                chosen = self.rng.choice(clear)
                break
        else:
            chosen = max(preferred+alternatives,key=lambda o:(spacing(o),self.rng.random()))
        self.cells.setdefault((cx,cz),[]).append((x,z,*chosen))
        return chosen[0]


def row_options(trade, detailed):
    suffix = 'frontage' if detailed else 'skyline'
    return [(f'Ward {trade} {i} {suffix}',trade+' row') for i in range(len(FRONTAGES))]


def building_options(style):
    return [(f'Ward {kind} {v}',kind) for kind in USES[style] for v in range(3)]


def populate_wards(scene, parcels, core, sea):
    models(scene)
    rng = random.Random(71211)
    palette = NeighborhoodPalette()
    blocks = [(p,list(aligned_lots(p))) for p in sorted(parts(parcels),key=lambda p:(p.bounds[1],p.bounds[0])) if p.area>=65]
    sites = [(x,z) for _,lots in blocks for x,z,_,w,d in lots if w>=23 and d>=13]
    civic = {}
    for name, target in CIVIC_SITES.items():
        pos = min(sites,key=lambda site:math.dist(site,target))
        sites.remove(pos)
        civic[pos] = name
    for block, lots in blocks:
        cx,cz = block.representative_point().coords[0]
        coast = sea.distance(Point(cx,cz))
        style = min(DISTRICTS,key=lambda ward:math.hypot(cx-ward[1],cz-ward[2]))[0]
        if coast < 64:
            style = 'quay'
        yard = {'iron':'#645f69','malt':'#776a65','quay':'#586d72','stoop':'#635d63',
                'lantern':'#655766','loop':'#626573'}[style]
        scene.layer='Ward pavements'
        scene.slab(block,-.013,yard,'Ballast' if style in ('iron','malt') else WALK[style])
        tower_used = False
        for x,z,angle,w,d in lots:
            point = Point(x,z)
            distance = core.distance(point)
            detailed = distance < 215
            hub = max(1-math.hypot(x-hx,z-hz)/reach for hx,hz,reach in HUBS)
            if (x,z) in civic:
                name = civic[x,z]
                sx = sz = min(1.17,w/31,d/17)
                height = 46
            elif w>20 and d>13 and not tower_used and coast>35 and rng.random()<hub*.43:
                form = rng.choice(FORMS)
                name = palette.choose(x,z,[('Ward tower '+form,form)],
                                      [('Ward tower '+other,other) for other in FORMS],165)
                sx = sz = min(1.12,w/26,d/17)
                tower_used = True
                height = 90
            elif w>20 and d>11 and rng.random()<(.13 if style in ('iron','malt','quay') else .07):
                kind = {'iron':'machine hall','malt':'machine hall','quay':'concourse',
                        'stoop':'glasshouse','lantern':'concourse','loop':'glasshouse'}[style]
                name = palette.choose(x,z,[('Ward '+kind,kind)],building_options(style),110)
                sx,sz = w/32,d/18
                height = 43
            else:
                trade = rng.choice(NEIGHBORS[style]) if rng.random()<.26 else style
                bay = rng.randrange(4)
                rows = row_options(trade,detailed)
                compounds = building_options(style)
                if w >= 19 and d >= 10 and palette.rng.random() < .43:
                    name = palette.choose(x,z,compounds,rows)
                else:
                    related = [o for neighbor in NEIGHBORS[trade] for o in row_options(neighbor,detailed)]
                    alternate = rows+related
                    if w>=19 and d>=10:
                        alternate += compounds
                    name = palette.choose(x,z,[rows[bay],rows[bay+4]],alternate)
                sx,sz = w/32,d/18
                height = 58
            # Near buildings remain individually addressable by the venue reveal.
            # At minimum tilt their cast silhouette can reach 3.82 plan units per unit of height.
            batchable = distance > height*3.85 + 55
            scene.instances[name].append((x,z,angle,sx,sz,batchable))
