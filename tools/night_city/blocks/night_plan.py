"""Fit the working night city to the original street survey and waterfront."""
from collections import defaultdict
import copy
import math
from pathlib import Path
import sqlite3

from shapely import from_wkb, STRtree
from shapely.affinity import affine_transform
from shapely.geometry import LineString, Point, box
from shapely.ops import substring, unary_union

from compact_streets import alignments, parcels, street_edges
from city_mesh import rect

SCALE = .68
# Mesh and navigation use a common world scale. Packing the source survey
# here leaves the sizes of buildings, vehicles and public streets intact.
PLAY_SCALE = .65 / .82
X0, Z0 = round(600*(1-SCALE)), round(400*(1-SCALE))
WIDTH = {'arterial':6.7,'collector':5.2,'east':5.5,'west':5.5,'local':3.7,'foot':1.9}
GROUPS = [['house','home2'],['apartment','home1'],['store','shop1'],['pawn','shop2'],
          ['jazz','club1'],['lounge','club2'],['bar','punch'],['gas','station1']]
# Every possible tenant of a site fits this envelope, including the forecourt.
def lease_extent(key):
    if key=='grand':return (26,17,26,18)
    if key=='alley':return (17,14,17,13)
    if key in ('gas','station1'):return (22,13,22,13)
    if key in ('jazz','club1'):return (19,12,19,13)
    if key=='motel':return (24,9,14,10)
    return (15,9,15,10)

# Follower, leading landmark, viewing street and spacing along its centerline.
PROMENADES = {
    'arcade':('clock','Exchange Street',63),
    'diamond':('stacks','Canal Road',72),
    'bowling':('comet','Crown Turnpike',53),
    'terrace':('tank','Reservoir Rise',55),
    'quay':('fish','Marquee Avenue',67),
}
# Survey target, architectural envelope (west, north, east, south), and palette.
PLACES = [
 ('clock','Civic Exchange','civic',(538,411),(-16,-10,16,22),'45f6dc','ffbd53'),
 ('bank_west','Mint Exchange Tower','commercial',(508,350),(-9,-13,9,13),'45f6dc','ffbd53'),
 ('bank_east','Brass Exchange Tower','commercial',(593,395),(-11,-13,11,13),'ffbd53','45f6dc'),
 ('diamond','Last Inning Field','green',(773,745),(-28,-25,28,17),'8fdd71','ffc35f'),
 ('stacks','Three Sisters Works','employment',(432,665),(-33,-14,31,25),'ff743d','49dcda'),
 ('turntable','Turntable Seven','employment',(540,44),(-32,-32,32,16),'ffb83d','7187eb'),
 ('tank','Cistern Gardens','green',(110,152),(-24,-11,24,15),'45e5ac','d6ad58'),
 ('fan','Palace Gardens','green',(1115,457),(-21,-15,21,14),'ffd66e','67e7ce'),
 ('comet','Blue Comet Drive-In','commercial',(330,551),(-16,-14,16,11),'45eeff','ff548a'),
 ('wheel','Tide Engine','quayside',(980,589),(-22,-16,15,10),'57c4f3','fa9366'),
 ('glass','Crown Glassworks','employment',(616,627),(-25,-18,25,11),'45eac6','c697ff'),
 ('fish','Net Exchange','quayside',(782,199),(-20,-16,20,10),'38efbc','ff9677'),
 ('school','Lantern School','civic',(202,356),(-21,-16,17,10),'ffbd49','f77486'),
 ('quay','Custom House Pier','quayside',(992,233),(-25,-16,20,9),'48dbdd','ffa759'),
 ('bus','Union Terminal','civic',(468,119),(-24,-18,24,11),'ffc155','50c4f1'),
 ('motor','Marquee Motor Court','commercial',(335,208),(-21,-19,21,8),'ff579a','36e7df'),
 ('allotment','Alder Allotments','green',(145,693),(-24,-23,27,24),'81dc79','eeb761'),
 ('terrace','Switchback Row','housing',(190,128),(-24,-14,24,7),'ffad79','49abab'),
 ('gable','Gable Terrace','housing',(127,282),(-24,-14,24,7),'86d384','ffa782'),
 ('alley','Matchbook Court','housing',(245,578),(-24,-17,16,7),'ff755f','ffb742'),
 ('press','Letterpress Yard','mixed',(380,281),(-19,-15,19,9),'ff685b','8cd8ce'),
 ('arcade','Silver Ribbon Arcade','commercial',(655,396),(-20,-18,20,12),'ff49ac','59dbed'),
 ('radio','Radio 77','commercial',(703,259),(-14,-17,14,7),'ff546f','ffd57a'),
 ('theatre','Peacock Theatre','commercial',(836,391),(-18,-17,18,12),'aa74ff','ff598b'),
 ('bowling','Velvet Bowl','mixed',(391,469),(-16,-16,16,8),'ffc04e','ff5d93'),
 ('bazaar','Night Bazaar','mixed',(699,477),(-19,-10,19,10),'ff4e95','ffc144'),
 ('baths','Neon Baths','civic',(881,538),(-22,-17,24,9),'4feacb','8492ff'),
 ('dynamo','Dynamo Switchyard','employment',(456,735),(-22,-10,22,4),'70a9ff','fabe56'),
 ('auction','Freight Auction','employment',(592,575),(-25,-16,20,9),'ffad5d','5bded1'),
 ('levee','Floodgate Steps','quayside',(902,707),(-20,-10,21,17),'4be2e8','f7b174'),
]
SPARES = {
 'home1':('Garden Duplex',(188,134),'Reservoir Rise','West Ward'), 'home2':('Pump House',(249,477),'Foundry Road','West Ward'),
 'shop1':('Bluefin Supply',(152,663),'Garden Street','West Ward'),'shop2':('Lot Office',(344,735),'Canal Road','Foundry Ward'),
 'club1':('Club Seventy-Seven',(818,422),'Arcade Street','The Exchange'),'club2':('Steam Room',(676,49),'Depot Road','Station Ward'),
 'station1':('Dynamo Service',(889,241),'Crown Turnpike','North Quay')}

