"""Ground cartography, night facade tiles and venue sign painting for the prototype."""
import io, math, random
from pathlib import Path
import numpy as np
from PIL import ImageChops, Image, ImageDraw, ImageFont, ImageFilter
from shapely.geometry import Point
from city_mesh import parts
from ground_materials import KINDS, texture_survey

def font(size,bold=False):
    for name in (('bahnschrift.ttf' if bold else 'segoeui.ttf'),'DejaVuSans.ttf'):
        try:return ImageFont.truetype(name,size)
        except OSError:pass
    return ImageFont.load_default(size=size)

def facade(kind):
    palettes={
      'Brick':('#674753','#322735','#bf8980','#563944'),
      'Tenement':('#687084','#313447','#9aa7b3','#465061'),
      'Glass':('#263c55','#17283a','#6298aa','#364e69'),
      'Factory':('#5c606c','#29343f','#91a0a5','#474a5a'),
      'Deco':('#917f78','#3c394c','#d6b58c','#726273'),
      'Hotel':('#694c6c','#28293e','#bd9297','#503b57')}
    wall,black,trim,mortar=palettes[kind];r=random.Random(kind)
    im=Image.new('RGB',(192,160),wall);d=ImageDraw.Draw(im)
    if kind in ('Brick','Hotel'):
        for y in range(0,160,5):
            d.line((0,y,192,y),fill=mortar)
            for x in range(-12+(y//5%2)*8,192,16):d.line((x,y,x,y+4),fill=mortar)
    for row in range(4):
        for col in range(4):
            x,y=48*col,40*row
            if kind=='Glass':
                d.rectangle((x,y,x+47,y+39),fill=r.choice(['#2c5269','#304760','#35556d','#324761','#42617a']))
                d.polygon([(x+2,y+4),(x+21,y+4),(x+9,y+34),(x+2,y+34)],fill='#46617a')
                d.rectangle((x,y+33,x+48,y+39),fill='#344255')
                if r.random()<.26:
                    d.rectangle((x+2,y+9,x+45,y+28),fill=r.choice(['#b7a99e','#88abb4','#7f99a9']))
                    for u in [8,17,37]:d.rectangle((x+u,y+23,x+u+3,y+29),fill='#536779')
                d.line((x+1,y,x+1,y+39),fill='#7592a3',width=2)
                d.line((x+1,y+34,x+47,y+34),fill='#647389',width=2)
                continue
            elif kind=='Factory':w,h,top=38,18,8
            elif kind=='Deco':w,h,top=31,26,4
            else:w,h,top=27,24,5
            a=x+(48-w)//2;b=y+top
            d.rectangle((a-2,b-2,a+w+1,b+h+2),fill=black)
            tone=r.random()
            light=(r.choice(['#edb272','#f4cf92','#cf9974','#f2cdaa','#c38869']) if tone<.32 else
                   r.choice(['#7899a7','#62919f','#87b2bc']) if tone<.45 else r.choice(['#354253','#273544','#435269']))
            d.rectangle((a,b,a+w,b+h),fill=light)
            gl=tuple(min(255,int(c*1.15)+6) for c in bytes.fromhex(light[1:]))
            d.rectangle((a+1,b+1,a+w-1,b+3),fill=gl)
            if tone<.45:
                d.rectangle((a,b,a+w,b+r.randint(3,9)),fill=tuple(int(c*.72) for c in gl))
                if r.random()<.45:d.rectangle((a+3,b+h-6,a+7,b+h),fill=mortar)
            d.line((a+w//2,b,a+w//2,b+h),fill=black,width=2)
            if kind in ('Factory','Tenement'):d.line((a,b+h//2,a+w,b+h//2),fill=black,width=2)
            if kind!='Glass':
                d.line((a-3,b+h+2,a+w+3,b+h+2),fill=trim,width=2)
            if kind in ('Deco','Hotel'):d.rectangle((x,y,x+3,y+39),fill=trim)
    noise=np.random.default_rng(sum(map(ord,kind))).integers(-3,4,(160,192,1))
    return Image.fromarray(np.uint8(np.clip(np.array(im)+noise,0,255)))

SIGNS={'GAS CASINO':('#512243','#fff088'),'THE GRAND':('#3f2c49','#ffde81'),
 'THE PUNCHLINE':('#522542','#ffceb0'),'JAZZ CLUB':('#242b62','#88dcff'),
 'KITTY CAT':('#472041','#ff8ac9'),'PAWN':('#253d4c','#ffc56f'),
 'MOTEL':('#52334f','#ff929c'),'CORNER STORE':('#253b48','#f5e2a0'),
 'BAR':('#4d2542','#ff6a8e'),'DELTA QUEEN':('#283d59','#ffda92'),
 'UNION HOTEL':('#362441','#ff95ac'),'EXCHANGE':('#213b4d','#a7f5ec'),'RADIO 77':('#2e2741','#ffde8f')}
def lettering():
    im=Image.new('RGB',(512,64*len(SIGNS)),(35,30,49));d=ImageDraw.Draw(im)
    for i,(word,(dark,lit)) in enumerate(SIGNS.items()):
        y=i*64;d.rectangle((0,y,511,y+63),fill=dark)
        d.line((6,y+4,505,y+4),fill=lit,width=2)
        d.line((6,y+59,505,y+59),fill='#93617f',width=2)
        f=font(41,True)
        if f.getlength(word)>497:f=font(int(41*495/f.getlength(word)),True)
        d.text((256,y+31),word,font=f,fill=lit,anchor='mm',stroke_width=1,stroke_fill=lit)
    return im

def ground(data,network,footprints):
    # Ground is a continuous survey. All raised structures and props are separate meshes.
    S=4;W,H=int(1200*S),int(800*S)
    im=Image.new('RGB',(W,H),'#28283b');d=ImageDraw.Draw(im)
    classes=Image.new('L',im.size,KINDS.index('Concrete'))
    masks=ImageDraw.Draw(classes)
    def scaled(points):return [(round(x*S),round(y*S)) for x,y in points]
    def poly(p,fill,material=None):
        for part in parts(p):
            ring=scaled(part.exterior.coords)
            d.polygon(ring,fill=fill)
            if material: masks.polygon(ring,fill=KINDS.index(material))
            for hole in part.interiors:
                ring=scaled(hole.coords)
                d.polygon(ring,fill='#303f4a')
                if material: masks.polygon(ring,fill=KINDS.index('Concrete'))
    def stroke(points,fill,w,material=None):
        path=scaled(points)
        width=max(1,round(w*S))
        d.line(path,fill=fill,width=width,joint='curve')
        if material: masks.line(path,fill=KINDS.index(material),width=width,joint='curve')
    finishes={'green':('Turf','#345742'),'employment':('Ballast','#536271'),
              'housing':('Turf','#475c51'),'civic':('Concrete','#687787'),
              'commercial':('Setts','#695966'),'quayside':('Deck boards','#6a6261'),
              'mixed':('Setts','#625767')}
    for geom,typ,site in data['land_use']:
        material,color=finishes[typ]
        poly(geom,color,material)
    for paving,tint in data['promenades']:
        for walk in parts(paving):
            poly(walk,'#919096','Concrete')
            stroke(walk.exterior.coords,tint,.18)
    for geom,_,access in data['rear_lanes']:
        for g in getattr(geom,'geoms',[geom]):
            if g.geom_type=='LineString':stroke(g.coords,'#5a687a',1.0,'Asphalt')
    for geom,name,typ in data['water_landscape']:
        if typ not in ('water','sand','landscape'):continue
        poly(geom,'#113750' if typ=='water' else '#ab8e7f' if typ=='sand' else '#36524b',{'water':'Bay water','sand':'Sand','landscape':'Turf'}[typ])
        if typ=='water':
            from shapely.geometry import box
            cut = box(*network['bounds']).boundary.buffer(.1)
            for part in parts(geom):
                coast = part.exterior.difference(cut)
                for bank in getattr(coast,'geoms',[coast]):
                    if not bank.is_empty:stroke(bank.coords,'#407187',1.4)
            r=random.Random(name);x0,y0,x1,y1=geom.bounds
            for _ in range(800):
                x=r.uniform(x0,x1);z=r.uniform(y0,y1)
                if geom.contains(Point(x,z)):stroke([(x,z),(x+r.uniform(1,7),z-.4)],r.choice(['#1a4459','#23516a','#1a4056']),.5)
    from street_fabric import pavement_ink
    pavement_ink(data,poly,stroke)
    widths={'arterial':10.4,'collector':7.4,'east':8.1,'west':8.1,'local':4.6,'foot':2.1}
    for e in network['edges']:
        w=widths[e['kind']];stroke(e['p'],'#9ca7ad' if e['kind']=='arterial' else '#8693a0',w+2.7,'Concrete')
    pavement={'arterial':'#626f83','east':'#546882','west':'#546882','collector':'#4b6078','local':'#43576c','foot':'#7d8a81'}
    for e in network['edges']:
        color={'Crown Turnpike':'#5c718b','Gable Terrace':'#576679','Lantern Lane':'#465a70','Palace Crescent':'#526479','Levee Drive':'#435561','Quayside Walk':'#8b8279','Market Passage':'#937576'}.get(e['name'],pavement[e['kind']])
        material = 'Asphalt'
        if e['kind']=='foot':
            material = 'Deck boards' if e['name'] in ('Queen Gangway','Quayside Walk') else 'Setts'
        stroke(e['p'],color,widths[e['kind']],material)
    for e in network['edges']:
        from shapely.geometry import LineString
        line=LineString(e['p']);k=e['kind']
        # Drain slots follow the gutter. Access covers sit inside the traffic lane,
        # away from junctions, crossings and the doorways on short driveways.
        if k!='foot' and not e.get('driveway') and line.length>24:
            for station in range(13+e['a']%8,int(line.length)-7,29):
                mid=line.interpolate(station)
                ahead=line.interpolate(station+1)
                angle=math.atan2(ahead.y-mid.y,ahead.x-mid.x)
                along,across=(math.cos(angle),math.sin(angle)),(-math.sin(angle),math.cos(angle))
                def local(u,v):
                    return (mid.x+along[0]*u+across[0]*v,mid.y+along[1]*u+across[1]*v)
                curb=widths[k]*.5-.46
                stroke([local(-.8,curb),local(.8,curb)],'#283c4c',.72)
                for slot in (-.52,0,.52):
                    stroke([local(slot,curb-.25),local(slot,curb+.25)],'#80909c',.18)
            if line.length>40 and e['a']%3==1:
                cover=line.interpolate(line.length*.54)
                poly(cover.buffer(.83,quad_segs=4),'#374958')
                poly(cover.buffer(.60,quad_segs=4),'#717e86')
        if k not in ('arterial','collector','east','west'):continue
        for i in range(4,int(line.length)-2,8):
            def pos(t):return line.interpolate(t).coords[0]
            a,b=pos(i),pos(i+2.8);stroke([a,b], '#e2ab73' if k=='arterial' else '#9593a0',.4)
        if k in ('east','west') and line.length>30:
            a,b=pos(line.length*.42),pos(line.length*.42+2);ang=math.atan2(b[1]-a[1],b[0]-a[0])
            stroke([(a[0]-2*math.cos(ang-.55),a[1]-2*math.sin(ang-.55)),a,(a[0]-2*math.cos(ang+.55),a[1]-2*math.sin(ang+.55))],'#c2b4be',.55)
    for geom,a,b in data['signals']:
        x,z=geom.coords[0]
        for e in network['edges']:
            if e['name']!=a or min(math.dist((x,z),e['p'][0]),math.dist((x,z),e['p'][-1]))>.06 or len(e['p'])<2:continue
            pp=e['p'] if math.dist((x,z),e['p'][0])<.06 else e['p'][::-1]
            ang=math.atan2(pp[1][1]-z,pp[1][0]-x);vx,vz=math.cos(ang),math.sin(ang)
            for j in range(-3,4):
                cx=x+vx*6-vz*j;cz=z+vz*6+vx*j
                stroke([(cx,cz),(cx+vx*1.4,cz+vz*1.4)],'#c8bbc4',.55)
    # A small directional contact shadow for every building grounds it in its parcel.
    from shapely.affinity import translate
    shade=Image.new('L',im.size)
    shadow_ink=ImageDraw.Draw(shade)
    for geom,name,typ in footprints:
        if name.startswith('Lease '):continue
        for part in parts(translate(geom,xoff=1.8,yoff=-1.35)):
            shadow_ink.polygon(scaled(part.exterior.coords),fill=114)
            for hole in part.interiors:shadow_ink.polygon(scaled(hole.coords),fill=0)
    im.paste('#293c58',(0,0,W,H),shade.filter(ImageFilter.GaussianBlur(S*.24)))
    # Parcel paving expresses the use of each working yard.
    for geom,typ,name in data['land_use']:
        x,z=geom.centroid.coords[0]
        if typ in ('green','civic'):
            for side in [-1,1]:
                p=geom.buffer(-3.2).boundary
                for ln in getattr(p,'geoms',[p]):
                    if ln.geom_type in ('LineString','LinearRing'):stroke(ln.coords,'#526b62' if typ=='green' else '#756371',.6)
        if name in ('Union Terminal','Freight Auction','Blue Comet Drive-In','Quay Workshops'):
            for i in range(-3,4):stroke([(x+i*5,z+9),(x+i*5+1,z+15)],'#a89875',.5)
    x,z=next(m['at'] for m in network['landmarks'] if m['id']=='diamond')
    # The two foul lines meet at home. Alternating mowing bands stop at the
    # warning track and the infield dirt follows the actual base paths.
    from shapely.geometry import Polygon, box
    origin=(x,z+8);angles=[math.radians(a) for a in range(-135,-44,3)]
    def sector(r):
        return Polygon([origin]+[(x+r*math.cos(a),z+8+r*math.sin(a)) for a in angles])
    poly(sector(30),'#ab826a','Sand');grass=sector(28.8);poly(grass,'#42775b','Turf')
    for j in range(-25,27,6):
        strip=grass.intersection(box(x+j,z-25,x+j+3,z+9))
        poly(strip,'#4d8460')
    poly(sector(13.5),'#bd916e','Sand')
    bases=[(x,z+8),(x-6.3,z+1.7),(x,z-4.6),(x+6.3,z+1.7),(x,z+8)]
    poly(Polygon(bases).buffer(-.95),'#507e56','Turf')
    for a in [angles[0],angles[-1]]:stroke([origin,(x+30*math.cos(a),z+8+30*math.sin(a))],'#e8dbbd',.35)
    for px,pz in bases[:-1]:poly(Point(px,pz).buffer(.42,quad_segs=1),'#f5e5c4')
    poly(Point(x,z+1.7).buffer(1.35),'#ba8c66','Sand')
    for e in network['edges']:
        if e['kind']=='foot':continue
        if e['m']<55:continue
        # Subtle gutters, parked loading bays and street surfaces catch borrowed neon.
        if e['kind'] in ('east','west') and int(e['a'])%3==0:
            stroke(e['p'][1:4] if len(e['p'])>3 else e['p'],'#966478',.45)
    from shapely.geometry import LineString
    # Bake reflected light into pavement around the actual lamps and businesses.
    # Only the broad spill is baked. Signs and projections keep their own light.
    pools=Image.new('RGB',(1200,800))
    glow=ImageDraw.Draw(pools)
    lights=[(b['at'],b['color'],5+(i%4)) for i,b in enumerate(network['blockFrontages'])]
    lights.extend([(m['at'],{'clock':'#1fead9','stacks':'#ff674b','diamond':'#e5ba64','lift':'#35dcd0'}.get(m['id'],'#be89cc'),13) for m in network['landmarks']])
    for (x,z),color,r in lights:
        rgb=bytes.fromhex(color[1:]);tone=tuple(round(ch*.76) for ch in rgb)
        glow.ellipse((x-r,z-r*.62,x+r,z+r*.62),fill=tone)
    soft=ImageChops.add(pools.filter(ImageFilter.GaussianBlur(6)),pools.filter(ImageFilter.GaussianBlur(13)),scale=1.65)
    result=ImageChops.screen(im,soft.resize(im.size,Image.Resampling.BILINEAR))
    return texture_survey(result,classes,tuple(round(a*S) for a in network['bounds']),S)
