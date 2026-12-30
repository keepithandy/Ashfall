"""Fit Verbove's former collective fields to the surveyed ground.

Run after plan.py with the same metric grade file. Requires NumPy and
Shapely 2. Derives the furrows, headlands and pasture gates as well as the
outer boundaries. No geometry package or external data is needed at runtime.
"""
from math import cos, sin, radians, ceil, hypot
from pathlib import Path
import json, sys
import numpy as np
from shapely.geometry import Point, Polygon, LineString
from shapely.ops import nearest_points, unary_union
from shapely import get_parts
from plan import ROOT, ROADS, proposal, CREEK, LANDMARKS, CIVIC

RYE, LEY, OPEN, FRUIT = range(4)
# Select the bank of each lane first, then give its wooded side a surveyed
# boundary. Only stakes on the forest side form new divisions. The remaining
# stakes deliberately reach past a road, whose exact sweep clips the parcel.
# name, interior, crop, row direction (degrees), bend at either end, stakes.
BLOCKS = [
    ("Upper rye",(-395,-295),RYE,31,-6,[(-517,-308),(-506,-370),(-455,-368),(-400,-333),(-344,-323),(-319,-278),(-360,-225)]),
    ("Mill ridge",(-299,-207),OPEN,7,-9,[(-371,-228),(-346,-266),(-261,-303),(-220,-275),(-235,-207),(-271,-137),(-325,-162)]),
    ("Horseshoe",(-220,-201),LEY,70,7,[(-250,-307),(-161,-328),(-123,-148),(-268,-131),(-229,-213),(-216,-278)]),
    ("Barn slope",(-431,-222),LEY,47,10,[(-456,-317),(-363,-225),(-346,-170),(-402,-154),(-479,-202),(-496,-273)]),
    ("Old flax",(-400,-104),RYE,62,6,[(-427,-191),(-357,-147),(-340,-104),(-316,-44),(-412,-56),(-464,-132)]),
    ("Mill orchard",(-323,-81),FRUIT,62,-4,[(-357,-139),(-312,-165),(-243,-41),(-310,-35),(-340,-99)]),
    ("Wagon meadow",(-460,-37),LEY,-44,15,[(-577,93),(-529,-34),(-482,-76),(-462,-138),(-405,-169),(-400,-88),(-367,-37)]),
    ("Rye bank",(-386,49),RYE,-29,5,[(-486,13),(-378,-56),(-332,-42),(-306,9),(-356,42),(-397,83),(-427,117)]),
    ("Long stubble",(-298,96),OPEN,-23,17,[(-398,127),(-329,65),(-287,52),(-268,43),(-224,94),(-225,156),(-329,177)]),
    ("Willow back",(-207,136),LEY,-72,-4,[(-245,101),(-188,50),(-106,80),(-170,149),(-194,167),(-212,209),(-249,234)]),
    ("Cattle fold",(-293,204),LEY,-19,-7,[(-372,149),(-211,124),(-259,268),(-301,251),(-369,282)]),
    ("Lower oats",(-325,291),RYE,34,-6,[(-368,283),(-300,255),(-249,274),(-200,370),(-328,333),(-402,262)]),
    ("Lower rye",(-383,429),RYE,36,2,[(-432,326),(-377,347),(-356,373),(-257,414),(-328,540),(-403,465),(-451,406)]),
    ("Shepherd bend",(-207,397),LEY,-19,12,[(-297,465),(-202,344),(-136,305),(-147,434)]),
    ("West hay",(-178,484),LEY,-18,16,[(-309,455),(-133,413),(-152,473),(-198,523),(-258,513),(-311,553)]),
    ("Windbreak",(-40,-267),RYE,7,-2,[(-107,-334),(42,-330),(13,-297),(-39,-251),(-46,-226),(-82,-188),(-116,-241)]),
    ("North orchard",(-54,-360),FRUIT,11,-3,[(-128,-348),(-99,-381),(-59,-390),(2,-334),(-14,-309),(-104,-302)]),
    ("High oats",(60,-339),OPEN,83,12,[(2,-386),(80,-427),(111,-416),(90,-335),(94,-222),(-6,-232)]),
    ("Bee pasture",(112,-340),LEY,82,2,[(119,-428),(168,-444),(165,-279),(100,-256),(95,-341)]),
    ("Chalk brow",(197,-352),RYE,-58,-15,[(131,-452),(232,-423),(292,-371),(185,-270),(144,-277),(120,-303)]),
    ("Distant terraces",(213,-482),LEY,-24,-18,[(89,-443),(144,-515),(186,-521),(263,-559),(327,-572),(296,-510),(247,-481),(198,-476),(146,-445)]),
    ("High ridge",(12,-510),RYE,28,19,[(-89,-577),(-23,-573),(25,-543),(79,-476),(6,-416),(-75,-427)]),
    ("Old hop yard",(19,-213),FRUIT,28,.65,[(4,-267),(38,-243),(30,-212),(58,-174),(29,-163),(-28,-190)]),
    ("Tower shoulder",(235,-172),LEY,-22,-9,[(148,-207),(205,-252),(230,-249),(268,-222),(300,-225),(323,-193),(287,-104),(186,-124)]),
    ("Cemetery hill",(261,-74),OPEN,-7,-7,[(176,-91),(213,-122),(253,-89),(331,-52),(345,-13),(258,-51),(204,-40)]),
    ("Granary orchard",(234,30),FRUIT,9,2,[(182,-3),(223,-31),(315,13),(257,53),(236,38),(202,38)]),
    ("Lower chalk",(417,-16),RYE,19,16,[(293,35),(354,-115),(457,-107),(486,-35),(452,11),(412,58),(351,80)]),
    ("Apiary remnant",(166,96),FRUIT,27,4,[(120,65),(200,49),(239,108),(196,152),(131,128)]),
    ("Behind the barn",(227,182),LEY,29,9,[(182,124),(247,148),(282,256),(189,210)]),
    ("Depot wheat",(375,141),RYE,31,5,[(295,28),(341,62),(374,122),(415,138),(471,151),(431,231),(365,202),(302,141),(279,98)]),
    ("Granary stubble",(410,287),OPEN,-20,12,[(311,253),(451,203),(539,263),(471,322),(409,327),(361,374)]),
    ("Pear orchard",(271,300),FRUIT,32,7,[(167,242),(203,176),(322,245),(321,301),(289,321),(257,365)]),
    ("Pear lane oats",(142,298),RYE,-49,14,[(90,209),(229,188),(163,280),(140,348),(83,374)]),
    ("Birch lea",(187,346),LEY,-44,-12,[(89,381),(145,355),(175,281),(228,288),(276,356),(183,415),(105,441)]),
    ("Barley rise",(200,433),RYE,-15,21,[(83,409),(233,349),(348,345),(387,413),(291,413),(221,442),(112,512)]),
    ("Far barley",(229,527),OPEN,-33,6,[(120,552),(196,485),(258,478),(337,449),(306,516),(239,554),(138,579)]),
    ("Threshing meadow",(42,261),LEY,2,6,[(0,219),(44,203),(123,223),(106,344),(-14,278)]),
    ("River rye",(8,352),RYE,-14,-9,[(-61,306),(5,299),(105,320),(68,399),(-52,433),(-103,407)]),
    ("Hay fork",(56,451),LEY,58,9,[(-61,414),(45,388),(119,418),(105,511),(12,543)]),
    ("Birch hollow",(-20,510),LEY,56,-15,[(-97,452),(-36,443),(32,549),(69,563),(68,579),(12,587),(-46,545)]),
]


