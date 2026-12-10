"""Lay out continuous street walls, mid-block passages and working sidewalks."""
from collections import defaultdict
import math
import random

from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import linemerge, nearest_points, unary_union, substring

from city_mesh import parts
from night_plan import WIDTH
from skyline import build_skyline
from street_trades import STREETS, theme, storefront

def lines_of(geom):
    if geom.geom_type=='LineString':return [geom] if not geom.is_empty else []
    return [line for g in getattr(geom,'geoms',()) for line in lines_of(g)]

def public_lines(net):
    names=defaultdict(list);kinds={}
    for e in net['edges']:
        if e['driveway'] or e['name'] in ('Motel Mews','Beach Steps','Queen Gangway'):continue
        names[e['name']].append(LineString(e['p']));kinds[e['name']]=e['kind']
    roads=[]
    for name,segments in names.items():
        line=unary_union(segments)
        if line.geom_type!='LineString':line=linemerge(line)
        roads.extend((piece,name,kinds[name]) for piece in lines_of(line))
    return roads

def along(line,d,offset):
    p=line.interpolate(d);a=line.interpolate(max(0,d-.22));b=line.interpolate(min(line.length,d+.22))
    length=math.hypot(b.x-a.x,b.y-a.y) or 1
    return (p.x-offset*(b.y-a.y)/length,p.y+offset*(b.x-a.x)/length)

def ribbon(line,start,end,near,far):
    count=max(1,math.ceil((end-start)/5))
    cuts=[start+(end-start)*k/count for k in range(count+1)]
    shape=Polygon([along(line,t,near) for t in cuts]+[along(line,t,far) for t in reversed(cuts)])
    return shape if shape.is_valid else shape.buffer(0)

def passage_plan(data,roads,keep):
    # A passage must actually open on two public sidewalks. Clip its ends at
    # the street centerlines and reserve the entire interior before placing shops.
    road_tree=STRtree([r[0] for r in roads]);result=[]
    for idx,(face,_) in enumerate(data['blocks']):
        estate=data['districts'][idx];best=None
        if face.area<450:continue
        center=face.representative_point()
        for deg in (0,90,35,-36,66,-70,17):
            u,v=math.cos(math.radians(deg)),math.sin(math.radians(deg))
            for dist in (0,-12,12,-24,24,-38,38):
                x,z=center.x-v*dist,center.y+u*dist
                cut=LineString([(x-u*1400,z-v*1400),(x+u*1400,z+v*1400)])
                for seg in lines_of(cut.intersection(face)):
                    if not 24<seg.length<136:continue
                    ends=[Point(seg.coords[j]) for j in (0,-1)]
                    a,b=[int(road_tree.nearest(pt)) for pt in ends]
                    if a==b or any(roads[i][0].distance(pt)>.08 for i,pt in zip((a,b),ends)):continue
                    clear=substring(seg,WIDTH[roads[a][2]]+.22,seg.length-WIDTH[roads[b][2]]-.22)
                    width=1.23 if estate['form'] in ('arcade','gallery','villa') else 1.55
                    if clear.length<10 or clear.buffer(width+.2).intersects(keep):continue
                    score=abs(clear.length-48)+abs(dist)*.21+abs(deg)%30*.1
                    if best is None or score<best[0]:best=(score,clear,width,estate)
        if best:result.append(best[1:])
    return result

class Plots:
    """Nearby already-built footprints, indexed as they enter the layout."""
    def __init__(self):self.cells=defaultdict(list);self.geometry=[]
    def keys(self,g):
        a,b,c,d=g.bounds
        for i in range(math.floor(a/24),math.floor(c/24)+1):
            for j in range(math.floor(b/24),math.floor(d/24)+1):yield i,j
    def neighbors(self,g):
        return [self.geometry[i] for i in {i for k in self.keys(g) for i in self.cells[k]}]
    def add(self,g):
        idx=len(self.geometry);self.geometry.append(g)
        for k in self.keys(g):self.cells[k].append(idx)