def xy(pt):
    return [round(X0+pt[0]*SCALE,3),round(Z0+pt[1]*SCALE,3)]

def survey():
    data={}
    file=Path(__file__).resolve().parent.parent/'survey.gpkg'
    with sqlite3.connect(file.as_uri()+'?mode=ro',uri=True) as db:
        for table in ('blocks','footprints','land_use','rail','rear_lanes','signals','water_landscape','bus_service'):
            transform=[SCALE/1.6,0,0,-SCALE/1.6,X0,Z0+800*SCALE]
            data[table]=[(affine_transform(from_wkb(blob[8:]),transform),*fields)
                for _,blob,*fields in db.execute(f'SELECT * FROM {table} ORDER BY fid')]
    return data

def plan(base):
    data=survey()
    lines=alignments()
    parcels(data,lines,lambda g:affine_transform(g,[SCALE,0,0,SCALE,X0,Z0]),WIDTH)
    src=street_edges(base,lines)
    net=dict(venues=copy.deepcopy(base['venues']),landmarks=copy.deepcopy(base['landmarks']),nodes=[],
        edges=[],blocks=len(data['blocks']),metersPerUnit=1.32,bounds=[X0,Z0,1200-X0,800-Z0],leases=[],leaseGroups=GROUPS,
        bus=[xy(pt) for pt in base['bus']],rail=[],signals=len(data['signals']),streets=len(lines))
    roads=[LineString([xy(p) for p in e['p']]) for e in src];road_tree=STRtree(roads)
    frame=box(*net['bounds']);raw_rail,rail_name,level=data['rail'][0]
    rail=raw_rail.intersection(frame);data['rail']=[(rail,rail_name,level)];net['rail']=[list(pt) for pt in rail.coords]
    water=unary_union([g for g,_,kind in data['water_landscape'] if kind=='water'])
    corridors=unary_union([road.buffer(WIDTH[e['kind']]) for road,e in zip(roads,src)]+[rail.buffer(3.5),water])
    yards=[g.difference(corridors) for g,*_ in data['land_use']]
    data['bounds']=net['bounds'];data['reservations']=[];data['promenades']=[]
    venues={v['id']:v for v in net['venues']};marks={m['id']:m for m in net['landmarks']}
    road_nodes={tuple(pt):i for i,pt in enumerate(net['nodes'])};cuts=defaultdict(list)
    def node(pt):
        key=tuple(round(a,3) for a in pt)
        if key not in road_nodes:road_nodes[key]=len(net['nodes']);net['nodes'].append(list(key))
        return road_nodes[key]
    def link(pts,name,kind,one=False,driveway=False):
        pts=[list(p) for p in pts];a=node(pts[0]);b=node(pts[-1])
        if a!=b:
            net['edges'].append(dict(a=a,b=b,p=pts,name=name,kind=kind,one=one,driveway=driveway,
                                     m=round(LineString(pts).length*net['metersPerUnit'],3)))
        return b
    def cut(i,d):
        pt=roads[i].interpolate(d).coords[0];cuts[i].append(d);return pt
    def reserve(g):
        data['reservations'].append(g)
    vehicle_streets={e['name'] for e in src if e['kind']!='foot'}
    public_roads=[affine_transform(lines[name],[SCALE,0,0,SCALE,X0,Z0]) for name in sorted(vehicle_streets)]
    public_tree=STRtree(public_roads)
    # Number each surveyed interval between junctions. The same curb address
    # belongs to the property on every seed, including when its tenant moves.
    number_lines=dict(zip(sorted(vehicle_streets),public_roads))
    house_numbers={}
    for street,line in number_lines.items():
        if line.coords[0]>line.coords[-1]:line=LineString(list(line.coords)[::-1])
        edges=[r for r,e in zip(roads,src) if e['name']==street]
        chain=sorted({0.,round(line.length,3),*(round(line.project(Point(p)),3) for r in edges for p in (r.coords[0],r.coords[-1]))})
        splits=[chain[0]]
        for along in chain[1:]:
            if along-splits[-1]>1:splits.append(along)
        house_numbers[street]=(line,splits,set())
    def address_for(street,curb,center):
        line,cuts_on_street,taken=house_numbers[street];s=line.project(Point(curb))
        i=next((k for k in range(len(cuts_on_street)-1) if s<=cuts_on_street[k+1]),len(cuts_on_street)-2)
        a=line.interpolate(max(0,s-.5));b=line.interpolate(min(line.length,s+.5))
        side=int((b.x-a.x)*(center.y-curb[1])-(b.y-a.y)*(center.x-curb[0])>0)
        rank=min(48,max(0,round(48*(s-cuts_on_street[i])/max(1,cuts_on_street[i+1]-cuts_on_street[i]))))
        options=[100*(i+1)+2*j+side for j in sorted(range(50),key=lambda j:abs(rank-j))]
        number=next(v for v in options if v not in taken);taken.add(number)
        return number
    used=[];flagships=[];addresses={}
    street_frontages=defaultdict(list)
    block_shapes=[g for g,_ in data['blocks']];block_tree=STRtree(block_shapes)
    for key in ['grand','alley','jazz','club1','gas','station1','motel','store','house','apartment','pawn','bar','lounge','punch',*(k for k in SPARES if k not in ('station1','club1'))]:
        v=venues.get(key)
        if v:
            name,target,ward=v['name'],v['ref'],v['ward']
            preferred=next((name for name in lines if name in v['address']),None)
        else:name,target,preferred,ward=SPARES[key]
        if key=='grand':preferred='Harbor Road'
        if key=='alley':target,preferred,ward=(362,376),'Exchange Street','Station Ward'
        if key=='pawn':target,preferred=(337,76),'Depot Road'
        if key=='gas':target,preferred=(650,126),'Marquee Avenue'
        if key=='store':preferred='Lantern Lane'
        family = 'gas' if key in ('gas','station1') else 'jazz' if key in ('jazz','club1') else key
        left,back,right,front=lease_extent(key)
        target=Point(xy(target));options=[]
        # Both seeded pump sites have an assigned block. Keep the complete
        # forecourt inside it, including at the bend west of Palace Crescent.
        forecourt_block=block_shapes[int(block_tree.nearest(target))] if family=='gas' else None
        setback=18 if key=='station1' else 3.6
        for i in road_tree.query(target.buffer(166)):
            if src[i]['kind']=='foot':continue
            if forecourt_block is not None and src[i]['name']!=preferred:continue
            road=roads[i]
            for d in range(3,int(road.length)-2,3):
                p=road.interpolate(d);a=road.interpolate(d-1);b=road.interpolate(d+1)
                if abs(b.x-a.x)<.48:continue
                cx,cz=p.x,p.y-front-setback-WIDTH[src[i]['kind']]
                lot=box(cx-left,cz-back,cx+right,cz+front)
                if forecourt_block is not None and not forecourt_block.covers(lot):continue
                score=target.distance(Point(cx,cz))+(0 if src[i]['name']==preferred else 32)
                options.append((score,int(i),d,cx,cz,lot))
        for _,i,d,cx,cz,lot in sorted(options,key=lambda a:a[0]):
            if not frame.covers(lot) or corridors.intersects(lot) or any(lot.intersects(g) for g in used):continue
            center=Point(cx,cz)
            # Steam Room and the Marquee pumps face opposite streets of one block.
            if any(center.distance(at)<(60 if (key,neighbor)==('club2','gas') else 72)
                   for neighbor,at in addresses.items()):continue
            # Reserve all alternate leases, too. Even an unlucky seed cannot line
            # three destinations up on one street, or put two on the same block face.
            street=src[i]['name']
            frontages=street_frontages[street]
            if len(frontages)>=2 or any(edge==i or center.distance(at)<150 for edge,at in frontages):continue
            if family in ('gas','jazz','grand'):
                face=block_shapes[int(block_tree.nearest(center))]
                # The alternate pump island faces the club across the turnpike.
                # It still needs a separate block and the normal 72-unit gap.
                min_gap,min_crossings=(72,1) if key=='station1' else (103,2)
                if any(other!=family and (center.distance(at)<min_gap or face.equals(block) or
                                         len(public_tree.query(LineString([center,at]),predicate='intersects'))<min_crossings)
                       for other,at,block in flagships):continue
            curb=cut(i,d);door=[round(cx,3),round(cz+(-4 if key=='alley' else front-.7),3)]
            access=LineString([curb,door]).buffer(1.8)
            if any(access.intersects(g) for g in used):cuts[i].pop();continue
            number=address_for(street,curb,center)
            addr=f'{number} {street}'
            if key=='alley':
                nd=link([curb,door],'Matchbook passage','foot',driveway=True)
            else:
                nd=link([curb,door],street,'local',driveway=True)
            site=dict(id=key,name=name,ref=[round(cx,3),round(cz,3)],door=door,node=nd,address=addr,street=street,number=number,ward=ward,height=12,width=left+right)
            net['leases'].append(site)
            if v:v.update(site)
            addresses[key]=center;used.append(lot.union(access).buffer(2.5));reserve(used[-1])
            frontages.append((i,center))
            if family in ('gas','jazz','grand'):flagships.append((family,center,face))
            break
        else:raise ValueError('No curb for '+key)
    motel=venues['motel'];x,z=motel['ref'];door=[x-15,z+6.0]
    venues['room'].update(ref=[x-15,z],door=door,node=link([motel['door'],door],'Motel Mews','foot'),address=motel['address']+' · Room 7',ward=motel['ward'],height=5)
    # Board the boat from the surveyed public boardwalk. The dock and the
    # eastern beach gate are separate pedestrian destinations.
    beach=next(g for g,_,kind in data['water_landscape'] if kind=='sand')
    navigable=water.difference(beach)
    quay_edges=[i for i,e in enumerate(src) if e['name']=='Quayside Walk']
    berths=[]
    for i in quay_edges:
        road=roads[i]
        for d in range(1,int(road.length),2):
            p=road.interpolate(d)
            for setback in (18,21,24,27,30):
                x,z=p.x,p.y-setback
                hull=box(x-16.4,z-5.9,x+16.4,z+5.9)
                launch_water=box(x-10,z-23,x+25,z-7)
                landing=box(x-20,z+6,x+20,z+10)
                if not all(navigable.covers(g) for g in (hull,launch_water)):continue
                if min(rail.distance(g) for g in (hull,launch_water,landing))<6:continue
                berth_score=setback*1.4+p.distance(beach.centroid)
                berths.append((berth_score,i,d,x,z))
    if not berths:raise ValueError('The Delta Queen requires open water clear of the freight span.')
    _,i,d,x,z=min(berths);curb=cut(i,d);dock=[x,z+8]
    venues['queen'].update(ref=[x,z],door=dock,node=link([curb,dock],'Queen Gangway','foot'),height=15)
    gate=list(beach.representative_point().coords[0])
    i=min(quay_edges,key=lambda i:roads[i].distance(Point(gate)))
    access=cut(i,roads[i].project(Point(gate)))
    venues['beach'].update(ref=gate,door=gate,node=link([access,gate],'Beach Steps','foot'),height=2)
    reserve(box(x-20,z-6,x+20,z+10));reserve(LineString([curb,dock]).buffer(1.8))
    reserve(beach);reserve(LineString([access,gate]).buffer(1.5))
    net['gangway']=[list(curb),dock]
    for i,(e,line) in enumerate(zip(src,roads)):
        ds=[0,*sorted({d for d in cuts[i] if .01<d<line.length-.01}),line.length]
        for a,b in zip(ds,ds[1:]):link(substring(line,a,b).coords,e['name'],e['kind'],e['one'])
    # Each signature building gets an actual buildable site near its historic
    # district. Score the complete footprint so curves can pass beside it.
    blocks=[];positions={};busy=unary_union(data['reservations'])
    view_streets={name:affine_transform(g,[SCALE,0,0,SCALE,X0,Z0]) for name,g in lines.items()}
    leads={v[0]:v[1] for v in PROMENADES.values()};net['sightlines']=[]
    # Allocate each street's pair before smaller buildings can interrupt its view.
    ordered={place[0]:place for place in PLACES}
    pairs=[key for follower,(lead,_,_) in PROMENADES.items() for key in (lead,follower)]
    for key in pairs+[k for k in ordered if k not in pairs]:
        style,name,use,goal,extent,primary,second=ordered[key]
        target=Point(xy(goal));best=None;axis=None;street=None
        if style in leads:street=view_streets[leads[style]]
        if style in PROMENADES:
            lead,street_name,offset=PROMENADES[style];street=view_streets[street_name]
            axis=positions[lead];target=street.interpolate(street.project(axis)+offset)
        tx,tz=target.coords[0]
        for i in sorted(range(len(yards)),key=lambda i:yards[i].distance(target)):
            yard=yards[i]
            if yard.is_empty or (best and yard.distance(target)>best[0]+3):continue
            w=extent[2]-extent[0];h=extent[3]-extent[1];l,t,r,b=yard.bounds
            if w>r-l or h>b-t:continue
            for cz in range(math.ceil(t-extent[1]),math.floor(b-extent[3])+1,3):
                for cx in range(math.ceil(l-extent[0]),math.floor(r-extent[2])+1,3):
                    score=math.hypot(tx-cx,tz-cz)+(0 if data['land_use'][i][1]==use else 7)
                    if best and score>=best[0]:continue
                    site=box(cx+extent[0],cz+extent[1],cx+extent[2],cz+extent[3])
                    if not yard.covers(site) or busy.intersects(site.buffer(2)):continue
                    pos=Point(cx,cz)
                    if street is not None:score+=.7*street.distance(site)
                    if axis is not None:
                        sight=LineString([axis,pos]).buffer(2.7).difference(positions[lead+'_pad'].buffer(.05))
                        if busy.intersects(sight):continue
                    if best is None or score<best[0]:best=(score,i,cx,cz,site)
        if best is None:raise ValueError('No buildable parcel for '+name)
        _,i,cx,cz,site=best;pad=site.buffer(2);positions[style]=Point(cx,cz);positions[style+'_pad']=pad
        reserve(pad);busy=busy.union(pad)
        if axis is not None:
            sight=LineString([axis,positions[style]])
            paving=sight.buffer(1.45,cap_style='flat').difference(busy.union(corridors))
            data['promenades'].append((paving,'#'+primary))
            reserve(sight.buffer(3.8));busy=busy.union(data['reservations'][-1])
            net['sightlines'].append(dict(start=lead,end=style,street=street_name))
        block=dict(name=name,style=style,use=use,at=[cx,cz],color='#'+primary,second='#'+second,shape=yards[i],parcel=i)
        blocks.append(block)
        if style in marks:marks[style].update(at=[cx,cz],site=name)
    # Find room on the bus's right-hand pavement before placing infill. The
    # recorded stop and its shelter share one cross-section of the circuit.
    transit=LineString(net['bus']);shelters=[];service=[]
    for geom,name,kind in data['bus_service']:
        if kind!='stop':
            service.append((geom,name,kind));continue
        stop=transit.project(geom);found=False
        for shift in [0,*[d for k in range(1,26) for d in (k*2,-k*2)]]:
            dist=(stop+shift)%transit.length
            curb=transit.interpolate(dist);a=transit.interpolate(max(0,dist-1));b=transit.interpolate(min(transit.length,dist+1))
            angle=math.atan2(b.y-a.y,b.x-a.x)
            i=int(road_tree.nearest(curb))
            if src[i]['name']!=name:continue
            setback=WIDTH[src[i]['kind']]+1.9
            x=curb.x-setback*math.sin(angle);z=curb.y+setback*math.cos(angle)
            pad=rect(x,z,7.5,2.95,angle)
            if not frame.covers(pad) or busy.intersects(pad) or corridors.intersects(pad):continue
            reserve(pad.buffer(.6));busy=busy.union(data['reservations'][-1])
            shelters.append((x,z,angle));service.append((curb,name,kind));found=True;break
        if not found:raise ValueError('No clear bus boarding area on '+name)
    data['bus_service']=service;data['shelters']=shelters
    lift=rail.interpolate(rail.project(Point(xy((958,111)))));marks['lift']['at']=[lift.x,lift.y]
    d=rail.project(lift);a=rail.interpolate(d-4);b=rail.interpolate(d+4);net['bridgeAngle']=math.atan2(b.y-a.y,b.x-a.x)
    data['landmarks']=[(g,'','','','') for g in data['reservations']]
    net['camera']={b['style']:b['at'] for b in blocks}
    def on_road(name,target):
        point=Point(xy(target))
        road=min((g for g,e in zip(roads,src) if e['name']==name),key=lambda g:g.distance(point))
        return list(road.interpolate(road.project(point)).coords[0])
    net['camera'].update(turnpike=on_road('Crown Turnpike',(562,433)),crescent=on_road('Palace Crescent',(926,316)),
                         terraces=on_road('Gable Terrace',(157,253)))
    city_center=net['camera']['turnpike'];clock=net['camera']['clock']
    net['camera']['center']=[.62*a+.38*b for a,b in zip(city_center,clock)]

    return net,data,blocks


