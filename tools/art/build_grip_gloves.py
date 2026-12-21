"""Bake Ashfall's fitted right gloves. Run from the project root with Python 3.12,
numpy, scipy, scikit-image and fast-simplification. Left gloves mirror in the lab.
Coordinates in mm. Y runs along the grip toward the index, Z toward the thumb.
"""
import json
import struct
from pathlib import Path

import fast_simplification
import numpy as np
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes


def normalize(a):
    return a / np.maximum(1e-10, np.linalg.norm(a, axis=-1, keepdims=True))


def glb(name, vertices, normals, colors, faces):
    """One static mesh with baked wear and contact shading in linear RGB."""
    data = bytearray()
    views, accessors = [], []

    def pack(a, fmt, kind, index=False):
        a = np.ascontiguousarray(a, dtype=fmt)
        views.append(dict(buffer=0, byteOffset=len(data), byteLength=a.nbytes,
                          target=34963 if index else 34962))
        data.extend(a.tobytes())
        accessors.append(dict(bufferView=len(views)-1, componentType=5125 if index else 5126,
                              type=kind, count=len(a), min=a.reshape(len(a), -1).min(0).tolist(),
                              max=a.reshape(len(a), -1).max(0).tolist()))
        return len(views)-1

    attr = dict(POSITION=pack(vertices/1000, '<f4', 'VEC3'),
                NORMAL=pack(normals, '<f4', 'VEC3'), COLOR_0=pack(colors, '<f4', 'VEC3'))
    prim = dict(attributes=attr, indices=pack(faces.flatten(), '<u4', 'SCALAR', True), material=0)
    doc = dict(asset=dict(version="2.0", generator="Ashfall glove workshop"),
               scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=name)],
               meshes=[dict(primitives=[prim])], buffers=[dict(byteLength=len(data))],
               materials=[dict(name="Oiled canvas", pbrMetallicRoughness=dict(
                   metallicFactor=0, roughnessFactor=0.82))], bufferViews=views, accessors=accessors)
    header = json.dumps(doc, separators=(',', ':')).encode()
    header += b' ' * (-len(header) % 4)
    path = Path('assets/models/player') / (name + '.glb')
    with path.open('wb') as f:
        f.write(struct.pack('<4sIIII', b'glTF', 2, 28+len(data)+len(header), len(header), 0x4e4f534a))
        f.write(header)
        f.write(struct.pack('<I4s', len(data), b'BIN\0'))
        f.write(data)
    print(path, len(faces), 'triangles')


def smooth_min(a, b, k):
    return np.minimum(a, b) - np.maximum(k-abs(a-b), 0)**2 / (4*k)


class Field:
    step = 0.78
    origin = np.array([-80., -105., -85.])

    def __init__(self):
        self.values = np.full((258, 222, 257), 100, np.float32)

    def brush(self, a, b, k=4):
        # Linearly tapered sweep of elliptic cross-sections.
        a, b = np.asarray(a), np.asarray(b)
        margin = np.maximum(a[3:], b[3:]) + k + 3
        lo = np.maximum(0, np.floor((np.minimum(a[:3], b[:3])-margin-self.origin)/self.step).astype(int))
        hi = np.minimum(self.values.shape, np.ceil((np.maximum(a[:3], b[:3])+margin-self.origin)/self.step).astype(int))
        box = tuple(slice(i, j) for i, j in zip(lo, hi))
        xyz = np.ogrid[box]
        p = [(q.astype('f')*self.step + float(self.origin[i]-a[i])) for i, q in enumerate(xyz)]
        d = b-a
        r = (b[3:] + a[3:]) * .5
        denom = np.sum((d[:3]/r)**2)
        t = np.clip(sum(x*float(dx/rr**2) for x, dx, rr in zip(p, d, r))/max(float(denom), 1e-8), 0, 1)
        dist = (np.sqrt(sum(((x-t*float(d[i]))/(float(a[i+3])+t*float(d[i+3])))**2
                            for i, x in enumerate(p)))-1)*float(r.min())
        self.values[box] = smooth_min(self.values[box], dist, k)

    def stroke(self, points, blend):
        for a, b in zip(points, points[1:]):
            self.brush(a, b, blend)

    def sample(self, p):
        return map_coordinates(self.values, ((p-self.origin)/self.step).T, order=1, mode='nearest')

    def normal(self, p):
        return normalize(np.stack([self.sample(p+axis)-self.sample(p-axis)
                                   for axis in np.eye(3)*1.1], axis=1))

    def mesh(self, radius):
        x, y, z = np.ogrid[tuple(slice(n) for n in self.values.shape)]
        x, y, z = [a.astype('f')*self.step+float(o) for a, o in zip((x,y,z), self.origin)]
        self.values = gaussian_filter(self.values, 0.95)
        # The palm and finger pads compress against the handle or the paper sleeve.
        dist = np.sqrt(x*x + z*z)
        surface = radius - .12
        if radius == 27:
            # Grip rings are 5 mm wide, spaced 14 mm apart. Bridge the small gaps.
            surface = 26.0 + .96 * np.clip(1.65 - abs((y+5) % 14 - 7)/3.5, 0, 1)
        self.values = -smooth_min(-self.values, dist-surface, 1.7)
        if radius == 27:
            # Thumb rests on the raised switch. Its long axis is parallel to Y.
            along = -.53*x+.848*z
            across = .848*x+.53*z
            switch = np.maximum(np.maximum(abs(across)-9.6,abs(y-50)-13.1),abs(along-27)-4.5)
            self.values = -smooth_min(-self.values,switch,2.7)
        assert all(np.min(np.take(self.values,[0,-1],axis=i))>0 for i in range(3))
        v, f, _, _ = marching_cubes(self.values, 0, allow_degenerate=False)
        v, f = fast_simplification.simplify(v.astype(float)*self.step+self.origin,
                                             f.copy(), target_count=23500, agg=5)
        n = self.normal(v)
        if np.sum(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*n[f[:,0]]) < 0:
            f = f[:,::-1]
        return v, n, f