def grade(path):
    with Path(path).open("rb") as f:
        w,h=np.fromfile(f,'<i4',2)
        xs=np.fromfile(f,'<f4',w)
        zs=np.fromfile(f,'<f4',h)
        surface=np.fromfile(f,'<f4').reshape(h,w)
    def sample(x,z):
        c=int((x-xs[0])/2)
        r=int((z-zs[0])/2)
        return float(surface[r,c])
    return sample

def land_reserves():
    bans=[]
    roads=[]
    for key,r in ROADS.items():
        road=LineString(r["points"])
        verge=(4.8,3.7,2.7,4.5)[r["kind"]]
        bans.append(road.buffer(r["width"]*.5+verge,quad_segs=4))
        if r["kind"]<2:roads.append(road)
    for i,(x,z,u,v) in enumerate(proposal().values()):
        distance=hypot(u-x,v-z)
        C,S=(x-u)/distance,(z-v)/distance
        def back(m,t):
            return x+C*m-S*t,z+S*m+C*t
        # Respect individual fence lines and the long strip of former
        # kitchen garden behind each plot, including its flared headland.
        tail=15.+i%7*1.73
        bans.append(Polygon([back(-distance,-21.),back(5.,-14.),back(tail,-11.),
            back(tail+sin(i*7.)*4.,12.),back(5.,16.),back(-distance,26.)]).buffer(1.4))
    for name,(x,z) in LANDMARKS.items():
        w,d,angle=CIVIC[name]
        bans.append(Point(x,z).buffer(hypot(w,d)+8.6))
    bans.extend([Polygon([(-440,-10),(-505,-15),(-513,-53),(-491,-83),(-482,-56)]),
        Polygon([(332,-54),(296,-73),(258,-102),(310,-144),(369,-126),(348,-68)]),
        Polygon([(-546,-312),(-491,-295),(-453,-190),(-519,-175)]),
        Point(95,-2).buffer(55.),Point(11,173).buffer(30.),Point(406,-287).buffer(36.)])
    # The wide flood meadows at the two oxbows stay unploughed.
    banks=[[],[]]
    for x,z in CREEK:
        for i,side in enumerate((-1.,1.)):
            wide=24.+6.*sin(.036*z+side)+4.*sin(.063*z-1.8*side)
            wide+=14.*np.exp(-((z+96.)/91.)**2)+11.*np.exp(-((z-198.)/72.)**2)
            banks[i].append((x+side*wide,z))
    bans.append(Polygon(banks[0]+banks[1][::-1]))
    return unary_union(bans),unary_union(roads)

