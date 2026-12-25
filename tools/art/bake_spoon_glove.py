"""Bake the continuous Ashfall left spoon glove; Python standard library only."""
import math, json, struct
from array import array
from pathlib import Path

# Millimetres in spoon space. +X points at bowl, +Z is the near side of the palm.
FINGERS={
    "Index": [(-72,-18,11,7.5),(-63,-14,19,6.9),(-56,-9,19,5.9),(-57,-5,12,5.6),(-64,-5,1,5.1)],
    "Middle":[(-87,-21,14,8.1),(-83,-18,24,7.5),(-77,-15,25,6.4),(-76,-12,17,5.8),(-81,-12,8,5.0)],
    "Ring":  [(-105,-24,14,7.6),(-99,-22,23,6.8),(-95,-17,25,5.7),(-94,-14,16,5.3),(-100,-15,8,4.7)],
    "Pinky": [(-121,-27,12,6.8),(-114,-25,20,6.2),(-110,-22,22,5.1),(-112,-18,14,4.6),(-118,-18,9,4.1)],
    "Thumb": [(-114,-14,-22,10.2),(-104,-3,-23,8.9),(-88,7,-18,6.9),(-77,8,-10,5.8),(-69,6,0,5.2)],
}
LO=(-172,-63,-48); STEP=1.96; NX,NY,NZ=73,49,49
STR=NY*NZ; field=array("f",[60.0])*(NX*NY*NZ)
def enc(i,j,k):return i*STR+j*NZ+k
def clamp(x,a=0.,b=1.):return max(a,min(b,x))
def smooth(a,b,x):
    t=clamp((x-a)/(b-a));return t*t*(3-2*t)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def unit(a):
    d=math.hypot(*a) or 1.
    return tuple(x/d for x in a)
def brush(a,b,ra,rb,k):
    rbase=min((*ra,*rb))
    d=sub(b,a)
    avg=tuple((ra[i]+rb[i])*.5 for i in range(3))
    den=sum((d[i]/avg[i])**2 for i in range(3))
    ts=tuple(d[i]/(avg[i]**2*max(den,1.e-9)) for i in range(3))
    dims=(NX,NY,NZ)
    lo=[max(0,math.floor((min(a[i],b[i])-max(ra[i],rb[i])-k-3-LO[i])/STEP)) for i in range(3)]
    hi=[min(dims[i],math.ceil((max(a[i],b[i])+max(ra[i],rb[i])+k+3-LO[i])/STEP)+1) for i in range(3)]
    for i in range(lo[0],hi[0]):
        x=LO[0]+i*STEP-a[0]
        for j in range(lo[1],hi[1]):
            y=LO[1]+j*STEP-a[1]
            for q in range(lo[2],hi[2]):
                z=LO[2]+q*STEP-a[2]
                t=clamp(x*ts[0]+y*ts[1]+z*ts[2])
                coord=(x,y,z)
                f=(math.sqrt(sum(((coord[u]-t*d[u])/(ra[u]+t*(rb[u]-ra[u])))**2 for u in range(3)))-1)*rbase
                ix=enc(i,j,q); old=field[ix]
                h=max(0.,k-abs(old-f))
                field[ix]=min(old,f)-h*h/(4*k)
def stroke(seq,k):
    for a,b in zip(seq,seq[1:]):brush(a[:3],b[:3],a[3:],b[3:],k)
# Narrow wrist and full metacarpal section; sculpt two separate palm pads and a thumb web.
stroke([(-146,-32,4,16,13,17),(-128,-26,-1,20,15,22),(-109,-22,-2,22,15,23),(-87,-18,-3,17,12,17),(-73,-16,0,10,9,13)],6)
stroke([(-130,-28,8,15,12,15),(-112,-24,11,15,14,15),(-94,-20,9,13,12,15)],4.2)
stroke([(-135,-27,-7,15,12,12),(-117,-20,-16,16,13,13),(-102,-13,-16,16,11,12),(-91,-9,-13,11,9,10)],4.8)
stroke([(-101,-10,-14,11,10,10),(-83,-5,-10,9,8,9),(-75,-5,-4,7,7,8)],3.0)
for label,digit in FINGERS.items():
    seq=[(x,y,z,r,r*.93,r*.94) for x,y,z,r in digit]
    stroke(seq,2.8 if label=="Thumb" else 2.05)

