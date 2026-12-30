"""Survey of Verbove. Units are metres (world X east, Z south).

Run with Python 3 from the project root. No editor plugin or external GIS
required. The terrain survey, level, road mesh, directions, map and footsteps
all use the generated constants. Knots are interpolated, never smoothed away.
"""
from pathlib import Path
from math import hypot, sin, cos, atan2, dist, pi, ceil
import json
ROOT = Path(__file__).resolve().parents[2]
ROADS = {}
def pt(a,b,t):
    return (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t)
def curve(points):
    # Cubic Hermite with unit tangents. Limit control lengths beside short
    # segments at a fork to keep a junction precisely on both streets.
    q=[points[0]]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        start,end=points[max(0,i-1)],points[min(i+2,len(points)-1)]
        size=dist(a,b)
        n=max(1,ceil(size/7.5))
        if i>0 or i+2<len(points):
            n=max(n,3)
        u=pt(a,b,0)
        l=min(size,dist(a,start) if i else size)*.33
        r=min(size,dist(b,end) if i+2<len(points) else size)*.33
        m=(a[0]+l*(b[0]-start[0])/dist(b,start),a[1]+l*(b[1]-start[1])/dist(b,start))
        k=(b[0]-r*(end[0]-a[0])/dist(end,a),b[1]-r*(end[1]-a[1])/dist(end,a))
        for j in range(1,n):
            t=j/n
            p=pt(m,k,t)
            q.append(pt(pt(pt(a,m,t),p,t),pt(p,pt(k,b,t),t),t))
        q.append(b)
    return q
def road(name,kind,width,points,smooth=True):
    pts=curve(points) if smooth else points
    assert name not in ROADS
    ROADS[name]=dict(kind=kind,width=width,points=[tuple(round(x,4) for x in p) for p in pts])
def at_on(name,guess):
    best=None
    p=ROADS[name]['points']
    for a,b in zip(p,p[1:]):
        dx,dz=b[0]-a[0],b[1]-a[1]
        f=((guess[0]-a[0])*dx+(guess[1]-a[1])*dz)/(dx*dx+dz*dz)
        q=pt(a,b,max(0,min(f,1)))
        v=(dist(q,guess),q,(dx,dz))
        if best is None or v[0]<best[0]:best=v
    return best
def on(name,x,z):return at_on(name,(x,z))[1]
# Verbove grew on the high bank. The old road bends round the church close,
# while the district bus takes the longer eastward sweep by the orchards.
# The river is an independent survey so moving the houses cannot move its bed.
CREEK=curve([(-174,-750),(-182,-679),(-233,-566),(-207,-492),(-258,-406),
             (-228,-357),(-184,-321),(-184,-306),(-184,-290),(-167,-238),
             (-140,-168),(-140,-144),(-140,-118),(-156,-72),(-126,-13),
             (-94,27),(-94,42),(-94,58),(-82,91),(-89,132),(-89,146),
             (-89,162),(-79,206),(-57,263),(-57,282),(-57,304),
             (-76,344),(-119,410),(-119,425),(-119,440),(-97,505),
             (-100,615),(-20,750)])
def stage(z):return round(.0045*z-.65,4)
# x, z, half-span, outside deck width, cross section, rise over the water.
BRIDGES={
 'HorseBridge':(-184,-306,12,4.9,1,1.68),
 'MillBridge':(-140,-144,15,7.8,0,2.13),
 'WillowBridge':(-94,42,13,5.4,1,1.74),
 'BellBridge':(-89,146,11,2.25,2,1.42),
 'DairyBridge':(-57,282,15,7.1,0,1.98),
 'HayBridge':(-119,425,12,4.45,1,1.61)}
def bridge(name):
    a,b,l,*_=BRIDGES[name]
    return [(a-l-6,b),(a-l,b),(a,b),(a+l,b),(a+l+6,b)]
