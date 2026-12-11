"""Occupied venue buildings, garden edges and street-facing infill."""
import math
from shapely.geometry import Point
from night_architecture import Lot,TAU,INK,IRON,BONE,COPPER,GLASS

STORE_SIGNS={'store':'CORNER STORE','pawn':'PAWN','jazz':'JAZZ CLUB','lounge':'KITTY CAT','bar':'BAR','punch':'THE PUNCHLINE','motel':'MOTEL','grand':'THE GRAND','gas':'GAS CASINO','house':'ORCHARD HOUSE','apartment':'GABLE FLATS','shop1':'BLUEFIN','shop2':'LOT OFFICE','club1':'CLUB 77','club2':'STEAM ROOM','station1':'DYNAMO AUTO','home1':'GARDEN DUPLEX','home2':'PUMP HOUSE','alley':'MATCHBOOK'}
COLORS={'gas':'#ff348c','store':'#f3d252','pawn':'#4df3c1','jazz':'#51caff','lounge':'#ff42bc','punch':'#ff9344','bar':'#ee5659','grand':'#ffd054','motel':'#ef998d','club1':'#aa7afe','club2':'#5df0d8','shop1':'#58d6c0','shop2':'#ffa556','station1':'#45dfec','alley':'#ffbd58','house':'#ffae78','apartment':'#80cbb4','home1':'#a4df79','home2':'#aaadf1'}

def matchbook_passage(s,site):
    x,z=site['ref']
    amber=COLORS['alley']
    flats=Lot(s,x,z,amber,IRON,'Matchbook walk-up')
    flats.shell(-9,5,10.5,12,17,'Tenement','#a98b90','#394354')
    # Landings and alternating stairs face the lane, not the main street.
    for floor in range(3):
        h=3.4+4*floor
        flats.box(-3.4,h,4,1.65,.24,5.8,IRON)
        flats.tube((-2.65,h+1.1,1.1),(-2.65,h+1.1,6.9),.12,COPPER)
        for v in (1.1,4,6.9):
            flats.tube((-2.65,h,v),(-2.65,h+1.1,v),.09,IRON)
        if floor<2:
            v0,v1=(1.5,6.5) if floor%2==0 else (6.5,1.5)
            for u in (-3.7,-2.9):
                flats.tube((u,h,v0),(u,h+4,v1),.14,IRON)
            for step in range(1,9):
                flats.box(-3.3,h+step*.5,v0+(v1-v0)*step/8,1.05,.12,.45,IRON)
    flats.drum(-9,17,2,1.7,2.6,'#685254',n=10)
    flats.drum(-9,19.6,2,1.9,.65,IRON,n=10,tip=.2)

    laundry=Lot(s,x,z,'#71d8bc',BONE,'Matchbook steam laundry')
    laundry.shell(-9,-7.5,11,10.5,8,'Factory','#919ca7')
    laundry.box(-9,8.1,-7,6,.65,2.2,GLASS)
    bakery=Lot(s,x,z,'#e5aa6b',BONE,'Matchbook bakery')
    bakery.shell(9.5,7.2,10.5,9,6.8,'Brick','#bd977c')
    bakery.awning(9.5,11,8,3.1)
    loft=Lot(s,x,z,'#9bbbd0',IRON,'Matchbook bindery')
    loft.shell(10,-5.1,12,13,13,'Factory','#8b91a3')
    loft.box(10,13,-6,7,1.1,3.2,GLASS)
    for v in (-9,-7,-5):
        loft.box(15,13,v,1,2,1,IRON)

    # Only the recessed entrance belongs to the selectable stop. Its neighbors
    # remain independent buildings when the map reveals or outlines the door.
    entry=Lot(s,x,z,amber,BONE,'Lease alley')
    entry.shell(0,-8.8,6,6,4.3,'Brick','#805d69')
    entry.box(0,.15,-5.7,2.5,3.1,.25,INK)
    entry.box(0,3.25,-5,4,.35,1.9,IRON)
    entry.sign('MATCHBOOK',0,4.1,-5.15,7)
    entry.box(1.7,1.9,-5.45,.5,1,.2,amber,'Neon')
    yard=Lot(s,x,z,amber,BONE,'Matchbook paved passage')
    yard.box(0,.04,4,5,.12,19.5,'#808299','Setts')
    for v in (-1,8):
        yard.box(-1.7,.18,v,.5,.05,2.1,IRON)
    for u in (-2.4,2.4):
        yard.drum(u,.08,12,.24,1,IRON,n=6)
        yard.drum(u,.93,12,.26,.15,amber,'Neon',n=6)
    yard.s.layer='Matchbook string lights'
    yard.tube((-4,9,-2),(0,8,-1),.07,IRON)
    yard.tube((0,8,-1),(4,9,0),.07,IRON)
    for u in (-2,0,2):
        yard.drum(u,7.65+abs(u)*.25,-1+u*.25,.28,.35,amber,'Neon',n=6)
    site['height']=6.2

