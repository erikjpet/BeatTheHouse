"""Fit neighborhood buildings behind the occupied street fronts."""
import math
import random
from collections import defaultdict

from shapely import STRtree
from shapely.affinity import scale
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

from city_mesh import parts, rect
from night_plan import WIDTH
from street_fabric import build_shopping_streets

PALETTES = {
    'houses': (['#c98e77','#deaf87','#a2b2a4','#9facbc'],['#7b515c','#566865','#72555a'],'Tenement'),
    'mixed': (['#d59b84','#b9aa88','#89ada8','#b693a0'],['#654e67','#4a5667'],'Brick'),
    'core': (['#efbb98','#9cc6b9','#c79cc2','#c5b5aa'],['#436372','#75536c'],'Deco'),
    'work': (['#b97f63','#959e96','#c49d76','#81a3ab'],['#55636d','#795a64'],'Factory'),
    'quay': (['#93bab3','#c9a185','#9a99ad'],['#465e68','#725b69'],'Factory'),
}
# Companion forms sit beside the block's characteristic building type.
COMPANIONS = {
    'villa':('gable','gallery'), 'gallery':('villa','arcade'), 'arcade':('rotunda','terrace'),
    'rotunda':('gallery','gable'), 'lantern':('gable','terrace'), 'terrace':('arcade','villa'),
    'tower':('terrace','gallery'), 'shed':('lantern','gable'), 'gable':('shed','villa'),
}

