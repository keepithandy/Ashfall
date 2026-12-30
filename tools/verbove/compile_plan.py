"""Compile the terrain, individual thresholds and street graph for Verbove.

Run with Python + NumPy. No Crossroads survey, scene or baked houses are inputs.
"""
from math import sin, cos, atan2, hypot, dist, radians
import numpy as np
import json, sys
from pathlib import Path

def blend(d,start,end):
    t=np.clip((d-start)/(end-start),0,1)
    return t*t*(3-2*t)

def excavate(path,plan,homes):
    x=np.arange(-700.,701.,2)
    z=np.arange(-750.,751.,2)
    nx,nz=len(x),len(z)
    X,Z=np.meshgrid(x,z)
    roads=plan['roads']
    stream=np.asarray(plan['creek'])
    bank=np.interp(Z,stream[:,1],stream[:,0])
    water=.0045*Z-.65
    gap=abs(X-bank)
    def sample(q):
        u,v=q
        j=min(max(1,z.searchsorted(v)),nz-1)
        return float(np.interp(v,z[j-1:j+1],[np.interp(u,x,h[i]) for i in (j-1,j)]))
    # An incised, willow-fringed valley, with a glacial hogback in the
    # west and a series of lower shoulders between the village and pit.
    def swell(a,b,width,reach,amplitude,rot=0):
        u=(X-a)*cos(rot)+(Z-b)*sin(rot)
        v=(Z-b)*cos(rot)-(X-a)*sin(rot)
        return amplitude*np.exp(-((u/width)**2+(v/reach)**2))
    h=water+1.85+np.minimum(gap,595)*.0115
    h+=swell(-554,-136,160,407,21,-.38)+swell(-412,394,160,258,13,.46)
    h+=swell(-446,-536,183,137,12)+swell(-280,-213,138,139,4.65)
    h+=swell(-615,698,245,307,19)+swell(-225,733,149,266,10,-.81)
    h+=swell(191,-448,208,308,12,.32)+swell(394,-321,201,138,9,.54)
    h+=swell(88,-55,105,122,4.88,.34)+swell(-40,-247,98,112,3.6,.6)
    h+=swell(413,29,175,256,7.2,-.48)+swell(176,259,131,233,5.1,.87)
    h+=swell(566,371,140,372,14,-.36)+swell(304,616,152,304,8.3,-.66)
    h+=swell(702,-600,215,247,18)+swell(-90,-733,144,142,9)
    h-=swell(394,-275,65,51,4.8)+swell(201,-155,159,51,1.36,-.20)
    h-=swell(45,172,86,80,1.4,.34)+swell(-382,66,202,62,4.7,-.08)
    h+=.87*np.sin(X*.015+Z*.019)+.62*np.cos(Z*.027-X*.013)
    h+=.38*np.cos(X*.047+Z*.019)*np.sin(Z*.052)
    h+=.17*np.sin(X*.097-Z*.032)*np.cos(Z*.091+X*.021)
    h+=.072*np.sin(X*.161+Z*.184)*np.cos(Z*.169-X*.186)
    h+=.033*np.sin(X*.52+Z*.17)*np.cos(Z*.53-X*.41)
    # Low fields and lateral floodplain. The bed under each bridge stays
    # open all the way through. Only embankments are prepared for the decks.
    wet_width=3.65+1.2*np.cos(.021*Z)+.57*np.sin(.085*Z)+2*np.exp(-((Z+55)/34)**2)
    wet_width+=2.2*np.exp(-((Z-207)/18)**2)+1.4*np.exp(-((Z+334)/23)**2)
    low=water+1.44+.13*np.sin(Z*.09)+np.minimum(gap,73)*.003+.13*np.sin(X*.16+Z*.08)
    h=low+np.maximum(.04,h-low)*blend(gap,12,92)
    bed=water-.85+.055*np.sin(X*.7-Z*.19)+1.86*blend(gap,wet_width-3,wet_width+3.7)
    h=bed+(h-bed)*blend(gap,wet_width+2.8,wet_width+10.1)
    for a,b,l,width,kind,rise in plan['bridges'].values():
        h+=(.0045*b-.65+rise-h)*blend(abs(X-a),5.5,l-1)*(1-blend(abs(X-a),l+1,l+18))*(1-blend(abs(Z-b),width*.5+2,width*.5+10))
    # Sample the route in metres, fair the longitudinal section in both
    # directions and feather its crossfall well outside the carriageway.
    delta=np.zeros_like(h)
    weight=np.zeros_like(h)
    pavement=np.full_like(h,100.)
    trails=np.full_like(h,100.)
    for name,r in roads.items():
        if r['kind']==3:continue
        path2=np.array(r['points'])
        arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path2,axis=0),axis=1))]
        m=np.linspace(0,arc[-1],max(4,round(arc[-1])+1))
        centre=np.column_stack([np.interp(m,arc,q) for q in path2.T])
        level=np.array([sample(p) for p in centre])
        for a,b,l,w,kind,rise in plan['bridges'].values():
            level+=(.0045*b-.65+rise-level)*(1-blend(np.linalg.norm(centre-[a,b],axis=1),l+2,l+20))
        radius=13 if r['kind']==0 else 8
        kernel=np.hanning(2*radius+1)
        level=np.convolve(np.pad(level,radius,mode='edge'),kernel/kernel.sum(),mode='valid')
        limit=.097 if not r['kind'] else .132
        for series in (level,level[::-1]):
            for i in range(1,len(series)):
                series[i]=np.clip(series[i],series[i-1]-limit,series[i-1]+limit)
        best=np.full_like(h,1e6)
        cut=np.zeros_like(h)
        for i,(a,b) in enumerate(zip(path2,path2[1:])):
            bounds=np.stack([np.minimum(a,b)-19,np.maximum(a,b)+19]).T
            xs,xe=x.searchsorted(bounds[0])
            zs,ze=z.searchsorted(bounds[1])
            sl=np.s_[zs:ze,xs:xe]
            dx,dz=b-a
            rx=X[sl]-a[0]
            rz=Z[sl]-a[1]
            t=np.clip((rx*dx+rz*dz)/(dx*dx+dz*dz),0,1)
            sep=np.hypot(rx-t*dx,rz-t*dz)
            target=np.interp(arc[i]+t*(arc[i+1]-arc[i]),m,level)-.014*np.minimum(sep,r['width']*.5)
            nearer=sep<best[sl]
            cut[sl][nearer]=target[nearer]-h[sl][nearer]
            best[sl][nearer]=sep[nearer]
        amount=(1-blend(best,r['width']/2+1.2,14))*blend(gap,7.5,12.5)
        if r['kind']==2:
            amount*=.67
            trails=np.minimum(trails,best-r['width']*.5)
        else:
            pavement=np.minimum(pavement,best-r['width']*.5)
        delta+=amount*cut
        weight+=amount
    h+=delta/np.maximum(1,weight)
    # Grade pads in each garden's own basis. Use both paving levels so that
    # the last riser at the back door also meets the garden, never a mound.
    pads=[]
    for key,(a,b) in plan['landmarks'].items():
        u,v,degrees=plan['civic'][key]
        u+=1.4
        v+=1.3
        fx,fz=sin(radians(degrees)),cos(radians(degrees))
        pads.append((a,b,u,v,fx,fz,round(sample((a,b)),3),0,0))
    for id,home in homes.items():
        a,b,c,e=home['site']
        fx,fz=home['forward']
        u,v=6.55,8.9
        flat=round(sample((a,b))*.86+sample((c,e))*.14,3)
        home['y']=round(flat+home['lift'],3)
        pads.append((a,b,u,v,fx,fz,flat,home['slope'],home['offset']))
    total=np.zeros_like(h)
    weights=np.zeros_like(h)
    fixed=np.zeros_like(h)
    for a,b,u,v,fx,fz,flat,slope,offset in pads:
        xs,xe=x.searchsorted([a-37,a+37])
        zs,ze=z.searchsorted([b-37,b+37])
        sl=np.s_[zs:ze,xs:xe]
        dx=(X[sl]-a)*fz-(Z[sl]-b)*fx
        dz=(X[sl]-a)*fx+(Z[sl]-b)*fz
        edge=np.maximum(abs(dx)-u,abs(dz)-v)
        shape=flat+slope*np.clip((dz-offset)/7.6,-1.,1.)
        gain=1-blend(edge,.85,10.5)
        # Prioritise the nearest foundation where feathered margins overlap.
        w=gain**5
        total[sl]+=(shape-h[sl])*w
        weights[sl]+=w
        fixed[sl]=np.maximum(fixed[sl],gain)
    # The house takes priority within its surveyed footprint, the road
    # takes priority over the feather of earth outside a plot.
    affinity=blend(pavement,.25,6)*(.3+.7*blend(trails,.05,5))
    h+=total/np.maximum(weights,1.e-9)*fixed*blend(gap,8.3,13)*np.maximum(affinity,blend(fixed,.96,.999))
    # Remove small spikes at junctions. Keep only low frequency slopes along
    # the driveable surface. Never fill the river where a lane crosses it.
    edge=np.minimum(pavement,trails+.75)
    w=(1-blend(edge,0,5.5))*blend(gap,10,18)*(1-blend(fixed,.85,1.))
    for _ in range(6):
        m=np.pad(h,1,mode='edge')
        h+=((m[1:-1,2:]+m[1:-1,:-2]+m[2:,1:-1]+m[:-2,1:-1])*.25-h)*w*.78
    for a,b,l,width,kind,rise in plan['bridges'].values():
        along=abs(X-a)
        side=abs(Z-b)
        deck=.0045*b-.65+rise
        gain=blend(along,l-5,l-1)*(1-blend(along,l+1,l+16))*(1-blend(side,width*.5+1.6,width*.5+7.5))
        h+=(deck-.024-h)*gain
        h-=np.maximum(0,h-deck+.021)*(1-blend(along,l+.5,l+3))*(1-blend(side,width*.5,width*.5+1))
    if not np.isfinite(h).all():raise ValueError("non-finite grade")
    output=Path(path)
    with open(output,'wb') as f:
        np.array([nx,nz],dtype='<i4').tofile(f)
        for field in [x,z,h]:field.astype('<f4').tofile(f)
    print('Physical grade',output,'metres',round(h.min(),1),round(h.max(),1))
    return sample