# Different sidewalk materials, joints and curb markings are visible between shops.
PAVING={'loop':('#888592','#b7a38c'),'lantern':('#675066','#a87672'),
        'malt':('#9a7865','#c8a27a'),'quay':('#89705d','#bb997b'),
        'iron':('#677481','#92a2a9'),'stoop':('#845e60','#b38777')}

from ground_materials import WALK

def pavement_ink(data,poly,stroke):
    for land,line,start,end,side,near,far,style in data['sidewalks']:
        color,joint=PAVING[style];poly(land,color,WALK[style])
        duty={'quay':1.25,'lantern':2.8,'loop':4.5,'stoop':3.1,'malt':3.7,'iron':4.5}[style]
        n=math.ceil((end-start)/duty)
        for j in range(n):
            t=start+(end-start)*(j+.4)/n
            cut=LineString([along(line,t,side*near),along(line,t+(.96 if style=='stoop' else 0),side*far)])
            for part in lines_of(cut.intersection(land)):stroke(part.coords,joint,.20 if style=='quay' else .29)
        if style in ('loop','iron','lantern'):
            for shift in ([.55,1.0] if style=='loop' else [.76]):
                points=[along(line,start+(end-start)*k/6,side*(near+shift)) for k in range(7)]
                for path in lines_of(LineString(points).intersection(land)):
                    stroke(path.coords,{'loop':'#ceb782','lantern':'#d3a660','iron':'#536371'}[style],.27 if style=='loop' else .45)
    for path,width,estate in data['passages']:
        stroke(path.coords,'#43566a',width*2,'Asphalt')
        if estate['form'] in ('gallery','arcade'):stroke(path.coords,'#886b66',width*1.48,'Setts')
        for i in range(4,int(path.length)-2,8):
            stroke([along(path,i,-width*.8),along(path,i,width*.8)],'#89918c',.24)

def furnish_passages(s,data,roads):
    # Mark both mouths of a real cut-through. All ground furniture sits beyond
    # the clear walking strip. Neighbouring shops leave a recess for the jambs.
    s.layer='Public passage fittings'
    for ln,width,estate in data['passages']:
        _,name,_=min(roads,key=lambda item:item[0].distance(Point(ln.coords[0])))
        style=theme(name,*ln.coords[0],estate)
        for end in (3.3,ln.length-3.3):
            a,b=(along(ln,end,side*(width+.16)) for side in (-1,1))
            if style in ('lantern','stoop','loop'):
                for x,z in (a,b):s.pole(x,z,.06,4.1,.10,'#635e68',sides=5)
                mx,mz=(a[0]+b[0])/2,(a[1]+b[1])/2
                for x,z in (a,b):s.beam((x,4.19,z),(mx,3.86,mz),.06,'#8d7c77')
                for k in (.2,.5,.8):
                    x=a[0]+k*(b[0]-a[0]);z=a[1]+k*(b[1]-a[1])
                    c='#ff9974' if style=='lantern' else '#e6c497' if style=='stoop' else '#8cf1df'
                    s.pole(x,z,3.33,.48,.21,c,'Neon',sides=8,tip=.17)
            else:
                for x,z in (a,b):
                    s.pole(x,z,.08,.73,.15,'#788886',sides=6)
                    s.pole(x,z,.58,.12,.16,'#f0b568','Neon',sides=6)

