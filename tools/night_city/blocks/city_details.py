"""Three-dimensional civic structures, street furniture and waterfront details."""
from math import atan2,cos,sin,pi,radians,hypot
from shapely.geometry import Polygon, Point, LineString
from shapely.ops import unary_union
from city_mesh import rect

STEEL='#685d83'; IRON='#3e415c'; BRASS='#d69964'; WHITE='#f3e0bc'; CYAN='#4bfff6'; PINK='#ff4c89'; GOLD='#ffd65d'

def model_landmarks(s,marks):
    for mark in marks:
        key=mark['id']; x,z=mark['at'];s.layer=mark['name']
        def beam(a,b,r,color,mat='Paint',sides=4):
            s.beam((x+a[0],a[1],z+a[2]),(x+b[0],b[1],z+b[2]),r,color,mat,sides)
        def box(a,h,b,w,ht,d,color,mat='Paint',angle=0):
            s.box(x+a,h,z+b,w,ht,d,color,angle=angle,mat=mat)
        def pole(a,b,y,h,r,color,mat='Paint',sides=12,tip=None):
            s.pole(x+a,z+b,y,h,r,color,mat,sides,tip)
        if key=='tank':
            for a in (-5,5):
                for b in (-5,5):
                    beam((a*1.45,0,b*1.45),(a,16,b),.65,STEEL)
                    beam((a*1.35,3,b*1.35),(-a,15,b),.28,'#ae92a4')
                    beam((a*1.35,3,b*1.35),(a,15,-b),.28,'#ae92a4')
            pole(0,0,14,5,3.2,'#386979',tip=8.5);pole(0,0,19,8,8.5,'#37748a',sides=20)
            for i in range(20):
                a,b=i*pi/10,(i+1)*pi/10
                for j in range(2):
                    lo=21.3+j*1.2;r=8.57
                    s.face([(x+r*cos(a),lo,z+r*sin(a)),(x+r*cos(a),lo+1.2,z+r*sin(a)),(x+r*cos(b),lo+1.2,z+r*sin(b)),(x+r*cos(b),lo,z+r*sin(b))],WHITE if (i+j)%2 else '#173547')
            pole(0,0,26.9,4,8.9,'#a9cad5',sides=20,tip=.55);pole(0,0,30.6,1.5,.3,PINK,'Neon')
        elif key=='turntable':
            pole(0,1,0,.5,13,'#4d4650',sides=32)
            for deg in range(190,341,25):
                a=radians(deg);dx,dz=cos(a),sin(a)
                for off in [-.65,.65]:beam((dx*9-dz*off,.55,dz*9+dx*off),(dx*27-dz*off,.55,dz*27+dx*off),.16,'#a3a1ac')
                box(dx*26,0,dz*26,8.5,5.7,9,'#70546a',angle=a)
                box(dx*26,5.7,dz*26,9,1,9.5,'#80909a',angle=a)
            box(0,.7,1,25,1.25,3,'#a56e49',angle=-.36)
        elif key=='comet':
            for a in [-7,7]:
                box(a,0,0,.95,12,1,STEEL)
                beam((a,2,0),(-a,10,.2),.36,STEEL)
            box(0,10,0,22,7,.9,'#312644')
            for h in [10.5,16.3]:beam((-11,h,.65),(11,h,.65),.27,PINK,'Neon')
            for k in range(3):beam((-14+k*2,16.7+k*.9,.5),(3,18.1+k*.8,.5),.34,CYAN,'Neon')
            for i in range(10):
                def tip(k):
                    a=-pi/2+k*pi/5;r=5.1 if k%2==0 else 2.25
                    return (x+7+cos(a)*r,20+sin(a)*r,z+.75)
                s.face([(x+7,20,z+.75),tip(i),tip(i+1)],GOLD,'Neon')
        elif key=='clock':
            for y,w,h,c in [(0,10,1.4,'#8f8290'),(1.4,7,1.3,BRASS),(2.7,4,13,'#665675'),(15.7,6,1.4,BRASS),(17.1,7.3,6.2,'#563e5f')]:
                box(0,y,0,w,h,w,c)
            for a in [0,pi/2,pi,3*pi/2]:
                dx,dz=cos(a),sin(a)
                beam((dx*3.7,20,dz*3.7),(dx*3.9,20,dz*3.9),2.3,WHITE,'Neon',12)
                beam((dx*4,20,dz*4),(dx*4,21.65,dz*4),.14,IRON)
                beam((dx*4,20,dz*4),(dx*4-dz*1.3,19.6,dz*4+dx*1.3),.14,IRON)
            pole(0,0,23.4,4,5.6,'#a07578',sides=4,tip=.3);pole(0,0,27.3,1.4,.25,GOLD,'Neon')
        elif key=='lift':
            a=(-20,15);b=(21,-15);angle=-.63
            def tower(q,l,h):return (q[0]+.59*l,h,q[1]+.81*l)
            for q in [a,b]:
                for l in [-4,4]:
                    u,h,v=tower(q,l,0)
                    box(u,-1,v,3,10.5,3,'#6b6571',angle=angle)
                    for o in [-.9,.9]:
                        beam((u+o,8,v-.65),(u+o,29,v-.65),.42,'#ab5868')
                        beam((u+o,8,v+.65),(u+o,29,v+.65),.42,'#ab5868')
                    for h0 in [10,15,20,25]:
                        beam((u-.9,h0,v+.7),(u+.9,h0+4,v+.7),.22,'#ef9985')
                    box(u,29,v,3,1.4,3,'#a36b74',angle=angle)
                    box(u+1.3,18,v,1.3,3.2,1.5,BRASS)
                    pole(u,v,30.3,.65,.38,PINK,'Neon')
                beam(tower(q,-4,29),tower(q,4,29),.7,'#b87679')
            for side in [-3,3]:
                for h in [8.4,11.5]:beam(tower(a,side,h),tower(b,side,h),.4,'#ad7382')
                for i in range(10):
                    q1=(a[0]+(b[0]-a[0])*i/10,a[1]+(b[1]-a[1])*i/10)
                    q2=(a[0]+(b[0]-a[0])*(i+1)/10,a[1]+(b[1]-a[1])*(i+1)/10)
                    beam(tower(q1,side,8.4 if i%2==0 else 11.5),tower(q2,side,11.5 if i%2==0 else 8.4),.25,'#c28b94')
        elif key=='stacks':
            box(0,0,0,43,5,12,'#624653');box(0,5,0,44,1,13,'#625b6d')
            for a,h in [(-13,25),(0,36),(13,29)]:
                pole(a,0,6,h,2.7,'#925565',tip=1.75)
                for y in [h+1,h-2]:pole(a,0,y,1,2.02,'#ded1ba')
                pole(a,0,h+5.7,.7,2,'#bd8c81');pole(a,0,h+6.4,.2,1.55,'#251f35')
                pole(a,0,h+6.6,.45,.35,PINK,'Neon')
        elif key=='diamond':
            for a in [-21,21]:
                pole(a,-8,0,12,.46,STEEL)
                box(a-0.1,11.7,-8,4.8,1.75,1,'#5b566d')
                for k in [-1.5,0,1.5]:box(a+k,12,-7.38,.8,.8,.12,'#e3fff2','Neon')
            for j in range(4):box(0,j*.65,10+j*1.2,17,.7,1.1,'#a5848a')
            box(-9,5,-14,12,4,.9,'#23344a');box(-13,0,-14,.65,5,.65,STEEL);box(-5,0,-14,.65,5,.65,STEEL)
            for k in range(3):box(-12+k*3.1,6,-13.45,1.2,1.4,.2,GOLD,'Neon')
        elif key=='wheel':
            box(-4,0,-1,14,6,7,'#65617a')
            points=[(5+7*cos(i*pi/12),8+7*sin(i*pi/12),2.5) for i in range(24)]
            for i,q in enumerate(points):
                beam(q,points[(i+1)%24],.55,BRASS)
                if i%3==0:beam((5,8,2.5),q,.3,'#d99466')
            beam((5,8,-3),(5,8,3),1,'#a77c60')
        elif key=='fan':
            pole(0,0,0,1.15,11,'#927680',sides=32);pole(0,0,1.15,.2,10.2,'#398492',sides=32)
            for k in range(-3,4):
                prev=(0,1.5,0)
                for j in range(1,10):
                    t=j/9;q=(k*3*t,1.6+(11-abs(k)*1.3)*4*t*(1-t),3*t)
                    beam(prev,q,.19,'#87f9f1' if k%2 else '#ffe596','Neon');prev=q

