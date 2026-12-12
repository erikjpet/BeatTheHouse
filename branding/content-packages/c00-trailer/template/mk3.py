import sys; sys.path.insert(0,'/tmp/c00/tpl')
from collection import load, place, ticket
from PIL import Image, ImageDraw, ImageFont
REPO='/home/claude/erikjpet/beatthehouse'; ITEMS=REPO+'/assets/art/items/'
FONT=REPO+'/assets/fonts/young_serif/YoungSerif-Regular.ttf'
LOGO=Image.open(REPO+'/assets/art/ui/beat_the_house_logo.png').convert('RGBA')
G0=(11,4,32); G1=(22,10,54); CREAM=(254,246,221); CYAN=(20,239,243); MUTE=(170,160,200)
f=lambda s: ImageFont.truetype(FONT,s)
W,H=1080,1920
im=Image.new('RGB',(W,H)); d=ImageDraw.Draw(im)
for y in range(H):
    t=y/(H-1); d.line([(0,y),(W,y)],fill=tuple(int(G0[i]+(G1[i]-G0[i])*t) for i in range(3)))
im=im.convert('RGBA')
def card(src,w,crop):
    s=Image.open(src).convert('RGBA').crop(crop); h=round(s.height*w/s.width); s=s.resize((w,h),Image.LANCZOS)
    b=6; c=Image.new('RGBA',(w+2*b,h+2*b),CYAN+(255,)); c.paste(s,(b,b)); return c
def item(n,px):
    i=Image.open(ITEMS+n+'.png').convert('RGBA'); i=i.crop(i.getbbox()); k=max(1,round(px/i.width)); return i.resize((i.width*k,i.height*k),Image.NEAREST)
d=ImageDraw.Draw(im)
def ct(y,t,s,fill):
    ft=f(s); d.text(((W-d.textlength(t,font=ft))/2,y),t,font=ft,fill=fill)
L=LOGO.resize((700,round(LOGO.height*700/LOGO.width)),Image.NEAREST); im.alpha_composite(L,((W-700)//2,110))
y=110+L.height
ct(y+40,'official trailer',96,CREAM); d.line([(W/2-90,y+175),(W/2+90,y+175)],fill=CYAN,width=5); ct(y+200,'casino roguelike',50,MUTE)
exec(open('/tmp/c00/tpl/vlayout.py').read())
im.convert('RGB').save('vthumb_1080x1920.png')
