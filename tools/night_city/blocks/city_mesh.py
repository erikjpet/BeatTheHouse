"""Batched city meshes and a glTF 2.0 writer. The survey grid is X/east, Z/south."""
from collections import defaultdict
from math import sin, cos, pi
import io, json, struct, math
import numpy as np
from ground_materials import KINDS as GROUND_MATERIALS, REPEAT
from shapely import constrained_delaunay_triangles
from shapely.geometry import Polygon
from shapely.geometry.polygon import orient

def rgb(value):
    if not isinstance(value,str):return tuple(value)
    h=value.lstrip('#')
    return tuple(int(h[i:i+2],16) for i in (0,2,4))

class Batch:
    def __init__(self):
        self.vertices=[];self.index=[];self.lookup={}
    def face(self,pts,n,color,uv=None):
        uv=uv or [(0,0)]*len(pts)
        inds=[]
        for p,t in zip(pts,uv):
            key=(*p,*n,*t,*color)
            i=self.lookup.get(key)
            if i is None:
                i=len(self.vertices);self.lookup[key]=i;self.vertices.append(key)
            inds.append(i)
        for j in range(1,len(inds)-1):self.index.extend((inds[0],inds[j],inds[j+1]))

class Scene:
    def __init__(self):
        self.instances=defaultdict(list)
        self.layer='City';self.batches=defaultdict(Batch);self.textures={};self.tracks={};self.footprints=[]
    def face(self,p,col,mat='Paint',uv=None,n=None):
        if n is None:
            a,b,c=np.asarray(p[:3]);n=np.cross(b-a,c-a);n=n/(np.linalg.norm(n) or 1)
        if mat in GROUND_MATERIALS and abs(n[1]) > .7:
            uv = [(x/REPEAT,z/REPEAT) for x,y,z in p]
        if mat=='Outer estuary':
            uv=[(x/64,z/64) for x,y,z in p]
        if mat=='Paint':
            # Tile at a fixed physical pitch on roofs and along each wall tangent.
            from night_plan import PLAY_SCALE
            scale=PLAY_SCALE*1.32
            if abs(n[1])>.7: uv=[(x*scale/5,z*scale/5) for x,y,z in p]
            else:
                tangent=np.array([n[2],-n[0]]) / max(.001,math.hypot(n[2],n[0]))
                uv=[((x*tangent[0]+z*tangent[1])*scale/5,-y*1.6/5) for x,y,z in p]
        self.batches[self.layer,mat].face(p,tuple(n),rgb(col),uv)
    def slab(self,poly,y,col,mat='Paint'):
        if poly.is_empty:return
        for shape in parts(poly):
            cs=list(shape.exterior.coords)[:-1]
            if not shape.interiors and len(cs)<=4 and abs(shape.convex_hull.area-shape.area)<.001:
                cs=list(orient(shape,sign=-1).exterior.coords)[:-1]
                self.face([(x,y,z) for x,z in cs],col,mat,n=(0,1,0))
            else:
                for tri in constrained_delaunay_triangles(shape).geoms:
                    ring=list(orient(tri,sign=-1).exterior.coords)[:3]
                    self.face([(x,y,z) for x,z in ring],col,mat,n=(0,1,0))
    def extrude(self,shape,base,top,wall,roof,mat='Paint',floor=2.5,phase=0,bays_per_tile=4,floors_per_tile=4):
        for p in parts(shape):
            p=orient(p);self.slab(p,top,roof,mat if mat in GROUND_MATERIALS else 'Paint')
            for ring in [p.exterior,*p.interiors]:
                pts=list(ring.coords)
                for (x,z),(u,v) in zip(pts,pts[1:]):
                    length=((u-x)**2+(v-z)**2)**.5
                    if length<.05:continue
                    repeats=max(1,round(length/2.8))/bays_per_tile
                    self.face([(x,base,z),(x,top,z),(u,top,v),(u,base,v)],wall,mat,
                        [(phase,0),(phase,-(top-base)/(floors_per_tile*floor)),(phase+repeats,-(top-base)/(floors_per_tile*floor)),(phase+repeats,0)],((v-z)/length,0,(x-u)/length))
    def box(self,x,y,z,w,h,d,col,roof=None,angle=0,mat='Paint'):
        self.extrude(rect(x,z,w,d,angle),y,y+h,col,roof or col,mat)
    def beam(self,a,b,r,col,mat='Paint',sides=4,tip=None):
        start=np.array(a,float);end=np.array(b,float);axis=end-start;length=np.linalg.norm(axis)
        if length<.001:return
        axis/=length;ref=np.array([0.,1.,0.]) if abs(axis[1])<.9 else np.array([1.,0.,0.])
        u=np.cross(axis,ref);u/=np.linalg.norm(u);v=np.cross(axis,u)
        offsets=[u*cos(i*2*pi/sides)+v*sin(i*2*pi/sides) for i in range(sides)]
        r2=r if tip is None else tip
        for i in range(sides):
            j=(i+1)%sides;normal=offsets[i]+offsets[j];normal/=np.linalg.norm(normal)
            self.face([start+r*offsets[i],start+r*offsets[j],end+r2*offsets[j],end+r2*offsets[i]],col,mat,n=normal)
        if r2:self.face([end+r2*o for o in offsets],col,mat,n=axis)
    def pole(self,x,z,base,h,r,col,mat='Paint',sides=8,tip=None):
        self.beam((x,base,z),(x,base+h,z),r,col,mat,sides,tip)
    def image(self,name,im):
        buf=io.BytesIO();im.save(buf,format='PNG',optimize=True);self.textures[name]=buf.getvalue()
    def moving(self,name,pivot,axis,pose):
        """pose(t) returns translation from pivot and rotation in radians, on a 24 s loop."""
        self.layer=name
        self.tracks[name]=(tuple(pivot),axis,pose)

    def share_model(self, name, model):
        """Collect a locally authored building group into one reusable glTF mesh."""
        self.instances[name] = []
        for (_, material), source in model.batches.items():
            target = self.batches[name, material]
            offset = len(target.vertices)
            target.vertices.extend(source.vertices)
            target.index.extend(i + offset for i in source.index)

    def glb(self,meters_per_unit=1.6,plan_scale=1.0,origin=(0,0,0)):
        binary=bytearray();doc={'asset':{'version':'2.0','generator':'Beat the House city survey'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'name':'City survey · metric','scale':[meters_per_unit,1.6/plan_scale,meters_per_unit],'children':[]}],'meshes':[],'materials':[],'textures':[],'images':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}],'bufferViews':[],'accessors':[],'extensionsUsed':['KHR_materials_unlit']}
        doc['samplers'].append({'magFilter':9728,'minFilter':9986,'wrapS':10497,'wrapT':10497})
        def view(data,target=None):
            while len(binary)%4:binary.append(0)
            out={'buffer':0,'byteOffset':len(binary),'byteLength':len(data)}
            if target:out['target']=target
            binary.extend(data);doc['bufferViews'].append(out);return len(doc['bufferViews'])-1
        def attr(data,t,ct,target=34962,**kw):
            out=dict(bufferView=view(data.tobytes(),target),componentType=ct,count=len(data),type=t,**kw)
            doc['accessors'].append(out);return len(doc['accessors'])-1
        materials={};layers=defaultdict(list)
        for (layer,mat),b in self.batches.items():
            if not b.index:continue
            if mat not in materials:
                pbr={'metallicFactor':0,'roughnessFactor':.92}
                m={'name':mat,'pbrMetallicRoughness':pbr,'doubleSided':True}
                if mat in self.textures:
                    doc['images'].append({'bufferView':view(self.textures[mat]),'mimeType':'image/png','name':mat})
                    doc['textures'].append({'source':len(doc['images'])-1,'sampler':1 if mat in ('Paint','Sky media','Shop enamel') else 0});pbr['baseColorTexture']={'index':len(doc['textures'])-1}
                if mat in ('Neon','Lettering','Shop enamel','Sky media','Hologram'):m['extensions']={'KHR_materials_unlit':{}}
                materials[mat]=len(doc['materials']);doc['materials'].append(m)
            arr=np.array(b.vertices)
            pivot=self.tracks[layer][0] if layer in self.tracks else (0,0,0)
            coords=(arr[:,:3]-pivot)*plan_scale
            if layer not in self.tracks and layer not in self.instances:coords+=origin
            pos=np.ascontiguousarray(coords,dtype='<f4')
            normals=np.ascontiguousarray(arr[:,3:6],dtype='<f4')
            colors=np.ascontiguousarray(arr[:,8:11],dtype='u1')
            at={'POSITION':attr(pos,'VEC3',5126,min=pos.min(axis=0).tolist(),max=pos.max(axis=0).tolist()),'NORMAL':attr(normals,'VEC3',5126)}
            # A fourth byte keeps each normalized glTF vertex color four-byte aligned.
            rgba=np.column_stack([colors,np.full(len(colors),255,np.uint8)])
            at['COLOR_0']=attr(rgba,'VEC4',5121,normalized=True)
            if mat in self.textures:at['TEXCOORD_0']=attr(np.ascontiguousarray(arr[:,6:8],dtype='<f4'),'VEC2',5126)
            ind=np.asarray(b.index,dtype='<u4' if len(pos)>65535 else '<u2')
            layers[layer].append({'attributes':at,'indices':attr(ind,'SCALAR',5125 if ind.itemsize==4 else 5123,34963),'material':materials[mat]})
        animation={'name':'Night shift','channels':[],'samplers':[]}
        times=np.linspace(0,24,193,dtype='<f4')
        clock=attr(times,'SCALAR',5126,None,min=[0],max=[24])
        for name,prim in layers.items():
            doc['meshes'].append({'name':name,'primitives':prim})
            if name in self.instances:
                for i, (x, z, angle, sx, sz, batchable) in enumerate(self.instances[name]):
                    node = {'name':f'{name} {i}', 'mesh':len(doc['meshes'])-1,
                            'translation':[x*plan_scale+origin[0], origin[1], z*plan_scale+origin[2]],
                            'rotation':[0,-sin(angle/2),0,cos(angle/2)], 'scale':[sx,1,sz]}
                    if batchable:
                        node['extras'] = {'ward_chunk':f'{int(x//150)}_{int(z//150)}'}
                    doc['nodes'][0]['children'].append(len(doc['nodes']))
                    doc['nodes'].append(node)
                continue
            doc['nodes'][0]['children'].append(len(doc['nodes']));doc['nodes'].append({'name':name,'mesh':len(doc['meshes'])-1})
            if name in self.tracks:
                pivot,axis,pose=self.tracks[name];poses=[pose(float(t)) for t in times]
                positions=[np.add(pivot,delta)*plan_scale+origin for delta,_ in poses]
                rotations=[[*[u*sin(angle/2) for u in axis],cos(angle/2)] for _,angle in poses]
                node=doc['nodes'][-1];node.update(translation=[float(v) for v in positions[0]],rotation=[float(v) for v in rotations[0]])
                for path,rows,dim in [('translation',positions,'VEC3'),('rotation',rotations,'VEC4')]:
                    if np.allclose(rows,rows[0]):continue
                    output=attr(np.asarray(rows,dtype='<f4'),dim,5126,None)
                    animation['channels'].append({'sampler':len(animation['samplers']),'target':{'node':len(doc['nodes'])-1,'path':path}})
                    animation['samplers'].append({'input':clock,'output':output,'interpolation':'LINEAR'})
        if animation['channels']:doc['animations']=[animation]
        while len(binary)%4:binary.append(0)
        doc['buffers']=[{'byteLength':len(binary)}]
        js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
        return struct.pack('<4sII',b'glTF',2,28+len(js)+len(binary))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(binary),b'BIN\x00')+binary

def rect(x,z,w,d,angle=0):
    c,s=cos(angle),sin(angle)
    return Polygon([(x+a*c-b*s,z+a*s+b*c) for a,b in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]])
def parts(g):
    if g.is_empty:return []
    if g.geom_type=='Polygon':return [g]
    if hasattr(g,'geoms'):return [p for geom in g.geoms for p in parts(geom)]
    return []