def rail_structure(s,rail,data,net):
    from night_plan import WIDTH
    ground=unary_union(data['reservations']+[g for g,_,k in data['water_landscape'] if k in ('sand','water')]+
                       [LineString(e['p']).buffer(WIDTH[e['kind']]+.35) for e in net['edges']])
    def sample(d):return rail.interpolate(d).coords[0]
    previous=None
    for i in range(0,int(rail.length)+6,6):
        s.layer=f'Elevated freight span {i//30}'
        d=min(rail.length,i);x,z=sample(d);u,v=sample(min(rail.length,d+.1)) if d<rail.length else (x+(x-previous[0]),z+(z-previous[1]))
        length=hypot(u-x,v-z) or 1;nx,nz=-(v-z)/length,(u-x)/length
        if previous:
            ax,az,onx,onz=previous
            def surf(off,h):return [(ax+onx*off,h,az+onz*off),(x+nx*off,h,z+nz*off)]
            l,r=surf(-2.75,7.55),surf(2.75,7.55)
            s.face([l[0],l[1],r[1],r[0]],'#606573',mat='Ballast',n=(0,1,0))
            for off in [-2.75,2.75]:
                upper=surf(off,7.53);lower=surf(off,5.65)
                for a,b in (upper,lower):s.beam(a,b,.22,'#678587')
                s.beam(lower[0],upper[1],.15,'#85a08e');s.beam(upper[0],lower[1],.15,'#687d80')
                s.beam(lower[0],upper[0],.22,'#657978')
                if i%18==0:
                    s.beam(lower[0],tuple(a*.74+b*.26 for a,b in zip(*lower)),.15,'#ffc476','Neon')
            for off in [-1.0,1.0]:
                a,b=surf(off,7.8);s.beam(a,b,.16,'#b6a3b9')
        if i%24==0 and ground.distance(Point(x,z))>3.45:
            for side in (-1,1):
                px,pz=x+side*nx*2.04,z+side*nz*2.04
                s.box(px,0,pz,1.18,.58,1.18,'#a09381')
                s.pole(px,pz,.55,5.63,.42,'#657b78',sides=4)
                s.beam((px,3.9,pz),(x,6.0,z),.23,'#8e9b82')
            s.beam((x-2.74*nx,6.06,z-2.74*nz),(x+2.74*nx,6.06,z+2.74*nz),.46,'#667978')
        if previous:
            angle=atan2(z-previous[1],x-previous[0])
            for f in [.2,.6]:
                cx=previous[0]+(x-previous[0])*f;cz=previous[1]+(z-previous[1])*f
                s.box(cx,7.56,cz,.42,.12,2.9,'#95838a',angle=angle)
        previous=(x,z,nx,nz)

def crane(s,x,z):
    s.layer=f'Wharf crane {x:.1f} {z:.1f}'
    for dx in [-2.4,2.4]:
        for dz in [-2.1,2.1]:s.beam((x+dx,0,z+dz),(x+dx*.55,11,z+dz*.55),.45,BRASS)
    s.box(x,10,z,5.5,3,4,'#ba885d')
    for dz in [-.8,.8]:
        s.beam((x-4,12,z+dz),(x+9,19,z-5+dz),.36,'#edaa63')
        s.beam((x-2,16,z+dz),(x+9,19,z-5+dz),.25,'#bc8c6e')
        s.beam((x-4,12,z+dz),(x-2,16,z+dz),.28,BRASS)
    s.beam((x+9,19,z-5),(x+9,5,z-5),.09,'#988eaa')
