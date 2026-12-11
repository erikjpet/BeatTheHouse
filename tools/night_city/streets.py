"""Street centerlines, waterfronts, frontage and reference pins for the city design.
Drawing units cover 1.6 metres in the proposed plan. Coordinates correspond to
the 1200 by 800 fully explored map frame, with north at the top.
"""
from math import ceil, dist
from shapely.geometry import LineString, Point, Polygon, box

W, H = 1200, 800
frame = box(0, 0, W, H)

def curve(points):
    pts = []
    for i in range(len(points) - 1):
        a, b, c, d = (points[max(i-1, 0)], points[i], points[i+1], points[min(i+2, len(points)-1)])
        n = max(3, ceil(dist(b, c) / 8))
        for j in range(n):
            t = j / n
            pts.append(tuple(.5 * ((2*b[k])+(-a[k]+c[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(-a[k]+3*b[k]-3*c[k]+d[k])*t*t*t) for k in range(2)))
    return pts + [points[-1]]

shore = curve([(810,-25),(831,13),(841,51),(841,91),(854,125),(869,146),(889,151),(916,158),(941,169),(965,171),(997,158),(1030,134),(1072,114),(1125,113),(1218,125)])
inlet = curve([(932,820),(946,762),(953,714),(969,679),(990,655),(1010,613),(1035,581),(1076,568),(1134,550),(1215,537)])
river = Polygon(shore+[(1225,-30)]).intersection(frame)
basin = Polygon(inlet+[(1225,828)]).intersection(frame)
land = frame.difference(river.union(basin))
rail = LineString(curve([(-20,711),(120,619),(270,520),(397,451),(546,378),(669,311),(788,247),(872,184),(946,120),(1041,55),(1140,-16)]))

streets = {}
def road(name, kind, points, one=False):
    streets[name] = (kind, LineString(curve(points)), one)
    return name

def on(street, guess):
    line = streets[street][1]
    return tuple(line.interpolate(line.project(Point(guess))).coords[0])

def link(name, kind, start, middle, end, one=False):
    return road(name, kind, [on(*start), *middle, on(*end)], one)

# The original diagonal, the east-west cross streets and the north-south spines.
road('Crown Turnpike','arterial',[ (75,825),(173,731),(270,629),(358,552),(468,478),(588,420),(718,358),(836,302),(973,276),(1097,264),(1220,250)])
road('Marquee Avenue','arterial',[(-20,201),(147,193),(303,188),(485,178),(610,174),(753,161),(811,164),(862,183),(917,198),(971,204),(1028,191),(1100,162),(1218,154)])
road('Exchange Street','east',[(-20,388),(157,381),(289,379),(402,376),(520,374),(647,373),(787,368),(915,365),(1069,363),(1218,359)],True)
road('Arcade Street','west',[(1220,415),(1073,417),(931,420),(792,420),(653,422),(521,427),(409,427),(298,430),(166,431),(-20,437)],True)
road('Foundry Road','collector',[(-20,531),(153,527),(297,519),(488,507),(633,503),(763,499),(919,490),(1038,482),(1218,477)])
road('Bell Street','collector',[(-20,616),(143,607),(265,607),(379,605),(514,603),(636,610),(741,609),(846,595),(925,569),(1016,541),(1220,513)])
road('Alder Street','collector',[(137,-15),(144,111),(149,239),(150,389),(152,523),(160,669),(164,820)])
road('Switch Street','collector',[(308,-18),(299,95),(289,184),(278,294),(279,384),(291,498),(302,613),(313,704),(322,820)])
road('Union Avenue','arterial',[(489,-20),(498,103),(509,199),(513,289),(511,374),(501,471),(494,551),(491,658),(476,820)])
road('Dynamo Avenue','collector',[(714,-20),(706,106),(694,206),(681,309),(677,373),(682,428),(693,515),(704,624),(716,730),(725,820)])
road('Palace Crescent','collector',[on('Marquee Avenue',(946,204)),(937,244),(925,298),(915,360),(925,415),(936,481),(939,518),on('Bell Street',(930,566))])
road('Levee Drive','collector',[on('Bell Street',(1172,517)),(1081,545),(1023,562),(991,603),(965,645),(936,679),(919,737),(905,819)])
# West-side terraces follow the contours; small north-south streets end at collectors.
road('Reservoir Rise','local',[(-18,107),(69,80),(145,77),(215,91),(268,115),on('Switch Street',(295,119))])
road('Gable Terrace','local',[(-15,299),(50,273),(106,250),(161,252),(204,272),(247,282),on('Switch Street',(281,282))])
road('Lantern Lane','local',[(-15,347),(48,329),(102,312),(168,302),(216,311),on('Switch Street',(278,325))])
road('Orchard Walk','local',[(-12,461),(52,475),(104,487),on('Alder Street',(150,478))])
road('Porch Street','local',[(-10,573),(63,565),(133,565),on('Switch Street',(294,562))])
road('Garden Street','local',[(-18,706),(55,696),(102,672),(164,655),(228,663),on('Crown Turnpike',(245,657))])
road('Ash Parade','local',[(-20,752),(65,754),(137,738),on('Crown Turnpike',(173,729))])
road('Birch Lane','local',[(56,-12),(59,78),(73,150),(75,190),(81,251),on('Gable Terrace',(83,262))])
link('Chapel Street','local',('Lantern Lane',(74,320)),[(78,370),(82,420),(80,472),(75,516)],('Porch Street',(76,564)))
link('School Lane','local',('Alder Street',(149,347)),[(184,341),(221,342)],('Switch Street',(280,350)))
link('Mews Lane','local',('Reservoir Rise',(221,96)),[(243,121),(252,151),(248,186),(231,230)],('Gable Terrace',(215,276)))
link('Matchbook Lane','local',('Foundry Road',(240,521)),[(248,544),(263,563),(271,578)],('Bell Street',(276,606)))
link('Larch Way','local',('Bell Street',(82,610)),[(90,634),(94,653)],('Garden Street',(98,673)))
# Northern employment blocks with wide service depth and smaller commercial streets south of Marquee.
road('Depot Road','collector',[on('Switch Street',(300,83)),(398,74),(505,73),(604,77),(708,77),(770,81),(810,102),on('Marquee Avenue',(840,175))])
road('Dyer Street','local',[(398,-15),(397,75),(393,126),(391,185),(387,240),(390,298),on('Exchange Street',(398,376))])
road('Kiln Street','local',[(587,-15),(589,68),(586,116),on('Marquee Avenue',(586,175))])
link('Pump House Lane','local',('Depot Road',(743,78)),[(737,111),(738,137)],('Marquee Avenue',(737,162)))
link('Station Street','collector',('Switch Street',(281,258)),[(390,250),(509,245),(617,237),(698,229),(779,226),(856,226)],('Palace Crescent',(938,231)))
link('Cooper Street','local',('Switch Street',(278,320)),[(390,314),(512,309),(595,300),(682,291),(726,284)],('Crown Turnpike',(842,300)))
link('Signal Street','local',('Marquee Avenue',(600,173)),[(602,212),(608,237),(609,268),(602,300)],('Exchange Street',(595,374)))
link('Clock Street','local',('Station Street',(773,226)),[(770,254),(764,300)],('Crown Turnpike',(755,339)))
# Waterfront roads and the public boardwalk. One foot-only connection serves the Delta Queen and Beach.
link('Customs Street','local',('Marquee Avenue',(839,174)),[(824,203),(835,223),(845,246)],('Crown Turnpike',(838,303)))
road('Quayside Walk','foot',[on('Marquee Avenue',(853,180)),(869,166),(879,159),(901,166),(925,176),(941,182),(953,181),on('Marquee Avenue',(972,203))])
road('Harbor Road','collector',[on('Palace Crescent',(925,304)),(983,327),(1050,323),(1134,297),(1221,295)])
link('Tide Street','local',('Marquee Avenue',(1054,181)),[(1056,225),(1052,270)],('Harbor Road',(1049,324)))
road('Beacon Street','local',[on('Marquee Avenue',(1143,157)),(1140,202),(1147,250),(1149,299),(1145,360),on('Arcade Street',(1149,416))])
link('Box Office Lane','local',('Exchange Street',(1038,364)),[(1041,381),(1040,398)],('Arcade Street',(1041,417)))
link('Stage Street','local',('Arcade Street',(798,420)),[(804,450),(810,476),(807,503),(803,547)],('Bell Street',(800,602)))
link('Valet Drive','local',('Exchange Street',(1096,362)),[(1095,380),(1111,392),(1114,405)],('Arcade Street',(1111,416)))
link('Mill Street','local',('Arcade Street',(376,429)),[(372,457),(365,480)],('Crown Turnpike',(347,561)))
link('Hearth Lane','local',('Crown Turnpike',(422,508)),[(420,535),(419,568)],('Bell Street',(420,604)))
link('Furnace Street','local',('Union Avenue',(494,561)),[(565,558),(635,554),(698,549),(748,542)],('Stage Street',(804,536)))
link('Copper Street','local',('Arcade Street',(604,423)),[(607,463),(609,504),(613,551)],('Bell Street',(619,609)))
link('Court Street','local',('Arcade Street',(862,420)),[(867,454),(866,488),(863,530)],('Bell Street',(864,590)))
link('Hotel Street','local',('Arcade Street',(1006,419)),[(1008,453),(1017,484)],('Bell Street',(1028,539)))
road('Canal Road','collector',[(236,821),(299,750),(379,716),(458,697),(553,687),(637,692),(718,707),(818,719)],False)
link('Reed Street','local',('Bell Street',(362,605)),[(370,642),(383,675)],('Canal Road',(385,715)))
link('Lock Street','local',('Bell Street',(575,606)),[(579,648),(586,686),(594,735),(602,777)],('Dynamo Avenue',(723,790)))
road('Floodgate Road','local',[on('Bell Street',(831,596)),(837,630),(829,674),(818,720),(832,756),(851,784),(871,820)])
link('Ropewalk','local',('Dynamo Avenue',(708,666)),[(749,661),(792,653)],('Floodgate Road',(835,646)))
road('Lower Wharf','local',[on('Union Avenue',(483,760)),(540,753),(599,747),(663,751),(716,760),(777,769),on('Floodgate Road',(838,766))])
road('Bathhouse Path','foot',[on('Levee Drive',(967,642)),(956,624),(952,595),(959,570),on('Bell Street',(961,557))])
link('Market Passage','foot',('Exchange Street',(544,373)),[(546,387),(556,396),(563,409)],('Arcade Street',(568,425)))
link('Viaduct Steps','foot',('Foundry Road',(340,517)),[(342,503),(353,488)],('Mill Street',(366,481)))
link('Willow Path','foot',('Furnace Street',(737,544)),[(746,561),(755,576)],('Bell Street',(758,607)))

# Marker coordinates read from the fully explored original. Home options use
# the game's authored anchors because they do not all appear in that capture.
# id, display name, original x/y, street, address, building shape, neighborhood
venues = [
('alley','Back Alley',270,578,'Matchbook Lane','18 Matchbook Lane','yard','West Ward'),
('store','Corner Store',216,328,'School Lane','22 School Lane','shop','West Ward'),
('apartment','Apartment',156,256,'Gable Terrace','14 Gable Terrace','walkup','West Ward'),
('house','House',132,496,'Orchard Walk','8 Orchard Walk','house','West Ward'),
('motel','Motel',301,225,'Switch Street','86 Switch Street · office','motel','Station Ward'),
('room','Motel Room',252,152,'Mews Lane','84 Mews Lane · rear wing','wing','Station Ward'),
('pawn','Sal’s Pawn Shop',396,336,'Dyer Street','31 Dyer Street','shop','Station Ward'),
('gas','Gas Casino',588,152,'Marquee Avenue','240 Marquee Avenue','gas','Station Ward'),
('jazz','Jazz Club',540,344,'Exchange Street','104 Exchange Street','jazz','The Exchange'),
('bar','Roadside Bar',576,513,'Foundry Road','96 Foundry Road','bar','Foundry Ward'),
('lounge','Kitty Cat Lounge',828,360,'Exchange Street','218 Exchange Street','club','The Exchange'),
('punch','The Punchline',731,648,'Ropewalk','17 Ropewalk','punch','Foundry Ward'),
('queen','Delta Queen',876,168,'Quayside Walk','Pier 4 · Quayside Walk','boat','North Quay'),
('beach','The Beach',930,181,'Quayside Walk','6 Quayside Walk · beach gate','beach','North Quay'),
('grand','Grand Casino',1068,409,'Arcade Street','301 Arcade Street','grand','Palace Ward'),
]