# Deliberately stagger the junctions. Even the shortest link below has an
# actual endpoint shared with its through road. No four-way at the centre.
MILL=(-319,-166);TOLL=(-226,-132);KILN=(-37,-176);FORK=(57,-156)
BELLS=(85,-70);ELM=(68,-37);GREEN=(57,-12);STOP=(75,33)
MARKET=(114,36);YARD=(147,-16);EAST=(205,-22);HILL=(307,24)
BEND=(450,139);QUARRY=(225,-283);WELL=(153,-202)
PIER=(3,220);STATION=(-1,181);RAMP=(15,137);TAN=(42,74)
DAIRY=(-210,352);REEDS=(-121,293);RIDGE=(200,206);SILOS=(330,260)
WHEEL=(-373,-225);MALT=(-290,-87);POPLAR=(-219,7);DITCH=(-198,70)
GATE=(-52,41);POST=(-2,29);BANK=(-56,-44);HEATH=(-87,-103)
road('ChumakWay',0,6.1,[(-700,-402),(-603,-385),(-531,-333),(-462,-307),WHEEL,MILL,
 (-279,-140),TOLL,*bridge('MillBridge'),(-95,-150),KILN,(8,-174),FORK,
 (80,-123),BELLS,ELM,GREEN,(60,10),STOP,MARKET,(156,20),EAST,(249,-18),HILL,
 (368,64),BEND,(528,191),(604,275),(700,344)])
road('QuarryRoad',0,5.55,[FORK,(98,-178),WELL,(192,-240),QUARRY,(257,-366),
 (341,-480),(372,-565),(445,-641),(485,-750)])
road('DairyRoad',0,5.65,[(-418,750),(-407,637),(-333,561),(-289,465),DAIRY,
 (-170,314),REEDS,*bridge('DairyBridge'),(-10,267),PIER,(0,201),STATION,
 (-1,164),RAMP,(36,112),TAN,(57,49),STOP])
road('BellLane',1,4.55,[ELM,(100,-53),(133,-48),YARD,(144,7),(133,20),MARKET])
road('ChurchWalk',2,2.0,[GREEN,(78,-17),(91,-22)])
road('MarketPassage',2,1.72,[(60,10),(77,5),(99,4),(121,2),(144,7)])
road('CemeteryLane',1,3.8,[BELLS,(113,-84),(156,-87),(182,-69),EAST])
road('ApiaryLane',1,3.45,[(133,-48),(148,-64),(156,-87)])
road('WillowStreet',1,4.6,[POPLAR,(-182,18),(-145,41),*bridge('WillowBridge'),GATE,POST,(31,2),GREEN])
road('LimeLane',1,4.05,[KILN,(-61,-136),HEATH,(-91,-70),BANK,(-40,-10),POST])
road('PottersLane',1,4.0,[HEATH,(-47,-93),(-17,-102),(37,-94),BELLS])
road('KilnLane',1,3.8,[(8,-174),(-4,-150),(-17,-102)])
road('UpperWell',1,3.35,[(80,-123),(48,-127),(27,-138),(-4,-150)])
road('LindenRow',1,3.7,[BANK,(-17,-55),(14,-54),ELM])
road('SchoolLane',1,3.65,[(37,-94),(24,-73),(14,-54),(16,-28),(31,2)])
road('RiverSteps',2,1.45,[(-91,-70),(-119,-53),(-111,-22),(-80,4),GATE])
road('LowerBank',1,3.65,[GATE,(-42,72),(-49,117),(-47,145),(-31,175),(-22,211),PIER])
road('AlderStreet',1,4.05,[POST,(4,62),(16,83),TAN])
road('WashLane',1,3.45,[(-42,72),(-16,88),(16,83)])
road('WellPath',2,1.54,[(-49,117),(-14,129),RAMP])
road('StationYard',1,3.55,[RAMP,(48,141),(65,166),(63,201),(34,225),PIER])
road('OrchardRoad',1,4.85,[MARKET,(115,77),(147,122),RIDGE,(268,246),SILOS,
 (425,232),BEND])