def frontage(s,shape,use,rng,street,estate,order):
    s.layer='Street walls '+use+f' {shape.centroid.x:.1f} {shape.centroid.y:.1f}'
    corners=list(shape.minimum_rotated_rectangle.exterior.coords)
    a,b=max(zip(corners,corners[1:]),key=lambda pair:math.dist(*pair))
    w=math.dist(a,b);d=shape.minimum_rotated_rectangle.area/w
    ux,uz=(b[0]-a[0])/w,(b[1]-a[1])/w;angle=math.atan2(uz,ux)
    center=shape.minimum_rotated_rectangle.centroid
    def pt(u,h,v):
        return (center.x+u*ux-v*uz,h,center.y+u*uz+v*ux)
    def box(u,h,v,ww,hh,dd,c,mat='Paint'):
        s.box(*pt(u,h,v),ww,hh,dd,c,angle=angle,mat=mat)
    def beam(a,b,r,c,mat='Paint'):
        s.beam(pt(*a),pt(*b),r,c,mat)
    rectilinear=shape.area/(w*d)>.92
    profile=estate['form'];accent=estate['color']
    form=profile if order%3==0 else COMPANIONS[profile][order%3-1]
    walls,roofs,material=PALETTES[use]
    wall=rng.choice(walls);roof=rng.choice(roofs)
    levels=rng.choice((1,1,2)) if use=='houses' else rng.randint(1,3) if use in ('work','quay') else rng.randint(2,4)
    h=2.65*levels
    if form in ('gallery','tower'):h+=1.8
    if form in ('arcade','terrace','gallery') and rectilinear and w>8:
        # The notched corner breaks up the facade and makes a real entrance court.
        corner_x,_,corner_z=pt(w*.47,0,d*.46)
        notch=rect(corner_x,corner_z,w*.36,d*.46,angle)
        shape=shape.difference(notch)
    s.extrude(shape,.1,h,wall,roof,material,2.6,rng.choice((0,.25,.50,.75)))
    s.footprints.append((shape,estate['name'],use))
    label_pos=shape.representative_point();xx,zz=label_pos.coords[0]
    radius=label_pos.distance(shape.boundary)
    if form in ('tower','rotunda','lantern') and radius>1:
        n={'tower':4,'rotunda':14,'lantern':6}[form]
        r=radius*.8;rise=min(8.5,max(2,r*1.4)) if form=='tower' else 2.6
        s.pole(xx,zz,h,rise,r,'#526876' if form=='tower' else wall,sides=n)
        s.pole(xx,zz,h+rise,.23,r*1.04,accent,'Neon',sides=n)
        s.pole(xx,zz,h+rise+.23,r*(.8 if form=='lantern' else .55),r,roof,sides=n,tip=.18*r)
        if form=='lantern':s.pole(xx,zz,h+rise+r*.8,.9,.22,accent,'Neon',sides=6)
    elif form in ('villa','gable','shed') and rectilinear:
        pitch=min(4.4,max(1.4,d*.37))
        if form=='shed':
            for j in range(3):
                left=-w*.48+j*w*.32;right=left+w*.32
                s.face([pt(left,h,-.48*d),pt(left,h,.48*d),pt(right,h+pitch*.64,.48*d),pt(right,h+pitch*.64,-.48*d)],roof)
                s.face([pt(right,h,-.48*d),pt(right,h,.48*d),pt(right,h+pitch*.64,.48*d),pt(right,h+pitch*.64,-.48*d)],'#82afae')
        else:
            ridge=w*.5-(min(d*.40,w*.23) if form=='villa' else .12)
            left,right=pt(-ridge,h+pitch,0),pt(ridge,h+pitch,0)
            for side in (-1,1):
                s.face([pt(-w/2,h,side*d/2),pt(w/2,h,side*d/2),right,left],roof)
                s.face([pt(side*w/2,h,d/2),pt(side*w/2,h,-d/2),right if side==1 else left],roof)
            if w>6:
                box(-w*.24,h+.45,d*.20,1,pitch*.78,1.2,'#a5726b')
                if form=='gable':beam((-w*.48,h+.2,d*.48),(-w*.48,h+pitch,0),.13,accent)
    else:
        inset=shape.buffer(-min(d*.18,1.35),join_style='mitre')
        if not inset.is_empty:
            rise=2.8 if form=='terrace' else 1.25
            s.extrude(inset,h,h+rise,'#9e9197',roof,'Glass')
            if form=='terrace':
                second=inset.buffer(-.95,join_style='mitre')
                if not second.is_empty:s.extrude(second,h+rise,h+rise+1.6,wall,'#5d7679')
    sides=[(a,b) for a,b in zip(shape.exterior.coords,list(shape.exterior.coords)[1:]) if math.dist(a,b)>2.2]
    if not sides:return
    a,b=min(sides,key=lambda side:street.distance(LineString(side).interpolate(.5,normalized=True)))
    length=math.dist(a,b);tx,tz=(b[0]-a[0])/length,(b[1]-a[1])/length
    x,z=(a[0]+b[0])*.5,(a[1]+b[1])*.5;nx,nz=-tz,tx
    if nx*(x-center.x)+nz*(z-center.y)<0:nx,nz=-nx,-nz
    facing=math.atan2(tz,tx)
    if length>4:
        # A front door, its path and low garden walls make a detached building
        # read as a property even at the neighborhood zoom.
        lawn=use=='houses'
        yard=rect(x+.85*nx,z+.85*nz,length*.94,1.85,facing)
        s.slab(yard,.055,rng.choice(('#526953','#4a6055','#5f684e')) if lawn else '#776f70','Turf' if lawn else 'Setts')
        s.box(x+nx,.075,z+nz,1.35,.07,2.04,'#ae9680',angle=facing)
        s.box(x+.04*nx,.12,z+.04*nz,1.3,min(h-.2,2.12),.22,'#3b4750',angle=facing)
        if lawn:
            for side in (-1,1):
                fx=x+side*length*.31*tx+1.61*nx;fz=z+side*length*.31*tz+1.61*nz
                s.box(fx,.12,fz,length*.30,.44,.31,'#829575',angle=facing)
            if length>5.8 and order%3!=1:
                u=x+.26*length*tx+.19*nx;v=z+.26*length*tz+.19*nz
                s.box(u,.66,v,1.9,1.35,.72,'#b5b9a8',angle=facing)
                s.box(u+.38*nx,.87,v+.38*nz,1.5,.93,.12,'#627e88',angle=facing)
                s.box(u,2.04,v,2.08,.24,.85,roof,angle=facing)
        elif levels>2 and length>6 and order%3!=1:
            for floor in range(1,levels):
                u=x+.20*length*tx+.35*nx;v=z+.20*length*tz+.35*nz
                s.box(u,floor*2.65,v,length*.40,.23,1.12,roof,angle=facing)
                s.box(u+.52*nx,floor*2.65+.28,v+.52*nz,length*.40,.4,.13,accent,angle=facing)
    if form in ('arcade','gallery') and length>4:
        width=length*.82;y=min(3.6,h-.34)
        s.box(x+.56*nx,y,z+.56*nz,width,.35,1.5,roof,angle=facing)
        bays=max(2,min(5,round(width/2.4)))
        for j in range(bays+1):
            offset=width*(j/bays-.5)
            s.pole(x+offset*tx+nx,z+offset*tz+nz,.12,y,.18,'#caab8a',sides=6)
        s.box(x+1.22*nx,y+.18,z+1.22*nz,width,.20,.18,accent,angle=facing,mat='Neon' if use!='houses' else 'Paint')
    elif length>4:
        s.box(x+.5*nx,.1,z+.5*nz,min(3.5,length*.48),.36,1.15,'#a89586',angle=facing)