def compact_network(net):
    # Keep the survey frame for authoring. Bake the same horizontal transform
    # into the mesh, addresses, routes, walkers and circulation sheet at export.
    from shapely.geometry import mapping, shape
    k=PLAY_SCALE;ox=600*(1-k);oz=400*(1-k)
    def point(p):return [round(ox+k*p[0],5),round(oz+k*p[1],5)]
    def line(coords):return [point(p) for p in coords]
    for key in ('bounds','terrainBounds'):
        bounds=net[key];net[key]=point(bounds[:2])+point(bounds[2:])
    for key in ('nodes','rail','bus','gangway'):net[key]=line(net[key])
    for e in net['edges']:
        e['p']=line(e['p'])
        e['m']=round(LineString(e['p']).length*net['metersPerUnit'],3)
    for site in net['leases']+net['venues']:
        site['ref']=point(site['ref']);site['door']=point(site['door'])
    for m in net['landmarks']:m['at']=point(m['at'])
    for b in net['blockFrontages']:
        b['at']=point(b['at']);b['walk']=line(b['walk'])
    for district in net['districts']+net['civicSites']:district['at']=point(district['at'])
    for tower in net['skyline']:
        tower['at']=point(tower['at']);tower['width']*=k;tower['depth']*=k
    for event in net['streetLife']:event['at']=point(event['at'])
    for path in net['shopWalks']+net['alleys']:path['path']=line(path['path'])
    for alley in net['alleys']:alley['width']*=k
    net['camera']={key:point(p) for key,p in net['camera'].items()}
    for features in net['survey'].values():
        for feature in features:
            feature[0]=mapping(affine_transform(shape(feature[0]),[k,0,0,k,ox,oz]))
    net['planScale']=k
    return k,(ox,0,oz)