road('PlumLane',1,4.05,[(36,112),(82,115),(115,77)])
road('SmithyCut',2,1.45,[(48,141),(73,133),(82,115)])
road('CooperStreet',1,3.95,[(63,201),(109,218),(169,222),RIDGE])
road('EastYards',1,3.75,[(156,20),(195,45),(219,90),(204,136),(147,122)])
road('GardenCut',2,1.5,[(115,77),(167,80),(195,45)])
road('GranaryStreet',1,4.38,[HILL,(286,71),(285,121),(319,182),SILOS])
road('ThresherLane',1,3.9,[(219,90),(252,92),(285,121)])
road('FlaxLane',1,3.55,[(204,136),(245,166),(319,182)])
road('SaltTrack',1,3.95,[SILOS,(361,351),(444,442),(545,500),(614,603),(700,640)])
road('ChalkRoad',1,4.1,[WELL,(175,-143),(216,-125),(297,-129),(347,-91),(362,-32),HILL])
road('BeechLane',1,3.68,[(156,-87),(185,-115),(216,-125)])
road('FerryTrack',1,3.2,[(347,-91),(436,-88),(506,-46),(548,45),(528,191)])
road('LimePits',1,3.8,[QUARRY,(280,-277),(327,-216),(297,-129)])
road('QuarrySpur',1,3.4,[(327,-216),(383,-242),(409,-290)])
road('RidgeWay',1,4.16,[(-69,-750),(-41,-611),(-78,-518),(-54,-434),(9,-369),
 (27,-314),(9,-259),(-25,-212),KILN])
road('HorseLane',1,3.85,[WHEEL,(-310,-245),(-242,-298),*bridge('HorseBridge'),(-99,-322),(27,-314)])
road('HopStreet',1,3.93,[(9,-259),(78,-228),(110,-211),WELL])
road('GoosePath',2,1.38,[(78,-228),(94,-202),(98,-178)])
road('KilnTrack',1,3.35,[(-99,-322),(-113,-279),(-92,-211),(-95,-150)])
road('ElmRoad',1,3.75,[(9,-369),(75,-412),(155,-421),(257,-366)])
road('RuinsPath',2,1.45,[(155,-421),(137,-360),(149,-287),(110,-211)])
road('MillStreet',1,4.64,[MILL,(-328,-130),MALT,(-263,-38),POPLAR,DITCH,
 (-233,134),(-253,223),(-243,289),DAIRY])
road('BakeryLane',1,4.0,[TOLL,(-217,-91),(-248,-72),MALT])
road('LockLane',1,3.6,[(-217,-91),(-202,-59),(-182,18)])
road('WeirPath',2,1.7,[(-202,-59),(-186,-99),(-161,-144)])
road('ForgeRow',1,3.95,[(-462,-307),(-470,-225),(-426,-172),(-366,-147),(-328,-130)])
road('RyeLane',1,3.5,[(-426,-172),(-416,-78),(-380,-45),(-263,-38)])
road('WagonRoad',1,4.03,[(-700,99),(-572,87),(-482,26),(-380,-45)])
road('MeadowLane',1,3.73,[(-482,26),(-432,102),(-363,153),(-295,158),(-233,134)])
road('FerryLane',1,3.9,[DITCH,(-147,86),(-135,139),(-158,215),REEDS])
road('BellPath',2,1.78,[(-135,139),*bridge('BellBridge'),(-47,145)])
road('WillowBank',2,1.51,[(-145,41),(-135,61),(-147,86)])
road('OxBow',1,3.48,[(-253,223),(-217,204),(-158,215)])
road('DairyLane',1,4.2,[(-363,153),(-372,257),(-309,320),DAIRY])
road('ThreshingTrack',1,3.8,[(-289,465),(-209,438),(-165,425),*bridge('HayBridge'),
 (-52,421),(37,388),(100,326),(109,218)])