# March tetrahedra with a fixed lattice diagonal and shared edge vertices.
verts=[];coords=[];indices=[];cached={}
corners=[(0,0,0),(1,0,0),(0,1,0),(1,1,0),(0,0,1),(1,0,1),(0,1,1),(1,1,1)]
off=[enc(*t) for t in corners]
around=[1,3,2,6,4,5]
tets=[(0,around[k],around[(k+1)%6],7) for k in range(6)]
for i in range(NX-1):
    for j in range(NY-1):
        for k in range(NZ-1):
            o=enc(i,j,k);v=[field[o+a] for a in off]
            if min(v)>=0 or max(v)<0:continue
            def point(a,b):
                key=tuple(sorted((o+off[a],o+off[b])))
                if key in cached:return cached[key]
                t=v[a]/(v[a]-v[b])
                loc=tuple(origin+corners[a][d]+t*(corners[b][d]-corners[a][d]) for d,origin in enumerate((i,j,k)))
                q=len(verts);coords.append(loc)
                verts.append(tuple(LO[d]+STEP*loc[d] for d in range(3)))
                cached[key]=q
                return q
            for tet in tets:
                inside=[a for a in tet if v[a]<0]
                outside=[a for a in tet if v[a]>=0]
                if not inside or not outside:continue
                if len(inside)==1:
                    indices.extend(point(inside[0],q) for q in outside)
                elif len(outside)==1:
                    indices.extend(point(outside[0],q) for q in inside)
                else:
                    a=point(inside[0],outside[0]);b=point(inside[0],outside[1])
                    c=point(inside[1],outside[1]);d=point(inside[1],outside[0])
                    indices.extend((a,b,c,a,c,d))
if not 1500<len(verts)<65000:raise ValueError(len(verts))
for d in range(3):
    if min(v[d] for v in coords)<1 or max(v[d] for v in coords)>[NX,NY,NZ][d]-2:
        raise ValueError("Clipped glove volume")
counts={}; neighbors=[set() for _ in verts]
for a,b,c in zip(indices[::3],indices[1::3],indices[2::3]):
    for e in [(a,b),(b,c),(c,a)]:
        key=tuple(sorted(e));counts[key]=counts.get(key,0)+1
        neighbors[e[0]].add(e[1]);neighbors[e[1]].add(e[0])
if not all(v==2 for v in counts.values()):raise ValueError("Glove surface is not closed")
remaining=set(range(len(verts))); components=[]
while remaining:
    seed=min(remaining); seen={seed}; stack=[seed]
    while stack:
        a=stack.pop()
        found=neighbors[a]-seen
        seen.update(found);stack.extend(found)
    remaining.difference_update(seen); components.append(seen)
if len(components)>1:
    keep=max(components,key=len)
    print("Component sizes:",sorted(map(len,components),reverse=True))
    if len(keep)<.985*len(verts):
        for part in components:
            if len(part)>40:
                print("Part bounds:",[round(min(verts[k][d] for k in part),1) for d in range(3)],[round(max(verts[k][d] for k in part),1) for d in range(3)])
        raise ValueError("Glove has a detached anatomical part")
    order=sorted(keep); remap={old:new for new,old in enumerate(order)}
    verts=[verts[k] for k in order];coords=[coords[k] for k in order]
    indices=[remap[k] for k in indices if k in keep]
def sample(x,y,z):
    i,j,k=map(math.floor,(x,y,z)); o=enc(i,j,k)
    a,b,c=x-i,y-j,z-k
    return sum(field[o+off[n]]*(a if dx else 1-a)*(b if dy else 1-b)*(c if dz else 1-c) for n,(dx,dy,dz) in enumerate(corners))