def fmt(v):return str(round(float(v),7))
def vec(p):return 'Vector2('+','.join(fmt(f) for f in p)+')'
def write(fn,data):fn.write_text(data,encoding='utf8',newline='\n')

def build(plan,lots,root):
    if len(sys.argv)!=2:raise SystemExit('Supply an output file for the terrain grid')
    tools=root/'tools/art/reclamation/village'
    sites=json.loads((tools/'sites.json').read_text(encoding='utf8'))
    blue=json.loads((root/'tools/art/household/blueprints.json').read_text(encoding='utf8'))
    (root/'scenes/levels/verbove').mkdir(parents=True,exist_ok=True)
    homes={}
    for id,name,x,z,s,d,donor,title in lots:
        a,b,c,e=plan['sites'][id]
        site=sites[donor]
        up=(c-a)/d,(e-b)/d
        front=site['paving'][1][2]
        back=site['paving'][-1][2]
        lift=round(-(front+back)*.5+.055,3)
        homes[id]=dict(site=(a,b,c,e),donor=donor,forward=up,title=title,lift=lift,name=name,
            slope=.5*(front-back),offset=(site['path'][0][1]-site['fence'][1][1][1])*.5-8.)
    sample=excavate(sys.argv[1],plan,homes)
    header='## Verbove, 1980. Generated from tools/verbove/plan.py. Metres, Z south.\n'
    lines=['@tool','extends RefCounted',header,'const STREETS := {']
    for name,road in plan['roads'].items():
        lines.append('    "%s":{"kind":%s,"width":%s,"path":['%(name,road['kind'],fmt(road['width'])))
        v=[vec(pt) for pt in road['points']]
        lines.append(',\n'.join('        '+','.join(v[i:i+5]) for i in range(0,len(v),5))+']},')
    lines+=['}','const PLACES := {']
    for name,point in plan['landmarks'].items():lines.append('    "%s":%s,'%(name,vec(point)))
    lines+=['}','const CIVIC := {']
    for key,(a,b,deg) in plan['civic'].items():
        lines.append('    "%s":Vector3(%s,%s,%s),'%(key,a,b,fmt(radians(deg))))
    lines+=['}','const BRIDGES := {']
    for name,(a,b,l,w,k,rise) in plan['bridges'].items():
        lines.append('    "%s":{"at":%s,"span":%d,"width":%s,"kind":%d,"deck":%s},'%(name,vec((a,b)),l*2,fmt(w),k,fmt(.0045*b-.65+rise)))
    stream=[vec(t) for t in plan['creek']]
    lines+=['}','const RIVER := [',',\n'.join('    '+','.join(stream[i:i+5]) for i in range(0,len(stream),5)),']','const PARCELS := {']
    entries=[]
    marks=[]
    nodes=[]
    res=[]
    for id,home in homes.items():
        a,b,c,e=home['site']
        donor=home['donor']
        w,t=[m*.01 for m in blue[donor]['floors'][0]['size_cm']]
        p=sites[donor]
        fx,fz=home['forward']
        yaw=atan2(fx,fz)
        cx=p['path'][0][0]
        cy=p['fence'][1][1][1]+8.
        gate=p['path'][0][1]-cy
        ox=a-fz*cx-fx*cy
        oz=b+fx*cx-fz*cy
        y=home['y']
        center=(ox+fz*w/2+fx*t/2,oz-fx*w/2+fz*t/2)
        width=plan['roads'][home['name']]['width']
        start=(c-fx*(width*.5-.18),e-fz*(width*.5-.18))
        row='    {"name":"%s","plot_id":"%s","kind":"af06_%s","x":%s,"z":%s,\n'%(id,id,donor.lower(),fmt(center[0]),fmt(center[1]))
        row+='        "yaw":%s,"floor_y":%s,"side":%s,"garden":"%s",\n'%(fmt(yaw),fmt(y),1 if a>0 else -1,blue[donor]['yard'][0])
        row+='        "entry_offset":%s,"access_width":2.12,"gate_v":%s,"rear_u":%s,"rear_v":-8,"private_fence":true}'%(fmt(p['path'][7][0]-w*.5),fmt(gate),fmt((p['fence'][2][1][0]+p['fence'][5][1][0])*.5-cx))
        entries.append(row)
        marks.append('    {"id":"%s","at":%s,"road":%s,"start":%s,"half":%s}'%(id,vec((a,b)),vec((c,e)),vec(start),vec((w*.5+.7,t*.5+.7))))
        pose='Vector3(%s, %s, %s)'%(fmt(ox),fmt(y),fmt(oz))
        lines.append('    "%s":{"source":"%s","street":"%s","title":"%s","origin":%s,"yaw":%s},'%(id,donor,home['name'],home['title'],pose,fmt(yaw)))
        res.append('[ext_resource type="PackedScene" path="res://scenes/levels/verbove/%s.scn" id="verbove_%s"]'%(id.lower(),id.lower()))
        nodes.append('[node name="%s" parent="." instance=ExtResource("verbove_%s")]\nposition = %s\nrotation = Vector3(0, %s, 0)\n'%(id,id.lower(),pose,fmt(yaw)))
    lines+=['}','const HOMES: Array[Dictionary] = [',',\n'.join(entries),']','const BUILD_PLOTS := [',',\n'.join(marks),']','']
    write(root/'scripts/terrain/verbove_plan.gd','\n'.join(lines))
    world=root/'scenes/levels/verbove_houses.tscn'
    write(world,'[gd_scene format=3]\n\n'+'\n'.join(res)+'\n\n[node name="Houses" type="Node3D"]\n\n'+'\n'.join(nodes))
    print('Compiled',len(homes),'new inhabited lots and',len(plan['roads']),'named ways')