def venue(s,site):
    key=site['id'];x,z=site['ref'];p=COLORS[key];q='#fff0b0'
    if key=='alley':
        matchbook_passage(s,site)
        return
    L=Lot(s,x,z,p,q,'Lease '+key);word=STORE_SIGNS[key]
    if key=='gas':
        # A Streamline filling station: a long pump island, an analog gauge
        # in the skyline and a pink blade sign visible from the next corner.
        L.box(0,.015,0,40,.11,23,'#62616c','Asphalt')
        for u in (-12,-4,4,12):
            L.box(u,.14,7,.16,.04,5.5,'#c1ae88')
        for u in (-18,18):L.box(u,.16,-6,1.65,.35,8.5,'#93948a')
        L.shell(-10,-4,15,11,7,'Glass','#a5d4cb','#405865')
        for u in (-15,-12,-9,-6):L.box(u,4.4,1.6,1.9,1.35,.15,'#80b6bd','Glass')
        for v in (-6,6):
            L.box(2,7.4,v,35,.46,.65,p,'Neon')
        L.box(2,6.8,0,35,.8,12,INK)
        for u in (-6,2,10):
            L.box(u,.08,3,4,.45,7,'#a9ad9a')
            L.box(u,.55,3,1.7,2.6,1.2,'#d76572');L.box(u,2.23,3.66,1.35,.7,.18,'#a9ffdc','Neon')
            L.tube((u,2,1),(u,6.85,1),.42,BONE)
        L.box(14,.2,-5,2.4,13,2.6,'#506874')
        L.drum(14,13,-5,3,1.5,'#d47785',n=12)
        for j in range(12):
            a=math.pi*j/12;b=math.pi*(j+1)/12
            L.tube((10+7*math.cos(a),12+7*math.sin(a),-4),(10+7*math.cos(b),12+7*math.sin(b),-4),.42,p,'Neon')
            L.tube((10+5.7*math.cos(a),12+5.7*math.sin(a),-4),(10+6.45*math.cos(a),12+6.45*math.sin(a),-4),.16,BONE)
        L.tube((10,12,-4),(13.6,16.5,-4),.26,'#5ffbd8','Neon')
        L.sign(word,1,7.8,6.1,21);h=20
    elif key=='station1':
        L.shell(-7,-1,5,9,4,'Glass','#9ca8be');L.box(1,5.9,0,23,.85,11,INK);L.box(1,6.7,0,24,.55,11.5,p,'Neon')
        for u in [-5,5]:
            for d in [-3,3]:
                L.box(u,0,d,.6,5.9,.6,'#b6b4ad');L.box(u+.8,.12,d,1.5,2.2,1.2,p)
        L.sign(word,0,6.95,5.8,18);h=10
    elif key in ('motel','house','apartment','home1','home2'):
        h={'motel':5,'house':5,'apartment':10,'home1':6,'home2':5}[key]
        L.shell(0,0,18,10,h,'Hotel' if key=='motel' else 'Tenement','#d1a09e')
        if key in ('house','home1','home2'):
            L.gable(0,0,19,11,h,3.5,'#a56e69' if key=='house' else '#53857c')
            L.box(-5,h+1,0,1.3,3,1.2,COPPER)
        if key=='apartment':
            for j in [3,6,9]:L.box(0,j,5.5,14,.32,2,'#8e6578')
        if key=='motel':
            for j in range(4):L.box(-6+j*4,.35,5.04,1.7,3,.16,p)
        L.sign(word,0,h,5.3,14)
    elif key=='grand':
        # A terraced hotel with two blade towers flanking a sunburst crown.
        L.box(0,.02,1,48,.12,31,'#a29186','Concrete')
        for j in range(-5,6):
            L.tube((0,.16,15.7),(j*3.4,.16,10.1),.095,'#dcca9e')
        for u in (-20,20):
            L.drum(u,.15,12,2.1,.67,'#8a746d',n=8)
            L.tree(u,12,4.3)
        L.shell(0,-1,44,21,9,'Deco','#d6b496','#564357')
        for w,d,base,ht in [(31,16,9,15),(23,13,24,12),(16,10,36,9)]:
            L.shell(0,-3,w,d,ht,'Glass','#a6c7b9','#594f66',base)
            L.box(0,base+ht,-3,w+.5,.48,d+.5,p,'Neon')
        for side in (-1,1):
            L.shell(side*17,-2,7,13,12,'Deco','#c39477',base=9)
            for j in range(3):
                u=side*(9+j*2);height=32-j*4
                L.box(u,9,4,1.1,height,1.2,'#c6a774');L.box(u,10,4.66,.31,height-.5,.15,p,'Neon')
            for depth in (10,14):L.drum(side*11,.1,depth,.68,5.6,'#cead7f',n=8)
        L.box(0,5.6,11.8,29,1.0,7,'#b78768');L.box(0,6.61,15,28,.3,.4,q,'Neon')
        for j in range(-4,5):
            L.tube((j*.43,44,-3),(j*1.95,54-1.05*abs(j),-3),.36,q,'Neon')
        L.drum(0,44,-3,2.4,2.4,'#d9ae76',n=12)
        for j in range(3):L.box(0,.12+j*.18,15-j*1.45,25-j*1.6,.22,1.75,'#bbac9c')
        L.sign('THE GRAND',0,9.4,9.7,26);h=54
    elif key=='jazz':
        # Brass bandstand under a scalloped canopy. The three flared horns
        # form the club's rooftop sign from the locked aerial camera.
        L.box(0,.02,.7,34,.14,21,'#796674','Setts')
        for u in (-15,15):
            L.drum(u,.18,8,.42,3.3,'#b99970',n=8)
            L.drum(u,3.48,8,.76,.65,'#a6e0e4','Neon',n=10)
        for j in range(8):L.box(-8+j*2.1,.18,9.4,1.98,.12,2.35,'#d9c8a6' if j%3 else INK)
        L.shell(-1,-2,27,15,9,'Brick','#ce967d','#553f54')
        L.gable(-6,-2,13,14,9,4.2,'#744e67')
        for j in (-10,-6,-2):L.tube((j,9.1,5),(j,13.3,-2),.17,p,'Neon')
        L.box(0,4.4,7.1,29,.85,6,'#42485f')
        for u in (-12,-8,-4,0,4,8,12):
            L.box(u,5.25,9.7,3.55,.36,.5,p,'Neon')
        for j in range(3):
            u=-8+j*7;h=14+2.2*(j==1)
            L.tube((u-2,9,-2),(u-2,h,-2),.55,'#dfa95f')
            L.tube((u-2,h,-2),(u,h+1.4,-.5),.7,'#e8b873')
            a=L.p3(u,h+1.4,-.5);b=L.p3(u+1.7,h+2.4,1.5)
            s.beam(a,b,.65,'#dba151',sides=14,tip=2.25)
            s.beam(b,(b[0]+.08,b[1]+.05,b[2]+.09),1.65,INK,sides=14)
        L.sign(word,1,9.4,6.2,20);h=20
    elif key in ('lounge','punch','bar','club1','club2'):
        h={'lounge':14,'punch':12,'bar':6,'club1':15,'club2':8}[key]
        L.shell(0,-.5,23,12,h,'Deco' if key in ('punch','lounge') else 'Brick','#c39caa')
        L.box(0,3.35,4.5,22,.8,4,'#6b4156');L.box(0,3.9,6.2,22,.45,.85,p,'Neon')
        if key=='lounge':
            for u in [-4,4]:
                L.tube((u-2.5,h,0),(u,h+5,0),.48,p,'Neon');L.tube((u,h+5,0),(u+2.5,h,0),.48,p,'Neon')
        elif key=='punch':
            L.ring(0,h+2.1,0,3.2,p,'Hologram',.5,axis='z')
            for u in [-6,6]:L.box(u,h+1,0,1.4,3.3,1.4,q)
        elif key=='club1':
            L.drum(0,h,0,3.5,3,GLASS);L.ring(0,h+3,0,3.7,p,width=.45)
        elif key=='club2':L.gable(0,0,21,10,h,4,GLASS)
        else:L.awning(0,5.8,17,h-.8)
        L.sign(word,0,h+.1,5.35,19)
    else:
        h=7;L.shell(0,0,20,12,h,'Glass' if key=='pawn' else 'Brick','#c0ab9d')
        L.awning(0,6.3,20,4.2);L.sign(word,0,h,6.55,18)
        if key=='pawn':
            for j in [-1,0,1]:L.drum(5+j*1.2,h+2.5+abs(j)*.6,2,.65,.9,q,'Neon')
        if key=='store':L.box(-4,h+.2,0,4.3,.5,4.3,p,'Neon',angle=.77)
    site['height']=h+3

