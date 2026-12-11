"""Authored skyline and waterfront features, in the survey's local coordinates."""
import math

def night_landmarks(s,net):
    marks={m['id']:m for m in net['landmarks']}
    def ring(x,y,z,r,col,mat='Neon',steps=32,weight=.2):
        for i in range(steps):
            a=i*math.tau/steps;b=(i+1)*math.tau/steps
            s.beam((x+r*math.cos(a),y,z+r*math.sin(a)),(x+r*math.cos(b),y,z+r*math.sin(b)),weight,col,mat)
    x,z=marks['clock']['at'];s.layer='Shift Clock plaza'
    ring(x,.19,z,8.3,'#bf9462','Paint',40,.36)
    for i in range(12):
        a=i*math.pi/6
        s.beam((x+7*math.cos(a),.29,z+7*math.sin(a)),(x+8.2*math.cos(a),.29,z+8.2*math.sin(a)),.14,'#f9ce73','Neon')
    # The Exchange projects a wireframe die from above the clock cupola.
    s.layer='Exchange die';h=39;r=5.9
    s.moving(s.layer,(x,h,z),(0,1,0),lambda t:((0,.46*math.sin(t*math.tau/6),0),t*math.tau/12))
    for i in [-r,r]:
        for j in [-r,r]:
            for a,b in [((i,j,-r),(i,j,r)),((i,-r,j),(i,r,j)),((-r,i,j),(r,i,j))]:
                s.beam((x+a[0],h+a[1],z+a[2]),(x+b[0],h+b[1],z+b[2]),.22,'#56f5eb','Hologram')
    for u,v in [(-2,-2),(0,0),(2,2)]:
        s.pole(x+u,z+v,h+r,.25,.57,'#ffd27e','Hologram')
        s.beam((x+u,h+v,z+r),(x+u,h+v,z+r+.25),.52,'#ffd27e','Hologram',8)
    s.layer='Shift Clock plaza'
    ring(x,29,z,2.1,'#72f2eb',steps=20)
    marks['clock']['note']='Twelve brass shift marks surround the four-faced clock. A rotating wireframe die hangs over the cupola at the Exchange.'
    x,z=marks['stacks']['at'];s.layer='Three Sisters boiler gallery'
    for j,c in enumerate(['#ff7556','#f9ae58','#e693d2']):
        u=x-13+j*13;h=[25,36,29][j]
        ring(u,h+3.8,z,1.98,c,steps=16,weight=.29)
        last=(u,h+7,z)
        for i in range(1,17):
            a=i*.48+j*.8;r=i*.155
            nxt=(u+math.cos(a)*r,h+7+i*.71,z+math.sin(a)*r)
            s.beam(last,nxt,.19+i*.012,c,'Hologram');last=nxt
        s.beam((u,9,z+2.1),(u,9,z+6.2),.55,'#bb776a')
        s.beam((u,9,z+6.2),(u,3,z+6.2),.54,'#d79b71')
    for y in [7.2,8.8]:s.beam((x-18,y,z+5.8),(x+18,y,z+5.8),.18,'#ffc479','Neon')
    for k in range(-18,19,4):s.box(x+k,5.5,z+5.8,.22,3.45,.22,'#b7927a')
    marks['stacks']['note']='Copper steam mains join three boilers. Coral, amber and orchid bands identify the stacks through the rising steam.'
    x,z=marks['diamond']['at'];s.layer='Last Inning ballpark'
    for side in [-1,1]:
        s.pole(x+side*23,z-9,0,10.5,.22,'#ffb65e','Neon')
        s.box(x+side*14,0,z+4,6.8,1.1,2,'#537b78',angle=side*.41)
        s.box(x+side*14,2.6,z+4,7.8,.38,3.1,'#ac6073',angle=side*.41)
        for offset in [-2.8,2.8]:s.pole(x+side*14+offset,z+4,0,2.65,.13,'#8a8c95')
    for u,v in [(0,8),(-6.3,1.7),(0,-4.6),(6.3,1.7)]:s.box(x+u,.15,z+v,.85,.12,.85,'#fff2d1',angle=.785)
    for i in range(17):
        t=i/16;s.pole(x+14*t,z+5-19*t,.85+9*4*t*(1-t),.32,.24,'#ffdd87','Hologram',8)
    marks['diamond']['note']='Twin dugouts face the sand diamond. Foul poles light the corners and the scoreboard projects a replay of the last home run.'
    s.layer='Delta Queen landing'
    boat=next(v for v in net['venues'] if v['id']=='queen');x,z=boat['ref']
    for k in range(15):
        t=k/14;s.pole(x-8+16*t,z-1.6,10.7+2.1*(2*t-1)**2,.48,.26,'#fa8fb5' if k%2 else '#ffe29a','Neon')
    for side in [-1,1]:
        xx=x+side*8;s.pole(xx,z-1.6,8,5.3,.18,'#b8a5a3')
    for px,pz in [(x-18,z+7),(x,z+7),(x+18,z+7)]:
        for j in [-.7,.7]:
            q=px+6+j*7;s.pole(q,pz-3,1,2.3,.25,'#927e79');s.pole(q,pz-3,3.3,.7,.36,'#74f3d9','Neon')
    # A crown of lights on the pilot house reads from either side of the bay.
    for i in range(8):
        a=i*math.pi/4;b=a+math.pi/8;c=a+math.pi/4
        A=(x+3.3*math.cos(a),15,z+3.3*math.sin(a));B=(x+4*math.cos(b),17.5,z+4*math.sin(b));C=(x+3.3*math.cos(c),15,z+3.3*math.sin(c))
        s.beam(A,B,.23,'#ffd271','Hologram');s.beam(B,C,.23,'#ffd271','Hologram')
    x,z=marks['lift']['at'];s.layer=marks['lift']['name']
    for i in range(7):
        t=i/6;s.pole(x-17+34*t,z+12-24*t,12,.55,.31,'#56ffdb','Neon')
    x,z=marks['turntable']['at'];s.layer='Turntable pit'
    ring(x,.65,z+1,13,'#df9867',steps=36,weight=.23)
    x,z=marks['tank']['at'];s.layer='Checker Tank';ring(x,19.1,z,8.55,'#66e9dc',steps=24)
    x,z=marks['wheel']['at'];s.layer='Pump gauge'
    for i in range(9):s.box(x-6+i*1.2,6.4,z+2.1,.52,1+.32*i,.24,'#7ee3d3' if i<6 else '#ff976e',mat='Neon')