def point(p):return [round(float(f),2) for f in p]

def survey(grade_file):
    sample=grade(grade_file)
    excluded,roads=land_reserves()
    fields=[]
    accepted=[]
    for index,(name,seed,crop,azimuth,bow,stakes) in enumerate(BLOCKS):
        outline=Polygon(stakes).buffer(0)
        for old in accepted:
            if outline.distance(old)<4.4:
                outline=outline.difference(old.buffer(4.4))
        reserve=outline.difference(excluded)
        # Remove slivers at junctions. A farm team has to turn its plough
        # at both ends. Vary the pockets of scrub left along old ditches.
        radius=4.2+index%4*1.21
        tilth=reserve.buffer(-radius,quad_segs=4).buffer(radius-.49,quad_segs=4)
        sections=[s for s in get_parts(tilth) if s.area>1110.]
        if not sections: raise ValueError(name+' lacks a usable headland')
        patch=min(sections,key=lambda q:q.distance(Point(seed))-.001*q.area)
        if patch.interiors: raise ValueError('island in '+name)
        patch=patch.simplify(.61)
        # Ground-following hedge bulges. Keep the road verge fixed.
        pts=list(patch.exterior.coords)
        corr=[]
        for a,b in zip(pts,pts[1:]):
            dx,dz=b[0]-a[0],b[1]-a[1]
            length=hypot(dx,dz)
            n=max(1,ceil(length/15.))
            for i in range(n):
                t=i/n
                x,z=a[0]+t*dx,a[1]+t*dz
                lift=sample(x,z)
                err=lift-(1.-t)*sample(*a)-t*sample(*b)
                offset=sin(t*np.pi)*(1.71*sin(.052*x-.061*z+index)+np.clip(err*1.2,-3.,3.))
                offset*=min(1.,excluded.distance(Point(x,z))*.16)
                corr.append((x+dz*offset/length,z-dx*offset/length))
        patch=Polygon(corr).buffer(0).simplify(.34)
        if patch.geom_type!='Polygon' or patch.interiors:raise ValueError(name)
        accepted.append(patch)
        half=patch.centroid
        theta=radians(azimuth)
        C,S=cos(theta),sin(theta)
        coords=np.asarray(patch.exterior.coords)[:-1]
        u,v=(coords-np.array([half.x,half.y])).T
        along=C*u+S*v
        reach=max(abs(along))
        # Derive the plough-line bow from the hand-staked direction and
        # the long slope. Store one continuous offset for each side of the run.
        q=reach*.72
        def h(du,dv=0.):
            return sample(half.x+du*C-dv*S,half.y+du*S+dv*C)
        fall=(h(-q)+h(q))*.5-h(0)
        bend=bow+np.clip(.96*fall,-4.,4.)
        offset=round(float(bend/(reach*reach)),8)
        skew=round(sin(index*1.944)*.028/(reach*reach),10)
        near,gate=nearest_points(roads,patch)
        entry=np.array(gate.coords[0])
        approach=np.array(near.coords[0])
        direction=approach-entry
        if np.linalg.norm(direction)>28.: print("Long access",name,round(np.linalg.norm(direction),1))
        # Generate a fine set of clipped field rulings. A subset also serves
        # as the orchard planting lines and the tracks left in the stubble.
        side=-S*u+C*v-offset*along**2-skew*along**3
        runs=[]
        width=6.61 if crop==FRUIT else (13.4 if crop==OPEN else 16.7)
        src=patch.buffer(-3.6 if crop==FRUIT else -2.66)
        start=(min(side)+max(side))*.5
        for k in range(-ceil(np.ptp(side)/width),ceil(np.ptp(side)/width)+1):
            a=np.linspace(-reach-2.,reach+2.,max(15,ceil(reach*.258)))
            z=start+k*width+offset*a*a+skew*a*a*a
            guide=LineString(np.column_stack([half.x+a*C-z*S,half.y+a*S+z*C]))
            for run in get_parts(src.intersection(guide)):
                if run.length>11.:
                    runs.append([point(pt) for pt in run.simplify(.28).coords])
        fields.append(dict(name=name,crop=crop,origin=point((half.x,half.y)),angle=round(theta,7),
                           curve=offset,turn=skew,outline=[point(f) for f in coords],gate=point(entry),
                           approach=point(approach),runs=runs))
    for i,a in enumerate(accepted):
        if a.intersects(excluded.buffer(-.53)):raise ValueError('reserve collision '+fields[i]["name"])
        if any(a.intersects(b) for b in accepted[i+1:]): raise ValueError('overlap '+fields[i]["name"])
    print(len(accepted),"fields covering",round(sum(f.area for f in accepted)/1.e4,2),'hectares')
    return fields