def street_event(f,style,estate,trade,seed):
    # Each activity is a real mesh animation shared by Godot and WebGL.
    s=f.s;w=f.w;rng=random.Random(seed);phase=rng.uniform(0,math.tau)
    name=estate['name']+' '+style+' '+str(seed)
    q=STREETS[style][1];span=min(w*.25,2.55);z=1.35
    def motion(part,x,h,depth,axis,pose):s.moving(name+' '+part,f.at(x,h,depth),axis,pose)
    def actor(x,z,coat):
        f.box(x,.12,z,.48,.54,.36,'#394557');f.box(x,.62,z,.62,.63,.42,coat)
        f.post(x,1.26,z,.23,.37,'#d1a587',n=6)
    if trade in ('records','time'):
        # An outsize vinyl record or watch face above the dealer's window.
        # The tilted platter remains readable while travelling overhead.
        actor(-span,z,'#af6970');f.box(0,.2,z,2.12,.89,.78,'#805868')
        motion('shop display',0,2.17,z,(0,1,0),lambda t:((0,0,0),t*math.tau/12+phase))
        f.post(0,2.14,z,1.08,.12,'#344652',n=20)
        f.post(0,2.27,z,.42,.09,q,n=12,mat='Neon')
        f.beam((0,2.39,z),(.83,2.39,z),.07,'#ffe4a1')
    elif trade in ('press','tailor','nets'):
        # Stock is hung out at the door: posters, swatches or repair nets.
        for a in (-span,span):f.post(a,.08,z,.12,2.58,'#938774')
        f.beam((-span,2.65,z),(span,2.65,z),.10,'#d8cfa9')
        actor(-span*.66,z+.55,'#88a5a8')
        motion('stock in the lake breeze',0,2.48,z,(f.u,0,f.v),lambda t:((0,0,0),.16*math.sin(t*math.tau/6+phase)))
        for j,c in enumerate(('#efbd83','#7cbfb2','#d88086')):
            a=(j-1)*span*.60
            if trade=='nets':
                for k in (-.36,0,.36):
                    f.beam((a+k,1.24,z),(a+k+.25,2.47,z),.05,'#bba881')
                    f.beam((a-.32,1.85+k,z),(a+.44,1.85+k,z),.05,'#bba881')
            else:
                f.box(a,1.26,z,.64,1.17,.08,c)
                if trade=='press':f.box(a,1.72,z+.05,.47,.28,.05,'#4b6571')
    elif trade=='flowers':
        actor(span,z,'#dba882');f.box(-.6,.08,z,1.85,.68,.73,'#79675b')
        motion('flower barrow',-.6,.8,z,(0,1,0),lambda t:((0,0,0),.11*math.sin(t*math.tau/6+phase)))
        for j in range(5):
            a=-1.18+j*.30;f.post(a,.78,z,.17,.36,'#61877e',n=6)
            f.post(a,1.08,z,.24,.31,('#f4b066','#c371a5','#f0c8ad')[j%3],n=6,tip=.11)
    elif trade in ('tea','noodles') or (trade=='bakery' and style=='stoop'):
        f.box(-.23*w,.16,z,1.9,.82,.65,'#7f554a');f.box(-.23*w,1,z,1.85,.12,.72,'#b69b79')
        for j in (-.45,.45):f.post(-.23*w+j,1.14,z,.32,.17,'#ededbd',n=9)
        actor(-.23*w+.2,z+.64,'#d6bda6')
        motion('grill steam',-.23*w,1.4,z,(0,1,0),lambda t:((0,.38*(1+math.sin(t*math.tau/3+phase)),0),.18*math.sin(t*math.tau/6)))
        for j in (-.40,.38):f.beam((-.23*w+j,1.4,z),(-.23*w+j+.14,1.99,z),.085,'#b8ddd5','Hologram')
    elif style in ('malt','quay'):
        f.box(-span,.06,z,1.25,.13,.78,'#a08a6c');actor(span,z,'#688c91' if style=='quay' else '#b18160')
        motion('delivery trolley',0,.3,z,(0,1,0),lambda t:((f.u*span*math.sin(t*math.tau/12+phase),0,f.v*span*math.sin(t*math.tau/12+phase)),0))
        f.box(0,.23,z,1.28,.16,.67,'#5d656e')
        for a in (-.48,.48):f.post(a,.09,z,.17,.17,'#343941',n=6)
        if trade=='bakery':
            for a in (-.31,.31):
                f.box(a,.42,z,.58,.16,.61,'#b18059');f.post(a,.59,z,.24,.19,'#f0bc7a',n=9,tip=.14)
        elif style=='malt':
            for a in (-.32,.32):f.post(a,.4,z,.28,.63,'#c09a68');f.post(a,.72,z,.29,.06,'#596775')
        else:
            for a in (-.28,.28):
                f.box(a,.4,z,.49,.34,.62,'#9eb9bc');f.box(a,.75,z,.4,.07,.49,'#d2e5da')
    elif style=='iron':
        f.post(-span,.1,z,.13,3.1,'#6d737b')
        f.beam((-span,3,z),(.25,3,z),.16,'#b49b68')
        motion('chain hoist',0,1.25,z,(0,1,0),lambda t:((0,.5+.49*math.sin(t*math.tau/12+phase),0),0))
        f.box(0,.55,z,1,.72,.65,'#9e8064');f.beam((0,1.2,z),(0,2.15,z),.07,'#abb7ac')
    else:
        # A porter on the Loop; a bicycle courier on the terrace sidewalk.
        motion('sidewalk delivery',0,.2,z,(0,1,0),lambda t:((f.u*span*math.sin(t*math.tau/12+phase),0,f.v*span*math.sin(t*math.tau/12+phase)),0))
        actor(0,z,q)
        if style=='stoop':
            for a in (-.57,.54):
                for j in range(8):
                    A=j*math.tau/8;B=(j+1)*math.tau/8
                    f.beam((a+.29*math.cos(A),.35+.29*math.sin(A),z),(a+.29*math.cos(B),.35+.29*math.sin(B),z),.055,'#3b454a')
            f.beam((-.55,.37,z),(.34,.89,z),.095,q);f.box(-.56,.75,z,.47,.42,.45,'#aa6756')
        else:f.box(.41,.26,z,.5,.67,.36,'#ba9169')
    s.layer='Street furniture'

