"""Street-facing trades, construction materials and moving neighborhood details."""
import math
import random

from PIL import Image, ImageDraw
from shapely.affinity import scale

from city_surfaces import font

# Themes follow real streets. Neighboring blocks share a construction tradition,
# while the particular shop, sign, roof and use vary along their frontage.
STREETS = {
    'lantern': ('#a44d47','#f69c56','#6b5365','Laneway',('noodles','records','tea','repair')),
    'loop': ('#cca679','#69d9db','#53606d','Pier stone',('time','tailor','news','tickets')),
    'malt': ('#d0ad74','#ed995a','#716455','Cream brick',('malt','bakery','press','hardware')),
    'quay': ('#6baaaa','#88dfcc','#526e70','Wharf sash',('fish','nets','tea','ice')),
    'stoop': ('#b07568','#c5c889','#64515c','Ward brick',('bakery','flowers','repair','records')),
    'iron': ('#91a2b4','#95c9e9','#586274','Mill sash',('hardware','news','press','repair')),
}
WORDS = {
 'noodles':'NOODLES','records':'HI-FI','tea':'TEA ROOM','repair':'FIX IT',
 'time':'WATCHES','tailor':'TAILOR','news':'LATE EDITION','tickets':'BOX OFFICE',
 'malt':'MALT HOUSE','bakery':'BAKEHOUSE','press':'PRINT SHOP','hardware':'TOOL & DIE',
 'fish':'FISH MARKET','nets':'CHANDLERY','ice':'COLD STORE','flowers':'FLOWERS',
}
TRADES=list(WORDS)
INK='#1d2834'

def theme(street,x,z,estate):
    if street in ('Quayside Walk','Harbor Road','Customs Street','Tide Street','Levee Drive','Bathhouse Path'):return 'quay'
    if street in ('Gable Terrace','Garden Street','Reservoir Rise','Alder Street'):return 'stoop'
    if street in ('Canal Road','Ropewalk','Floodgate Road','Bell Street','Foundry Road'):return 'malt'
    if street in ('Depot Road','Dynamo Avenue'):return 'iron'
    if street in ('Arcade Street','Market Passage','Matchbook Lane','Lantern Lane','Station Street'):return 'lantern'
    if street=='Marquee Avenue':return 'quay' if x>788 else 'lantern'
    if street=='Switch Street':return 'iron' if z>380 else 'stoop'
    return 'loop'