def vec(pt):return "Vector2("+str(pt[0])+","+str(pt[1])+")"
def line(points):return "["+",".join(map(vec,points))+"]"

def build(fields):
    result=["@tool","extends RefCounted","## Terrain-fitted plots. Generated by tools/verbove/fields.py.",
            "## Local row distance is v - curve * u^2 - turn * u^3.","const PARCELS := ["]
    for f in fields:
        result.append('    {"name":"%s","crop":%s,"origin":%s,"angle":%s,"curve":%s,"turn":%s,'%(
            f["name"],f["crop"],vec(f["origin"]),f["angle"],f["curve"],f["turn"]))
        result.append('        "gate":%s,"approach":%s,'%(vec(f['gate']),vec(f['approach'])))
        result.append('        "outline":'+line(f["outline"])+',')
        result.append('        "runs":[\n'+',\n'.join('            '+line(row) for row in f['runs'])+']},')
    result+=["]",""]
    (ROOT/'scripts/terrain/verbove_fields.gd').write_text('\n'.join(result),encoding='utf8',newline='\n')

if __name__=="__main__":
    if len(sys.argv)<2:raise SystemExit("Supply the index grid from plan.py")
    data=survey(sys.argv[1])
    if '--review' in sys.argv:Path(sys.argv[-1]).write_text(json.dumps(data),encoding='utf8')
    else:build(data)