road('PoplarLane',1,3.9,[(-10,267),(9,300),(57,316),(100,326)])
road('BarleyRoad',1,4.03,[(37,388),(104,418),(188,389),(256,350),(361,351)])
road('PearLane',1,3.65,[RIDGE,(180,255),(213,299),(256,350)])
road('BirchTrack',1,3.73,[(104,418),(94,508),(124,584),(106,665),(132,750)])
road('HayLane',1,3.5,[(-52,421),(-6,461),(22,527),(94,508)])
road('MarshSteps',2,1.4,[(-170,314),(-154,368),(-165,425)])
road('OldSledWay',2,1.48,[(-372,257),(-425,329),(-438,395),(-405,459),(-333,561)])
road('OakCut',2,1.4,[(-54,-434),(-136,-457),(-166,-407),(-136,-361),(-99,-322)])
road('PaddockPath',2,1.45,[(425,232),(481,277),(555,274),(604,275)])
road('ThreshersPath',2,1.6,[(268,246),(255,218),(245,166)])
# Places are horizontal centres. Public approaches, pad widths and rotations
# are compiled into the survey, and shared with the street painter.
LANDMARKS={'Church':(102,-22),'Market':(109,18),'Mill co-op':(-305,-125),
 'Militia':(12,181),'Depot':(309,212),'Repair':(63,91),'Substation':(-7,-192),
 'Machinery':(338,208),'Tower':(249,-260),'Winnowing barn':(-365,-180),'Dairy':(-206,317)}
# Nominal half-widths, depth and entrance direction in degrees from south.
CIVIC={'Church':(7.2,11,-90),'Market':(8.7,5.9,0),'Mill co-op':(7.6,5.1,-90),
 'Militia':(8.4,7.9,-90),'Depot':(11,8,90),'Repair':(7,6.7,-90),'Substation':(5.5,5,0),
 'Machinery':(9,7,-90),'Tower':(5,5,-90),'Winnowing barn':(11,7,90),'Dairy':(12,6,90)}
