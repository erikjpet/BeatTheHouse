# cycle 03 design: cycle 01/02 layout, with a bar collection graphic built from the bar's own art (bar_fixtures.png)
import sys, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
REPO='/home/user/barwt'
FONT=REPO+'/assets/fonts/young_serif/YoungSerif-Regular.ttf'
LOGO=Image.open(REPO+'/assets/art/ui/beat_the_house_logo.png').convert('RGBA')
ATLAS=Image.open(REPO+'/assets/art/environments/bar_fixtures.png').convert('RGBA')
OUT=sys.argv[1]; ST=sys.argv[2]; PLAN=json.load(open(sys.argv[3]))
TITLE='a first look at the new bar'
def S(n): return f'{ST}/{n}.png'
G0=(11,4,32); G1=(22,10,54); CREAM=(254,246,221); CYAN=(20,239,243); YEL=(254,229,123); MUTE=(170,160,200)
def f(s): return ImageFont.truetype(FONT,s)
def grad(w,h):
    im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
    for y in range(h):
        t=y/(h-1); d.line([(0,y),(w,y)],fill=tuple(int(G0[i]+(G1[i]-G0[i])*t) for i in range(3)))
    return im.convert('RGBA')
def logo(w): return LOGO.resize((w,round(LOGO.height*w/LOGO.width)),Image.NEAREST)
def ctext(d,y,txt,size,fill,w,x0=0):
    ft=f(size); tw=d.textlength(txt,font=ft); d.text((x0+(w-tw)/2,y),txt,font=ft,fill=fill)
def frame(im,box,still=None,crop=None):
    x,y,w,h=box; d=ImageDraw.Draw(im)
    if still is not None:
        src=Image.open(still).convert('RGBA')
        if crop: src=src.crop(crop)
        im.paste(src.resize((w,h),Image.LANCZOS),(x,y))
    d.rectangle([x-5,y-5,x+w+4,y+h+4],outline=CYAN,width=4)