def build_neighborhoods(s,data,net):
    row_count=build_shopping_streets(s,data,net)
    roads=[LineString(e['p']) for e in net['edges'] if not e.get('driveway')];index=STRtree(roads)
    no_build=[g.buffer(1.6) for g in data['reservations']]+[data['rail'][0][0].buffer(4.4)]
    no_build.extend(LineString(e['p']).buffer(WIDTH[e['kind']]+1.4) for e in net['edges'])
    no_build.extend(g.buffer(1.1) for g,*_ in data['rear_lanes'])
    no_build.extend(g for g,_,kind in data['water_landscape'] if kind in ('sand','water'))
    no_build.extend(g.buffer(1.15) for g in data['street_rows'])
    no_build.extend(g for g,*_ in data['sidewalks'])
    no_build.extend(g for g,use,n in data['land_use'] if use=='green' and n)
    stops=STRtree(no_build);candidates=[]
    for i,(shape,name,use) in enumerate(data['footprints']):
        if use=='civic':
            use='work' if name in ('Boiler Works','Quay Workshops','Tide Engine','Union Bus Garage') else 'core' if name in ('Lantern School','Customs House') else 'quay'
        if use not in PALETTES:continue
        center=shape.centroid;estate=data['districts'][int(data['district_tree'].nearest(center))]
        # Fill the interiors behind the street wall with the original lots.
        rng=random.Random(3071+i*183);growth=rng.uniform(1.05,1.65) if use=='houses' else rng.uniform(.91,1.27)
        lot=scale(shape,growth,growth,origin='centroid')
        hits=stops.query(lot,predicate='intersects')
        lot=lot.difference(unary_union([no_build[j] for j in hits])) if len(hits) else lot
        for g in parts(lot):
            if g.area<18 or g.area<shape.area*.55 or g.minimum_rotated_rectangle.area/g.area>1.7:continue
            candidates.append((rng.random(),g.simplify(.15),use,estate,i))
    candidates.sort(key=lambda c:c[0])
    index_pads=STRtree([c[1] for c in candidates]);taken=set();counts=defaultdict(int)
    for j,(_,shape,use,estate,i) in enumerate(candidates):
        if j in taken:continue
        # Leave a service-width gap between interior wings.
        nearby=index_pads.query(shape,predicate='dwithin',distance=1.65)
        taken.update(map(int,nearby))
        n=counts[estate['name']];counts[estate['name']]+=1
        frontage(s,shape,use,random.Random(7163+i),roads[int(index.nearest(shape.centroid))],estate,n)
    net['streetBuildings']=row_count+sum(counts.values())

    # Planted traffic refuges punctuate long stretches of the diagonal.
    s.layer='Crown Turnpike refuges'
    for e in net['edges']:
        if e['name']!='Crown Turnpike' or e['kind']!='arterial':continue
        road=LineString(e['p'])
        for d in range(15,int(road.length)-13,23):
            a=road.interpolate(d-4);b=road.interpolate(d+4);p=road.interpolate(d)
            angle=math.atan2(b.y-a.y,b.x-a.x)
            s.box(p.x,.05,p.y,8.7,.24,1.05,'#9c9291',angle=angle)
            s.box(p.x,.29,p.y,7.8,.46,.76,'#538271',angle=angle)
            for tip in (a,b):s.pole(tip.x,tip.y,.26,.64,.26,'#ffcf74','Neon',sides=6)