def polar(radius, angle, height):
    a = np.radians(angle)
    return np.stack([radius*np.cos(a), height, radius*np.sin(a)], axis=-1)


def digit(field, radius, controls):
    """Each control contains angle around handle, axial position, pad radius, lift."""
    curve = CubicSpline(np.arange(len(controls)), controls)
    angle, y, r, lift = curve(np.linspace(0, len(controls)-1, 22)).T
    xyz = polar(radius+r+lift, angle, y)
    field.stroke(np.column_stack((xyz, r, r*.96, r)), 1.65)
    return xyz, r



def sculpt(can):
    field = Field()
    R = 42 if can else 27
    wrist = (66, -24, 63) if can else (61, -42, 23)
    # Heel, dorsal arch, thenar pad and the web between thumb and index.
    field.stroke([(*wrist, 25, 31, 23), (R+18,-9,24, 22,39,25),
                  (R+15,0,1, 18,42,25)], 7)
    field.stroke([(R+14,-17,12, 18,27,22), (R+7,-17,-16, 17,22,17)], 6)
    field.stroke([(R+16,0,25, 21,28,20), (R+5,16,31, 17,22,16),
                  (R-6,26,31, 15,15,14)], 6)
    field.stroke([(R+16,21,12, 15,18,22),(R+10,22,-13, 16,18,15)], 5)
    if not can:
        field.stroke([(*wrist,24,27,23),(53,-23,6,21,22,23)], 6)
    fingers = []
    for i,(h, width, start, end, rise) in enumerate([
            (30,10.5,-26,-118 if can else -158,5.0),
            (9.5,10.8,-29,-129 if can else -171,1.0),
            (-11,10.0,-29,-122 if can else -164,-2.0),
            (-30,8.9,-25,-100 if can else -140,-4.0)]):
        base = polar(R+width+5,start,h)
        field.brush((R+17,h*.89,2,14,width+1,14),(*base,12,width,11),3.5)
        arc = end-start
        fingers.append(digit(field, R, [
            (start,h,width,4.3),
            (start+arc*.22,h+rise*.28,width*.94,-.7),
            (start+arc*.445,h+rise*.52,width,1.2),
            (start+arc*.65,h+rise*.68,width*.90,-.85),
            (start+arc*.794,h+rise*.83,width*.90,.15),
            (end,h+rise,width*.81,-1.2)]))
    if can:
        thumb = [(32,4,18,1),(49,14,14,-.5),(69,23,12,1.3),
                 (87,26,11.4,-.65),(100,20,10.6,-1.0)]
    else:
        thumb = [(34,0,17,0),(55,14,14,-.2),(75,24,12,.2),
                 (98,33,11.6,-.9),(122,44,10.5,3.6)]
    fingers.append(digit(field,R,thumb))
    return field, fingers, R