def sign_art():
    # A physical shopfront atlas. The pictogram remains readable above its
    # lettering at map zoom, even when every floating label is switched off.
    tile=192;im=Image.new('RGB',(tile*4,tile*4),INK);title=font(19,True)
    for i,key in enumerate(TRADES):
        art=Image.new('RGB',(tile,tile),INK);d=ImageDraw.Draw(art)
        c=next(v[1] for v in STREETS.values() if key in v[-1]);q='#ffe8b9'
        d.rounded_rectangle((7,7,184,184),radius=16,outline=c,width=5)
        def line(pts,w=7,col=q):d.line(pts,fill=col,width=w,joint='curve')
        def ring(bounds,w=7,col=q):d.ellipse(bounds,outline=col,width=w)
        if key in ('noodles','tea'):
            d.chord((48,44,143,116),0,180,fill=c);line([(49,78),(141,78)])
            for x in (74,95,116):line([(x,68),(x-5,57),(x+2,44),(x,34)],4)
            line([(77,118),(117,118)],5)
        elif key in ('records','time','tickets'):
            ring((52,29,140,117),8,c);ring((62,39,130,107),3)
            if key=='time':line([(95,46),(95,74),(117,85)])
            elif key=='records':ring((81,58,111,88),8,c);line([(137,36),(146,41),(123,81)],5)
            else:line([(67,83),(108,43),(127,61),(85,103),(67,83)],6)
        elif key in ('hardware','repair','press'):
            if key=='press':
                line([(55,106),(55,65),(139,65),(139,106),(55,106)])
                for y in (39,51,85):line([(72,y),(126,y)],5,c)
            else:
                line([(63,104),(111,57)],13,c);d.arc((96,32,141,77),-42,248,fill=q,width=10);ring((54,96,72,114),4)
        elif key in ('malt','flowers'):
            line([(95,123),(95,40)],5,c)
            for j in range(3):
                for side in (-1,1):
                    x=96+side*11;y=57+j*16;d.ellipse((x-12,y-9,x+12,y+7),fill=q if j%2 else c)
        elif key in ('fish','nets','ice'):
            if key=='fish':
                d.ellipse((52,51,120,97),fill=c);d.polygon([(116,74),(143,50),(143,99)],fill=q);d.ellipse((66,62,74,70),fill=INK)
            elif key=='nets':
                for j in range(4):
                    line([(52+j*18,105),(77+j*18,43)],4,c);line([(56,56+j*14),(138,48+j*14)],4)
            else:
                for a in range(0,180,60):
                    u=36*math.cos(math.radians(a));v=36*math.sin(math.radians(a));line([(96-u,76-v),(96+u,76+v)],7,c)
        elif key=='bakery':
            d.rounded_rectangle((48,51,145,102),radius=22,fill=c)
            for x in (75,97,119):line([(x-6,76),(x+4,57)],5)
        elif key=='tailor':
            ring((55,77,82,103),6,c);ring((80,89,107,115),6,c)
            line([(76,86),(132,38)],5);line([(95,96),(102,37)],5)
        else:
            d.rectangle((53,41,139,110),outline=q,width=6);d.rectangle((64,54,91,81),fill=c)
            for y in (57,70,86,98):line([(98 if y<86 else 65,y),(129,y)],4)
        d.text((96,153),WORDS[key],font=title,fill=q,anchor='mm',stroke_width=0)
        im.paste(art,(i%4*tile,i//4*tile))
    return im

def facade_art(style):
    # Four floors and four structural bays per tile, matching Scene.extrude.
    pier,accent,roof,_,_=STREETS[style];rng=random.Random(style)
    im=Image.new('RGB',(256,224),pier);d=ImageDraw.Draw(im)
    if style in ('malt','stoop','quay'):
        for y in range(0,224,7):
            d.line((0,y,256,y),fill='#92765d')
            for x in range(-16+(y//7%2)*12,256,24):d.line((x,y,x,y+6),fill='#92765d')
    for floor in range(4):
        for bay in range(4):
            x=bay*64;y=floor*56
            glow=rng.choice(('#7fabb1','#fcd196','#e7ad83','#587782','#81929a','#343e4c'))
            if style in ('malt','quay','stoop'):
                d.pieslice((x+9,y+4,x+55,y+36),180,360,fill='#695854')
                d.pieslice((x+13,y+9,x+51,y+34),180,360,fill=glow);d.rectangle((x+13,y+21,x+51,y+44),fill=glow)
                d.line((x+32,y+10,x+32,y+44),fill=INK,width=3);d.line((x+13,y+28,x+51,y+28),fill=INK,width=3)
                d.rectangle((x+6,y+45,x+57,y+49),fill='#d7bd94');d.rectangle((x+28,y+3,x+36,y+9),fill='#e7cca1')
            elif style=='loop':
                d.rectangle((x+3,y+7,x+60,y+45),fill=glow)
                for off in (13,48):d.line((x+off,y+7,x+off,y+45),fill=INK,width=3)
                d.line((x+4,y+16,x+60,y+16),fill='#665958',width=3);d.rectangle((x+3,y+46,x+59,y+52),fill='#816f68')
                for off in (0,62):d.line((x+off,y,x+off,y+56),fill='#f4d7ad',width=3)
            elif style=='iron':
                d.rectangle((x+3,y+4,x+60,y+48),fill=glow)
                for off in (15,30,45):d.line((x+off,y+4,x+off,y+48),fill=INK,width=3)
                d.line((x+3,y+26,x+61,y+26),fill=INK,width=3);d.rectangle((x,y+50,x+63,y+55),fill='#465963')
            else:
                d.rectangle((x+5,y+8,x+57,y+40),fill=glow);d.line((x+28,y+9,x+28,y+40),fill=INK,width=3)
                d.rectangle((x,y+34,x+63,y+49),fill='#544f5d');d.line((x,y+33,x+63,y+33),fill='#c2b0a1',width=3)
                for k in range(5):d.line((x+5+k*12,y+34,x+5+k*12,y+45),fill='#a89888',width=2)
                d.rectangle((x+48,y+44,x+61,y+53),fill='#bbaea3')
    return im

class Front:
    """Local coordinates run along a fascia and outward onto its sidewalk."""
    def __init__(self,s,a,b,inside):
        self.s=s;self.x=(a[0]+b[0])/2;self.z=(a[1]+b[1])/2
        self.w=math.dist(a,b);self.u=(b[0]-a[0])/self.w;self.v=(b[1]-a[1])/self.w
        self.nx=-self.v;self.nz=self.u
        if (inside.x-self.x)*self.nx+(inside.y-self.z)*self.nz>0:self.nx=-self.nx;self.nz=-self.nz
        self.angle=math.atan2(self.v,self.u);self.reach=1.
    def at(self,x,h,z):
        if z>0:z*=self.reach
        return (self.x+x*self.u+z*self.nx,h,self.z+x*self.v+z*self.nz)
    def box(self,x,h,z,w,ht,depth,c,mat='Paint'):
        self.s.box(*self.at(x,h,z),w,ht,depth*(self.reach if z>=0 else 1.),c,angle=self.angle,mat=mat)
    def beam(self,a,b,r,c,mat='Paint'):
        self.s.beam(self.at(*a),self.at(*b),r,c,mat)
    def post(self,x,h,z,r,ht,c,n=8,tip=None,mat='Paint'):
        xx,_,zz=self.at(x,0,z);self.s.pole(xx,zz,h,ht,r,c,mat,sides=n,tip=tip)

def shop_sign(f,x,h,z,size,trade):
    i=TRADES.index(trade);u=(i%4+.014)/4;v=(i//4+.014)/4
    U=(i%4+.986)/4;V=(i//4+.986)/4
    # An inclined, two-sided blade can be read from the elevated map.
    f.s.face([f.at(x-size*.5,h+size*.62,z-size*.32),f.at(x+size*.5,h+size*.62,z-size*.32),
              f.at(x+size*.5,h,z+size*.34),f.at(x-size*.5,h,z+size*.34)],'#ffffff','Shop enamel',
             [(u,v),(U,v),(U,V),(u,V)],(f.nx*.55,.8,f.nz*.55))

def storefront(s,shape,front,style,estate,bay,rng,landmark_clearance,alley):
    wall,lit,roof,material,trades=STREETS[style]
    f=Front(s,*front,shape.centroid);w=f.w
    if alley:f.reach=.55
    trade=trades[(bay+sum(ord(c) for c in estate['name']))%len(trades)]
    ranges={'lantern':(3,7),'loop':(5,10),'malt':(3,5),'quay':(2,5),'stoop':(2,4),'iron':(3,6)}
    floors=rng.randint(*ranges[style])
    if not alley and style in ('lantern','loop','iron') and landmark_clearance>25 and w>6:
        # Stair buildings around the station have restaurants on upper floors.
        # Smaller apartments and waterside shops maintain a lower horizon.
        tiers=(4,7,2,0,5) if style!='iron' else (1,4,0,2,0)
        floors+=tiers[(bay+len(estate['name']))%len(tiers)]
    # Lower the street wall on the immediate approach to a monumental site.
    floors=min(floors,3 if landmark_clearance<11 else 5 if landmark_clearance<26 else floors)
    h=3.15+2.65*(floors-1)
    s.layer='Commercial frontage '+style+f' {shape.centroid.x:.1f} {shape.centroid.y:.1f}'
    s.extrude(shape,.1,h,rng.choice(('#fff0d6','#d6d4cc','#f6e0cb','#dbcbca')),roof,material,2.65,rng.choice((0,.25,.5,.75)))
    use={'stoop':'houses','loop':'core','malt':'work','quay':'quay','iron':'work','lantern':'mixed'}[style]
    s.footprints.append((shape,estate['name'],use))
    # Ground-floor glazing has its own lintel, jambs, display light and door.
    f.box(0,.37,.07,w*.88,2.35,.18,'#49636e','Glass')
    f.box(0,2.85,.13,w*.93,.42,.45,wall)
    for off in (-.4,-.12,.18,.4):f.box(w*off,.35,.18,.18,2.6,.26,'#c6aa85')
    f.box(-w*.22,.14,.22,1.24,2.28,.18,'#2c4247')
    if style=='lantern':
        f.box(0,3.18,.58,w*.94,.34,1.32,rng.choice(('#93574c','#507c7a','#66598d')))
        for j in range(5):
            f.box(w*(j/5-.4),2.03,1.06,w*.175,1.14,.12,lit if j==0 else rng.choice(('#375e70','#af6a56','#e4bb92')))
        f.post(w*.38,3.5,.75,.52,1.23,lit,n=9,mat='Neon')
        f.box(-w*.37,4,.45,1.35,3.8,.83,'#b64d66');shop_sign(f,-w*.30,5.0,1.0,min(3.5,w*.43),trade)
    elif style=='loop':
        for u in (-.45,.45):f.box(w*u,0,.28,.75,min(h,8),.74,'#d7c19e')
        f.box(0,3.25,.9,w*.84,.57,2.1,'#44656a');f.box(0,3.81,1.74,w*.80,.18,.22,lit,'Neon')
        if bay%3!=1:
            for level in range(1,min(4,floors)):
                f.box(.12*w,level*2.65+.8,.32,w*.38,1.85,.83,'#87a9ab','Pier stone')
        if bay%3==1:shop_sign(f,0,4.0,.85,min(3.3,w*.27),trade)
    elif style in ('malt','iron'):
        f.box(w*.17,.12,.75,w*.56,.68,1.7,'#887c6d')
        f.box(w*.17,.82,.22,w*.45,2.73,.33,'#66777b')
        for j in range(5):f.box(w*.17,1.1+j*.42,.405,w*.43,.08,.1,'#98a4a1')
        f.box(-w*.32,2.94,.9,w*.26,.36,1.8,'#9a886e' if style=='malt' else '#526778')
        if style=='malt':
            for off in (-.35,0,.35):f.box(w*off,h-.71,.05,w*.13,.38,.44,'#ecd1a1')
        else:
            for off in (-.42,.42):f.beam((off*w,.6,.3),(off*w+.85,3.2,.3),.14,'#658590')
        if bay%2==0:shop_sign(f,-w*.24,3.48,.57,min(3.3,w*.34),trade)
    elif style=='quay':
        for u in (-.4,.4):f.post(u*w,.1,.85,.25,3.4,'#a68664',n=6)
        f.box(0,3.35,.8,w*.92,.32,2.0,'#567e88')
        for j in range(4):f.box((j-1.5)*w*.21,2.48,1.55,w*.19,.82,.11,'#b5ccbe' if j%2 else '#487e86')
        if bay%2==0:shop_sign(f,0,3.75,.83,min(3.6,w*.39),trade)
    else:
        f.box(-w*.22,.1,.65,w*.34,.28,1.45,'#b7a390');f.box(-w*.22,.38,.36,w*.34,.27,.88,'#c9b49a')
        f.box(w*.19,.84,.15,w*.43,2.05,.84,'#baae9c','Ward brick')
        if bay%4==0:shop_sign(f,0,3.48,.40,min(2.95,w*.39),trade)
    # Upper silhouettes vary independently from the merchant below.
    core=shape.buffer(-max(.55,min(1.35,w*.11)),join_style='mitre')
    if not core.is_empty:
        if style=='loop' and bay%3!=1:
            top=scale(core,.83,.8,origin='centroid').intersection(core)
            s.extrude(top,h,h+2.8,'#d3cbad','#637675',material)
            if bay%4==0:
                p=top.representative_point();r=min(1.65,p.distance(top.boundary))
                if r>.45:
                    s.pole(p.x,p.y,h+3,2.3,r,'#a99070',sides=9);s.pole(p.x,p.y,h+5.3,.7,r*1.12,'#6f6a68',sides=9,tip=.13)
        elif style=='malt' and trade!='malt' and bay%3!=0:
            p=core.representative_point();r=min(2.0,p.distance(core.boundary)*.65)
            if r>.5:
                s.pole(p.x,p.y,h,2.8,r,'#b48763' if style=='malt' else '#8f9ea1',sides=10)
                s.pole(p.x,p.y,h+2.8,1.0,r*1.04,'#725c56',sides=10,tip=.24)
        elif style=='lantern' and bay%2==0:
            s.extrude(scale(core,.63,.70,origin='centroid').intersection(core),h,h+2.7,'#c9bfb8','#74808a','Laneway')
        else:s.extrude(core,h,h+.43,'#ada291',roof)
    if core.is_empty:return f,trade
    p=core.representative_point();r=min(p.distance(core.boundary),4.6)
    # Put the recognizable profile inside the lot. A jacket of signs, a copper
    # kiln or a dock boom should read even when the camera hides the lower sash.
    if style=='malt' and w>7:
        for j in range(-2,3):
            cap=2.9-.85*abs(j);a=j*w*.158
            f.box(a,h-.06,-.32,w*.164,cap,.58,'#c49d73')
            f.box(a,h+cap-.06,-.32,w*.168,.23,.74,'#efcb95')
        if trade=='malt' and r>2:
            for k in (-.43,.43):
                x=p.x+k*r*f.u;z=p.y+k*r*f.v
                s.pole(x,z,h,3.95,r*.36,'#c68759',sides=12)
                s.pole(x,z,h+3.95,.98,r*.37,'#e0a16c',sides=12,tip=.28)
                s.pole(x,z,h+4.93,.77,.24,'#927f68',sides=7)
    elif style=='lantern':
        if bay%3!=0 and w>5.4:
            top=min(h+1.8,14.6);a=w*.35
            f.box(a,4.6,.15,.37,top-4.6,.75,'#53656a')
            for j in range(max(1,int((top-4.8)/2.5))):
                level=4.85+j*2.5
                c=('#c14769','#4ca5a1','#ec9d58')[(j+bay)%3]
                f.box(a,level,.58,1.14,1.95,1.05,c)
                f.box(a,level+1.7,.61,1.19,.15,1.09,c,'Neon')
                shop_sign(f,a,level+.25,.98,1.3,trade)
        elif w>6.2:
            f.beam((-w*.40,4.2,1.02),(w*.4,4.2,1.02),.07,'#6e6664')
            for k in range(5):
                f.post((k-2)*w*.175,3.35,1.03,.33,.72,'#ffb16c' if k%2 else '#ff6b6f',n=9,mat='Neon')
    elif style=='quay' and trade in ('fish','nets') and r>1.9:
        a=p.x;b=p.y
        def hook(u,h,v):return (a+r*(u*f.u+v*f.nx),h,b+r*(u*f.v+v*f.nz))
        for u in (-.45,.45):s.beam(hook(u,h,0),hook(0,h+3.8,0),.18,'#b58f65')
        s.beam(hook(0,h+3.8,0),hook(0,h+4.7,.88),.20,'#d3ac71')
        s.beam(hook(0,h+1.9,0),hook(0,h+4.7,.88),.14,'#a6926d')
        s.beam(hook(0,h+4.6,.83),hook(0,h+2.1,.83),.06,'#abafb0')
    elif style=='iron' and r>1.8:
        # Monitor roofs with north-light glazing over the machine floor.
        for j in (-1,0,1):
            def pt(u,v,y):return (p.x+r*(u*f.u+v*f.nx),h+y,p.y+r*(u*f.v+v*f.nz))
            a=j*.44-.21;b=a+.43
            s.face([pt(a,-.57,.45),pt(a,.57,.45),pt(b,.57,2),pt(b,-.57,2)],'#687f87')
            s.face([pt(b,-.57,.44),pt(b,.57,.44),pt(b,.57,2),pt(b,-.57,2)],'#95cac3')
    elif style=='stoop' and r>1.6:
        # A row of alternating ridge roofs and Chicago back-porch landings.
        if bay%3!=1:
            def pt(u,v,y):return (p.x+r*(u*f.u+v*f.nx),h+y,p.y+r*(u*f.v+v*f.nz))
            for k in (-1,1):
                s.face([pt(k*.68,-.71,.42),pt(k*.68,.71,.42),pt(0,.71,2.8),pt(0,-.71,2.8)],'#805c66' if bay%2 else '#607676')
                s.face([pt(-.68,k*.71,.42),pt(.68,k*.71,.42),pt(0,k*.71,2.8)],'#c39a80')
        else:
            f.box(0,h-.14,-.45,w*.77,.75,.82,'#ceb59a')
            for k in (-.35,0,.35):f.box(w*k,h+.60,-.45,w*.1,.37,.80,'#d6b695')
    return f,trade