norms=[]
for x,y,z in coords:
    e=.56
    norms.append(unit((sample(x+e,y,z)-sample(x-e,y,z),sample(x,y+e,z)-sample(x,y-e,z),sample(x,y,z+e)-sample(x,y,z-e))))
for k in range(0,len(indices),3):
    a,b,c=indices[k:k+3];u,v=sub(verts[b],verts[a]),sub(verts[c],verts[a])
    cross=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
    n=tuple(norms[a][d]+norms[b][d]+norms[c][d] for d in range(3))
    if dot(cross,n)<0:indices[k+1],indices[k+2]=indices[k+2],indices[k+1]
cols=[];morph=[]
for (x,y,z),n in zip(verts,norms):
    # Actual pigmentation and creases; the production glove shader supplies fine grain.
    contact=math.exp(-((z-1)/7.1)**2-((y+1)/8.9)**2)*smooth(-126,-66,x)
    rear=1-smooth(-137,-104,x)
    crease=(.5+.5*math.sin(.61*x+.36*y+.26*z))**13 * smooth(8,24,z) * smooth(-126,-75,x)
    seam=math.exp(-((z-18-.055*(x+95))/1.0)**2)*smooth(-146,-135,x)*(1-smooth(-123,-113,x))
    pad=smooth(-6,18,z)*smooth(-30,-9,y)
    base=.83+.09*math.sin(x*.19+z*.23)*math.sin(y*.25)+.19*pad-.25*contact-.08*crease-.11*rear
    cols.append((.098*base+.026*seam,.075*base+.021*seam,.050*base+.014*seam))
    trailing=math.exp(-((x+108)/23.0)**2)*smooth(10,26,z)*(1-smooth(-95,-79,x))
    morph.append((-trailing*.0013,-trailing*.0038,trailing*.0018))
data=bytearray(); views=[];access=[]
def pack(values,typ,arity,is_index=False):
    start=len(data)
    if is_index:
        flat=values;fmt='H';kind=5123
    else:
        flat=[a for v in values for a in v];fmt='f';kind=5126
    data.extend(struct.pack('<'+fmt*len(flat),*flat))
    views.append(dict(buffer=0,byteOffset=start,byteLength=len(data)-start,target=34963 if is_index else 34962))
    a=dict(bufferView=len(views)-1,componentType=kind,count=len(values),type=typ)
    if arity==3:
        a['min']=[min(v[i] for v in values) for i in range(3)];a['max']=[max(v[i] for v in values) for i in range(3)]
    access.append(a)
    data.extend(b'\0'*(-len(data)%4))
    return len(access)-1
attrs=dict(POSITION=pack([tuple(x*.001 for x in v) for v in verts],"VEC3",3),NORMAL=pack(norms,"VEC3",3),COLOR_0=pack(cols,"VEC3",3))
ix=pack(indices,"SCALAR",1,True)
m=pack(morph,"VEC3",3)
doc=dict(asset=dict(version='2.0',generator='Ashfall spoon-glove sculpt'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name='SpoonLeftGlove')],meshes=[dict(primitives=[dict(attributes=attrs,indices=ix,material=0,targets=[dict(POSITION=m)])],weights=[0],extras=dict(targetNames=['RelaxFingers']))],buffers=[dict(byteLength=len(data))],bufferViews=views,accessors=access,materials=[dict(name='Field leather',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.85))])
h=json.dumps(doc,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
path=Path("assets/models/player/glove_spoon_left.glb")
with path.open("wb") as f:
    f.write(struct.pack('<4sIIII',b'glTF',2,28+len(data)+len(h),len(h),0x4e4f534a));f.write(h)
    f.write(struct.pack('<I4s',len(data),b'BIN\0'));f.write(data)
print(f"{len(verts)} vertices, {len(indices)//3} triangles; closed connected glove mesh")