def build_shopping_streets(s,data,net):
    roads=public_lines(net)
    rail=data['rail'][0][0]
    water=[g for g,_,k in data['water_landscape'] if k in ('sand','water')]
    frame=box(*data['bounds'])
    parks=[g for g,use,n in data['land_use'] if use=='green' and n]
    keep=unary_union([*data['reservations'],*water,rail.buffer(4.2),*parks])
    data['passages']=passage_plan(data,roads,keep)
    roadspace=unary_union([g.buffer(WIDTH[kind]+.18) for g,_,kind in roads]+
                          [LineString(e['p']).buffer(2.1) for e in net['edges'] if e['driveway']])
    # Service alleys are open at the ground floor; the original public route
    # graph and the addresses of both seeded and fixed venues stay intact.
    road_index=STRtree([road for road,_,_ in roads])
    lanes=[]
    for line,width,_ in data['passages']:
        mouths=[Point(line.coords[i]) for i in (0,-1)]
        curbs=[nearest_points(p,roads[int(road_index.nearest(p))][0])[1].coords[0] for p in mouths]
        passage=LineString([curbs[0],*line.coords,curbs[1]])
        lanes.append(passage.buffer(width+.21))
    back=[g.buffer(1.18,cap_style='flat') for g,*_ in data['rear_lanes']]
    legal=frame.difference(unary_union([keep.buffer(.55),roadspace,*lanes,*back]))
    hardscape=frame.difference(unary_union([roadspace,*water,rail.buffer(3.2)]))
    plots=Plots();data['sidewalks']=[];data['shopWalks']=[]
    tower_land=frame.difference(unary_union([keep.buffer(.55),roadspace]))
    towers=build_skyline(s,net,data,roads,tower_land,unary_union(lanes+back))
    for site in towers:plots.add(site)
    net['streetLife']=[];rows=len(towers);programs=defaultdict(int)
    largest_clear=unary_union([g for g,*_ in data['landmarks']])
    public=[(ln,name,kind,False) for ln,name,kind in roads]
    private=[(ln,estate['name'],'passage',True) for ln,_,estate in data['passages']]
    # Give reachable rear lanes their own small workshops and dwellings. Keep
    # the few isolated survey traces free of storefronts with no public way in.
    entry=unary_union([road.buffer(WIDTH[kind]+.25) for road,_,kind in roads]+lanes)
    rear=[g for g,*_ in data['rear_lanes'] if g.intersects(entry)]
    private.extend((g,'Rear access','court',True) for g in rear)
    alley_widths={id(ln):width for ln,width,_ in data['passages']}
    alley_widths.update((id(g),1.18) for g in rear)
    for road_no,(ln,name,kind,alley) in enumerate(public+private):
        rng=random.Random(9331+road_no*107);step=alley_widths[id(ln)] if alley else WIDTH[kind]
        for side in (1,-1):
            t=1.;i=0
            while t<ln.length-3:
                mid=along(ln,min(ln.length,t+5),side*(step+5));center=Point(mid)
                estate=data['districts'][int(data['district_tree'].nearest(center))]
                local_street=roads[int(road_index.nearest(center))][1] if alley else name
                style=theme(local_street,*mid,estate)
                sizes={'lantern':(5.3,10.6),'loop':(11.8,21.0),'stoop':(6.5,11.3),
                       'malt':(11.2,21.6),'quay':(9.5,16.4),'iron':(11.5,21.0)}
                w=rng.uniform(5.4,10.3) if kind=='court' else rng.uniform(*sizes[style]);end=min(ln.length-.6,t+w)
                if end-t<3:break
                near=step+(1.6 if alley else 2.95 if style in ('loop','lantern','quay') else 2.45)
                far=near+rng.uniform(11.8,18.1) if style in ('stoop','lantern') else near+rng.uniform(16.0,25.5)
                if alley:far=min(far,near+8.7)
                if not alley:
                    strip=ribbon(ln,t,end+.35,side*(step-.2),side*(near+.3)).intersection(hardscape)
                    if strip.area>1:
                        data['sidewalks'].append((strip,ln,t,end,side,step-.2,near+.3,style))
                cell=ribbon(ln,t,end,side*near,side*far)
                lot=cell.intersection(legal)
                overlaps=plots.neighbors(cell.buffer(.56))
                if overlaps:lot=lot.difference(unary_union([g.buffer(.48,join_style='mitre') for g in overlaps]))
                # Select only buildings that retain a substantial front door on
                # this street; rear scraps belong to the interior infill pass.
                lip=LineString([along(ln,t,near*side),along(ln,end,near*side)])
                options=[]
                for piece in parts(lot):
                    if piece.area<23 or piece.area<cell.area*.34 or piece.distance(lip)>.55:continue
                    cs=list(piece.exterior.coords)
                    sides=[(a,b) for a,b in zip(cs,cs[1:]) if math.dist(a,b)>3.5 and
                           lip.distance(Point((a[0]+b[0])/2,(a[1]+b[1])/2))<.6]
                    if not sides:continue
                    pieces=unary_union([LineString(ab) for ab in sides])
                    joined=pieces if pieces.geom_type=='LineString' else linemerge(pieces)
                    run=max(lines_of(joined),key=lambda line:line.length)
                    front=(run.coords[0],run.coords[-1])
                    if math.dist(*front)<min(5,w*.45):continue
                    options.append((piece.area,piece,front))
                if options:
                    _,shape,front=max(options,key=lambda o:o[0]);shape=shape.simplify(.06,preserve_topology=True)
                    f,trade=storefront(s,shape,front,style,estate,i,rng,shape.distance(largest_clear),alley)
                    plots.add(shape);rows+=1;programs[style]+=1
                    # At least one working scene per built block; larger blocks
                    # have a second shift on a frontage of a different trade.
                    same=[e for e in net['streetLife'] if e['block']==estate['name']]
                    if not alley and f.w>=6 and (not same or len(same)==1 and same[0]['style']!=style and i%3==0):
                        street_event(f,style,estate,trade,rows)
                        net['streetLife'].append(dict(block=estate['name'],street=name,style=style,trade=trade,at=[f.x,f.z],facing=[f.nx,f.nz]))
                    if not alley and f.w>5 and i%2==0:
                        sidewalk=[f.at(-f.w*.35,0,1.95)[::2],f.at(f.w*.35,0,1.95)[::2]]
                        data['shopWalks'].append((sidewalk,style))
                i+=1;t=end+(rng.uniform(1.65,2.65) if i%5==0 else rng.uniform(.48,.85))
    furnish_passages(s,data,roads)
    data['reservations'].extend(lanes)
    data['street_rows']=plots.geometry
    net['shopfronts']=dict(programs)
    net['alleys']=[dict(block=b['name'],path=list(ln.coords),width=2*r) for ln,r,b in data['passages']]
    net['shopWalks']=[dict(path=p,style=style) for p,style in data['shopWalks']]
    return rows