# All sixty addresses belong to this village. The shared building kit provides
# measured floor plans but no previous terrain coordinates or road alignments.
LOTS=[
('V01','ChumakWay',80,-106,-1,14.8,'C04','Behind the lace curtain'),
('V02','BellLane',112,-53,-1,14.1,'N03','The candlemaker'),
('V03','CemeteryLane',127,-84,-1,16.4,'C06','Three sisters'),
('V04','CemeteryLane',175,-76,1,14.9,'N07','Bees in the eaves'),
('V05','ChumakWay',61.13,-23.34,1,15.6,'N05','Feast of the bell'),
('V06','LindenRow',36,-48,-1,15.1,'C02','Mulberry chalk'),
('V07','SchoolLane',17,-29,1,13.9,'N08','A blackboard in the hall'),
('V08','SchoolLane',21,-68,1,14.3,'C03','White lilacs'),
('V09','PottersLane',-33,-99,1,15.2,'E01','Crushed earthenware'),
('V10','PottersLane',52,-89,-1,13.9,'S01','Eight small bowls'),
('V11','ChumakWay',62.72,-151.2,1,14.7,'W02','A bus ticket'),
('V12','WillowStreet',13,17,1,15.4,'C08','Bank of violets'),
('B01','LindenRow',-31,-51,1,14.7,'N01','The missing rake'),
('B02','LimeLane',-59,-46,1,15.8,'W03','Light through the rafters'),
('B03','LimeLane',-55,-146,-1,15.8,'N07','Lime and mortar'),
('B04','ChumakWay',-80.35,-157.04,1,15.2,'C04','The tiled landing'),
('B05','WillowStreet',-31,36,-1,14.2,'C06','Cuttings under glass'),
('B06','LowerBank',-46,59,1,14.6,'N02','Low water'),
('B07','WashLane',-23.74,84.93,-1,15.7,'S02','Soap and poppy seed'),
('B08','LowerBank',-46,107,-1,14.9,'C03','The seamstress'),
('B09','LowerBank',-37,164,1,14.5,'W01','Water in the woodpile'),
('B10','AlderStreet',16.47,83.0,1,14,'N06','The blue trunk'),
('P01','StationYard',52.01,143.97,1,14,'W02','Workmen at noon'),
('P02','StationYard',65,173,-1,15.2,'N08','Marigold shadows'),
('P03','StationYard',62,201,1,16.2,'C04','Poplars at the stair'),
('P04','DairyRoad',0,233,-1,15.2,'N03','The district nurse'),
('P05','CooperStreet',94,215,1,15.3,'C08','A little handcart'),
('P06','DairyRoad',11.62,141.95,1,17.5,'S01','Constable’s wife'),
('M01','ChumakWay',-356.25,-207.19,-1,16.5,'W01','First frost'),
('M02','ForgeRow',-390,-153,1,15.6,'N06','Old nails'),
('M03','MillStreet',-311,-101,1,14.4,'C02','A hand mill'),
('M04','BakeryLane',-253,-75,1,16.3,'N02','The copper trim'),
('M05','ChumakWay',-255,-133,-1,14.8,'C04','A flour sack'),
('M06','BakeryLane',-217,-103,-1,16.2,'N05','Pies for the ferry'),
('M07','LockLane',-197,-36,1,14.5,'S02','Jam for the winter'),
('M08','MillStreet',-246,-15,1,15.4,'E01','Nettles at the door'),
('M09','WillowStreet',-164,32,1,15.6,'W02','Before the flood'),
('M10','MillStreet',-211,43,1,17.5,'N01','Blue window'),
('K01','QuarryRoad',118,-183,1,15.2,'S01','Plaster dust'),
('K02','HopStreet',57,-235,1,17.5,'C08','Wild hops'),
('K03','QuarryRoad',182,-227,-1,15.8,'N06','Purple stone'),
('K04','QuarryRoad',209,-262,1,15.6,'N03','Last shift'),
('K05','LimePits',300,-260,-1,17.7,'W03','Ash in the clock'),
('K06','RidgeWay',7,-256,1,17.1,'C03','Clover on the ridge'),
('K07','RidgeWay',-8,-382,-1,19.5,'C04','Orphaned orchard'),
('R01','ChumakWay',171,5,1,14.3,'N07','The cobbler'),
('R02','EastYards',205,63,-1,16.5,'C02','Seeds in their envelopes'),
('R03','OrchardRoad',116,58,1,15.2,'W01','Birthday in the garden'),
('R04','OrchardRoad',133.92,104.63,-1,15.7,'S02','Rose hip tea'),
('R05','PlumLane',84,113,1,14.3,'N01','Split plum'),
('R06','ChalkRoad',259,-127,1,16.4,'E01','Birch in the kitchen'),
('R07','ChumakWay',263,-10,-1,14.2,'C08','Night train'),
('R08','GranaryStreet',286,82,1,16.5,'N05','A ladder and a rope'),
('R09','ChumakWay',394,87,1,16.7,'N08','Split brick'),
('R10','FerryTrack',511,-34,-1,19.5,'W02','East gate'),
('D01','FerryLane',-153,104,-1,14.4,'C06','Far bank'),
('D02','FerryLane',-146,184,1,15.8,'N02','Tin bathtub'),
('D03','DairyRoad',-159,310,-1,14.9,'S01','Milk pail'),
('D04','DairyRoad',-244,396,1,18.6,'N07','Hanging baskets'),
('D05','ThreshingTrack',42,381,-1,16.3,'W03','The vanished roof')]
assert len(LOTS)==len({row[0] for row in LOTS})==60
def proposal():
    result={}
    for id,name,x,z,s,d,donor,title in LOTS:
        _,q,(dx,dz)=at_on(name,(x,z))
        length=hypot(dx,dz)
        f=(s*dz/length,-s*dx/length)
        pos=(q[0]-d*f[0],q[1]-d*f[1])
        result[id]=[*pos,*q]
    return result
if __name__=='__main__':
    import sys
    output=dict(roads=ROADS,sites=proposal(),landmarks=LANDMARKS,creek=CREEK,bridges=BRIDGES,civic=CIVIC,upper=[i[0] for i in LOTS if i[6]=="C04"])
    if '--review' in sys.argv:
        Path(sys.argv[-1]).write_text(json.dumps(output))
    else:
        from compile_plan import build
        build(output,LOTS,ROOT)