def shadow(im,blur=16,alpha=150):
    a=im.split()[-1].point(lambda v: v*alpha//255); s=Image.new('RGBA',im.size,(0,0,0,0)); s.putalpha(a)
    pad=blur*3; c=Image.new('RGBA',(im.width+2*pad,im.height+2*pad),(0,0,0,0)); c.alpha_composite(s,(pad,pad))
    return c.filter(ImageFilter.GaussianBlur(blur)),pad
def place(c,im,cx,cy,rot=0,off=(10,18)):
    if rot: im=im.rotate(rot,resample=Image.NEAREST,expand=True)
    sh,pad=shadow(im); c.alpha_composite(sh,(int(cx-im.width/2-pad+off[0]),int(cy-im.height/2-pad+off[1])))
    c.alpha_composite(im,(int(cx-im.width/2),int(cy-im.height/2)))
import numpy as np
# ---- collection graphic: the bar's own pieces at whole-pixel scale
def piece(box,k): im=ATLAS.crop(box); return im.resize((im.width*k,im.height*k),Image.NEAREST)
def neon(k):
    a=np.asarray(ATLAS.crop((1130,80,1350,182))).astype(float)
    wall=np.array([21,27,48.]); d=np.sqrt(((a[...,:3]-wall)**2).sum(-1))
    al=np.clip((d-28)/90,0,1)*255; out=a.copy(); out[...,3]=al
    im=Image.fromarray(out.astype('uint8'),'RGBA'); im=im.resize((im.width*k,im.height*k),Image.NEAREST)
    glow=im.filter(ImageFilter.GaussianBlur(max(4,14*k/3))); base=Image.new('RGBA',im.size,(0,0,0,0)); base.alpha_composite(glow); base.alpha_composite(glow); base.alpha_composite(im); return base
def bottle(i,k): return piece((840+i*34,1030,840+i*34+34,1120),k)
def cluster(W=1600,H=1100):
    c=Image.new('RGBA',(W,H),(0,0,0,0)); u=W/1600
    n=neon(max(1,round(3*u))); c.alpha_composite(n,(int(W/2-n.width/2),int(20*u)))
    for i,x,r in [(3,150,-6),(7,250,4),(11,350,-3),(14,1250,5),(1,1350,-4),(9,1450,6)]:
        place(c,bottle(i,max(1,round(3*u))),x*u,560*u,r)
    place(c,piece((836,722,1200,914),max(1,round(2.6*u))),800*u,640*u,0,(14,26))
    place(c,piece((1244,728,1546,930),max(1,round(1.6*u))),1220*u,950*u,-3)
    place(c,piece((1630,760,1740,886),max(1,round(1.8*u))),400*u,960*u,3)
    return c
HW,HH=1920,1080
hb=grad(HW,HH); frame(hb,(192,184,1536,864)); hb.save(OUT+'/h_base.png')
def hcap(c,s,path):
    o=Image.new('RGBA',(HW,HH),(0,0,0,0)); d=ImageDraw.Draw(o)
    ctext(d,30,c,60,CREAM,HW); ctext(d,116,s,32,MUTE,HW); o.save(path)
for i,c in enumerate(PLAN['walk']): hcap(c['cap'],c['sub'],OUT+f'/w_cap{i:02d}.png')
for i,c in enumerate(PLAN['reel']): hcap(c['cap'],c['sub'],OUT+f'/hr_cap{i:02d}.png')
W,H=1080,1920
vb=grad(W,H); vb.alpha_composite(logo(600),((W-600)//2,190)); d=ImageDraw.Draw(vb)
vt=vb.copy(); frame(vt,(40,700,1000,1125)); vt.save(OUT+'/v_base_tall.png')
frame(vb,(40,700,1000,563)); ctext(d,1312,TITLE,36,YEL,W); vb.save(OUT+'/v_base.png')
for i,c in enumerate(PLAN['reel']):
    o=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(o)
    ctext(d,505,c['cap'],68,CREAM,W); ctext(d,605,c['sub'],36,MUTE,W); o.save(OUT+f'/v_cap{i:02d}.png')
def endcard(w,h,lw,ty):
    im=grad(w,h); d=ImageDraw.Draw(im); L=logo(lw); im.alpha_composite(L,((w-lw)//2,ty))
    y=ty+L.height+70; ctext(d,y,TITLE,64,CREAM,w)
    d.line([(w/2-90,y+110),(w/2+90,y+110)],fill=CYAN,width=4)
    ctext(d,y+140,'casino roguelike · free in browser',38,MUTE,w); ctext(d,y+200,'beatthehouse.itch.io',44,YEL,w)
    return im
endcard(1080,1920,780,600).convert('RGB').save(OUT+'/v_end.png')
def side(sub,lw,lx,ly,ts,cl,cx,cy,cw):
    im=grad(HW,HH); d=ImageDraw.Draw(im); L=logo(lw); im.alpha_composite(L,(lx,ly))
    d.text((lx+2,ly+L.height+50),'the new bar',font=f(ts),fill=CREAM)
    d.text((lx+2,ly+L.height+50+ts+14),'first look',font=f(ts),fill=CREAM)
    yl=ly+L.height+50+2*ts+60
    d.line([(lx+6,yl),(lx+186,yl)],fill=CYAN,width=5)
    d.text((lx+2,yl+25),sub,font=f(cl),fill=MUTE)
    im.alpha_composite(cluster(cw,round(cw*1100/1600)),(cx,cy)); return im.convert('RGB')
side('still a work in progress',600,110,200,84,40,880,200,1000).save(OUT+'/h_intro.png')
side('still a work in progress',600,110,200,84,40,880,200,1000).save(OUT+'/cover_1920x1080.png')
side('more on the way',580,80,210,88,46,760,150,1140).resize((1280,720),Image.LANCZOS).save(OUT+'/thumb_1280x720.png')
# ---- youtube shorts thumbnail 1080x1920: the thumbnail's look, stacked; key parts kept in the middle so a square crop still reads
def short_thumb(sub):
    w,h=1080,1920; im=grad(w,h); d=ImageDraw.Draw(im); L=logo(720); im.alpha_composite(L,((w-720)//2,250))
    y=250+L.height+70; ctext(d,y,'the new bar',104,CREAM,w); ctext(d,y+122,'first look',104,CREAM,w)
    yl=y+122+104+52; d.line([(w/2-100,yl),(w/2+100,yl)],fill=CYAN,width=5); ctext(d,yl+28,sub,46,MUTE,w)
    im.alpha_composite(cluster(1040,715),(20,yl+120)); return im.convert('RGB')
short_thumb('more on the way').save(OUT+'/short_thumb_1080x1920.png')
# ---- instagram carousel 1080x1350
IW,IH=1080,1350; N=1+len(PLAN['slides'])
def footer(im,d,n):
    d.line([(60,1250),(1020,1250)],fill=(60,45,100),width=2)
    d.text((60,1272),'beatthehouse.itch.io',font=f(30),fill=MUTE)
    t=f'{n} / {N}'; d.text((1020-d.textlength(t,font=f(30)),1272),t,font=f(30),fill=MUTE)
def head(im,h,b):
    d=ImageDraw.Draw(im); d.text((60,62),h,font=f(64),fill=CREAM); d.text((60,160),b,font=f(36),fill=MUTE); return d
s1=grad(IW,IH); d=ImageDraw.Draw(s1); s1.alpha_composite(logo(720),((IW-720)//2,110))
ctext(d,420,TITLE,74,CREAM,IW); ctext(d,525,'still a work in progress, more on the way',38,MUTE,IW)
s1.alpha_composite(cluster(1000,660),(40,595)); footer(s1,d,1); s1.convert('RGB').save(OUT+'/ig_01.png')
for n,h,b,a,c,la,lc in PLAN['slides']:
    im=grad(IW,IH); d=head(im,h,b)
    frame(im,(180,250,720,405),S(a),tuple(PLAN['slide_crops'][a])); ctext(d,672,la,32,CREAM,IW)
    frame(im,(180,740,720,405),S(c),tuple(PLAN['slide_crops'][c])); ctext(d,1162,lc,32,CREAM,IW)
    footer(im,d,n); im.convert('RGB').save(OUT+f'/ig_0{n}.png')
print('ok')