def waterfront(s,queen,beach,gangway):
    x,z=queen['ref'];L=Lot(s,x,z,'#ff83b1','#ffd574','Delta Queen')
    hull=Point(x,z).buffer(1,quad_segs=10)
    from shapely.affinity import scale
    hull=scale(hull,16,5.6);s.extrude(hull,-.25,1.8,'#8d3951','#be866c')
    for y,w,d in [(1.8,23,8),(5.1,18,6.4),(7.8,10,5)]:
        L.shell(0,0,w,d,2.7,'Hotel','#f8d6b4','#794f64',y)
        for side in [-1,1]:
            for j in range(7):L.box(w*(j/7-.44),y,side*d*.52,.19,2.4,.20,BONE)
            L.box(0,y+2.45,side*d*.52,w,.25,.27,L.p,'Neon')
    for u in [-4,4]:L.drum(u,9.5,0,.92,4.4,IRON);L.drum(u,13.5,0,1.1,.85,L.q,'Neon')
    L.sign('DELTA QUEEN',0,4.6,4.1,15)
    # Paddle buckets revolve around a longitudinal shaft on the river side.
    L.move('paddle',(-11,3,3.9),(0,0,1),lambda t:((0,0,0),-TAU*t/6))
    for i in range(12):
        a=TAU*i/12;u=-11+3.6*math.cos(a);h=3+3.6*math.sin(a)
        L.tube((-11,3,3.9),(u,h,3.9),.2,BONE);L.box(u,h,3.9,.95,.52,3.1,L.p)
    L.static()
    for u in [-18,18]:L.drum(u,0,8,.65,2,'#ac8368');L.drum(u,2,8,.7,.65,L.q,'Neon')
    L.box(0,.25,8,40,.65,2.5,'#9e7b65','Deck boards')
    # Board from the shore end of the timber pier. Parasols sit on the
    # surveyed beach to the west of the berth.
    s.layer='Queen boarding pier'
    shore,landing=gangway;length=math.dist(shore,landing);steps=math.ceil(length/.85)
    for i in range(steps):
        f=(i+.5)/steps
        L.box(shore[0]+f*(landing[0]-shore[0])-x,.18,shore[1]+f*(landing[1]-shore[1])-z,2.3,.48,length/steps-.035,'#ac866b','Deck boards')
    s.layer='Beach parasols'
    bx,bz=beach['ref']
    for dx,dz in [(-2,0),(2.4,1.8),(7,3.5)]:
        u,v=bx+dx-x,bz+dz-z
        L.drum(u,.11,v,.14,2.8,BONE,n=6);L.drum(u,2.8,v,1.5,.75,'#e58a98' if dx<1 else '#6bbdb0',n=8,tip=.18)
        L.box(u+1.2,.13,v,1.1,.12,2.0,'#ddbd87')
    L.move('harbor launch',(7,.5,-10),(0,1,0),lambda t:((14*math.sin(TAU*t/24),.2*math.sin(TAU*t/3),-5*(1-math.cos(TAU*t/24))),TAU*t/24))
    L.box(7,.4,-10,5.5,1.1,2.2,'#479da0');L.box(7,1.5,-10,2.3,1.0,1.65,BONE)
    L.box(9,.9,-10,.34,.36,1.6,L.q,'Neon');L.static()