class Trim:
    """Project piping and saddle stitches onto the sculpt before export."""
    def __init__(self, field):
        self.field = field
        self.parts = []

    def project(self, starts, directions):
        points = starts.copy()
        for _ in range(12):
            points -= directions * self.field.sample(points)[:,None]
        return points, self.field.normal(points)

    def cord(self, line, normals, radius, color, count=6):
        tangent = normalize(np.gradient(line, axis=0))
        side = normalize(np.cross(tangent, normals))
        axis = normalize(np.cross(side, tangent))
        theta = np.arange(count)*2*np.pi/count
        n = axis[:,None,:]*np.cos(theta)[None,:,None]+side[:,None,:]*np.sin(theta)[None,:,None]
        v = line[:,None,:]+n*radius
        ii = np.arange((len(line)-1)*count)
        jj = np.where(ii%count==count-1,ii+1-count,ii+1)
        faces = np.concatenate([np.column_stack([ii,jj,ii+count]),np.column_stack([jj,jj+count,ii+count])])
        v, n = v.reshape(-1,3), n.reshape(-1,3)
        self.parts.append((v,n,np.broadcast_to(color,v.shape),faces))

    def stitches(self, points, normals):
        d = np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
        length = d[-1]
        if length<5:
            return
        along = CubicSpline(d,points)
        up = CubicSpline(d,normals)
        for start in np.arange(.3,length-2.9,3.8):
            at = start+np.array([0,.35,1.3,2.25,2.6])
            n = normalize(up(at))
            self.cord(along(at)+n*np.array([-.28,.07,.16,.07,-.28])[:,None],n,.27,[.36,.246,.139],5)

    def digit(self, line, width):
        t = np.linspace(1,19,64)
        spline = CubicSpline(np.arange(len(line)),line)
        centers = spline(t)
        tangent = normalize(spline(t,1))
        side = normalize(np.cross(centers*np.array([1,0,1]),tangent))
        outward = normalize(np.cross(tangent,side))
        for sign in [-1,1]:
            for seam_angle in [42,32]:
                a = np.radians(sign*seam_angle)
                ray = outward*np.cos(a)+side*np.sin(a)
                pos, n = self.project(centers,ray)
                # Stop at the web of the thumb or a neighbouring knuckle.
                valid = (np.sum(n*ray,axis=1)>.6) & (np.linalg.norm(pos-centers,axis=1)<np.interp(t,np.arange(len(width)),width)+1.2)
                for segment in np.split(np.flatnonzero(valid),np.where(np.diff(np.flatnonzero(valid))>1)[0]+1):
                    if len(segment)<8:
                        continue
                    if seam_angle==42:
                        self.cord(pos[segment],n[segment],.47,[.041,.03,.022])
                    else:
                        self.stitches(pos[segment],n[segment])

    def dorsal(self, radius):
        # Rounded, double-stitched reinforcements on the back of the hand.
        for i in range(4):
            y = [27,9,-10,-27][i]
            z = np.linspace(-11,15 if i==0 else 23,34)
            base = np.column_stack((np.full_like(z,radius+13),y-.075*z,z))
            pos, n = self.project(base,np.broadcast_to([1.,0,0],base.shape))
            self.cord(pos,n,1.2,[.086,.057,.035],8)
            self.stitches(pos+n*1.1,n)
        for z in [3,8,13]:
            y = np.linspace(-28,28,60)
            base = np.column_stack((np.full_like(y,radius+13),y,z+np.cos(y*.06)*4))
            pos, n = self.project(base,np.broadcast_to([1.,0,0],base.shape))
            self.cord(pos,n,.62,[.081,.055,.035])

    def finish(self, base):
        vs, ns, cs, fs = [], [], [], []
        start = 0
        for v, n, c, f in [base]+self.parts:
            vs.append(v)
            ns.append(n)
            cs.append(c)
            fs.append(f+start)
            start += len(v)
        return tuple(map(np.concatenate, (vs,ns,cs,fs)))


def bake(can):
    field, fingers, radius = sculpt(can)
    v, n, f = field.mesh(radius)
    trim = Trim(field)
    trim.dorsal(radius)
    # Aged saddle leather with dark reinforcements and compressed seams.
    x, y, z = v.T
    radial = np.hypot(x,z)
    shade = np.ones(len(v))
    for step in (2.5,6,12,22):
        shade *= np.clip(.64+.36*field.sample(v+n*step)/step, .58, 1)
    shade *= .52+.48*np.clip((radial-radius)/10,0,1)
    shade *= 1 + .04*np.sin(x*.7+z*.4)*np.sin(y*1.3)+.035*np.sin(y*.6+x*.25)
    colors = np.tile([.215,.134,.075],(len(v),1))
    for i,(centers,widths) in enumerate(fingers):
        # Lay out the leather panels and stitched borders in coordinates along each digit.
        line = CubicSpline(np.arange(len(centers)), centers)
        t = np.linspace(0, len(centers)-1, 144)
        points = line(t)
        tangents = normalize(line(t,1))
        distances = np.r_[0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
        dist, idx = cKDTree(points).query(v)
        d = distances[idx]
        length = distances[-1]
        rel = v-points[idx]
        out = normalize(points*np.array([1,0,1]))
        side = normalize(np.cross(out,tangents))
        transverse = (rel*side[idx]).sum(1)
        high = (rel*out[idx]).sum(1)
        width = np.interp(t[idx], np.arange(len(widths)), widths)
        active = (dist < width+2.7) & (d>3)
        patch = active & (high>2) & (abs(transverse)<width*.83)
        colors[patch] = [.132,.089,.059]
        cap = active & ((d>length-9) | (high<0))
        colors[cap] = [.066,.049,.038]
        border = active & (high>1) & (abs(abs(transverse)-width*.77)<1.2)
        colors[border] = [.052,.038,.026]
        trim.digit(centers,widths)
        # Raised protection across proximal joints, short flex grooves.
        for center in ([.50] if i==4 else [.45,.79]):
            dx = d-length*center
            pad = patch & (abs(dx)<5.1)
            colors[pad] = [.065,.055,.044]
            ridge = np.exp(-((dx/5.0)**4))*(.6+.38*np.cos(dx*2))
            v += n*(ridge*patch)[:,None]
            shade[pad] *= (.8+.23*np.cos(2*dx[pad]))
    n = normalize(n)
    glb('glove_beans' if can else 'glove_flashlight',*trim.finish((v,n,colors*shade[:,None],f)))


if __name__ == '__main__':
    bake(False)
    bake(True)
