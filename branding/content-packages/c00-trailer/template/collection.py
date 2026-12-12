# Collection graphic: booster box, bundle and pack with tickets around them, all rendered from the game's own art.
from PIL import Image, ImageFilter
A='/home/user/cap/art/'
def load(n,h=None,w=None):
    im=Image.open(A+n+'.png').convert('RGBA'); im=im.crop(im.getbbox())
    if h: im=im.resize((round(im.width*h/im.height),h),Image.LANCZOS)
    if w: im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
    return im
def shadow(im,blur=18,alpha=150):
    a=im.split()[-1].point(lambda v: v*alpha//255)
    s=Image.new('RGBA',im.size,(0,0,0,0)); s.putalpha(a)
    pad=blur*3; c=Image.new('RGBA',(im.width+2*pad,im.height+2*pad),(0,0,0,0)); c.alpha_composite(s,(pad,pad))
    return c.filter(ImageFilter.GaussianBlur(blur)),pad
def place(canvas,im,cx,cy,rot=0,blur=16,off=(10,18)):
    if rot: im=im.rotate(rot,resample=Image.BICUBIC,expand=True)
    sh,pad=shadow(im,blur)
    canvas.alpha_composite(sh,(int(cx-im.width/2-pad+off[0]),int(cy-im.height/2-pad+off[1])))
    canvas.alpha_composite(im,(int(cx-im.width/2),int(cy-im.height/2)))
def ticket(n,u,s=1.0):
    im=Image.open(A+n+'.png'); b=im.getbbox()
    return load(n,h=round(430*u*s)) if b[3]-b[1]>b[2]-b[0] else load(n,w=round(430*u*s))
def cluster(W=1600,H=1100):
    c=Image.new('RGBA',(W,H),(0,0,0,0)); u=W/1600
    for n,x,y,r,k in [('booster_neon_ticket0',250,470,13,1.05),('pack_roadside_ticket1',1350,470,-12,1.05),
                      ('pack_sunday_ticket1',620,250,-6,1.0),('pack_neon_ticket1',1030,215,5,1.0)]:
        place(c,ticket(n,u,k),x*u,y*u,r,14,(8,14))
    place(c,load('booster_neon_sealed',w=round(900*u)),800*u,480*u,0,24,(14,26))
    place(c,load('bundle_sunday_sealed',w=round(540*u)),460*u,800*u,-5,22,(14,24))
    place(c,load('pack_roadside_sealed',h=round(580*u)),1160*u,770*u,6,22,(14,24))
    place(c,ticket('pack_roadside_ticket0',u,0.85),800*u,955*u,2,14,(8,14))
    return c
if __name__=='__main__':
    import sys
    bg=Image.new('RGBA',(1600,1100),(18,8,44,255)); bg.alpha_composite(cluster()); bg.convert('RGB').save(sys.argv[1])
