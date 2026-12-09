"""Consolidate the original street survey into the playable city's street blocks."""
from collections import defaultdict
from pathlib import Path
import sys

from shapely import STRtree
from shapely.geometry import LineString
from shapely.ops import nearest_points, polygonize, substring, unary_union

# The design atlas owns the exact curves, shoreline and railway alignments.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import streets as atlas

# Limits are the cross streets at either end, in the authored direction.
# An empty pair retains the complete surveyed alignment.
STREET_LIMITS = {
    'Crown Turnpike': (), 'Marquee Avenue': (),
    'Exchange Street': ('Alder Street', 'Palace Crescent'),
    'Arcade Street': ('Palace Crescent', 'Alder Street'),
    'Alder Street': ('Reservoir Rise', 'Garden Street'),
    'Switch Street': ('Depot Road', 'Canal Road'), 'Union Avenue': (), 'Dynamo Avenue': (),
    'Foundry Road': ('Alder Street', 'Palace Crescent'), 'Bell Street': ('Alder Street', 'Levee Drive'),
    'Reservoir Rise': (), 'Gable Terrace': (), 'Lantern Lane': (), 'Garden Street': (),
    'Matchbook Lane': (), 'Depot Road': (), 'Station Street': ('Switch Street', 'Dynamo Avenue'),
    'Customs Street': (), 'Quayside Walk': (), 'Harbor Road': (), 'Tide Street': (),
    'Palace Crescent': (), 'Levee Drive': (),
    'Canal Road': (), 'Floodgate Road': (), 'Ropewalk': (), 'Market Passage': (), 'Bathhouse Path': (),
}

def alignments():
    lines = {}
    for name, limits in STREET_LIMITS.items():
        road = atlas.streets[name][1].intersection(atlas.land)
        if limits:
            distances = []
            for other in limits:
                # Some terminals are surveyed to sub-millimetre precision.
                pt = nearest_points(road, atlas.streets[other][1])[0]
                distances.append(road.project(pt))
            road = substring(road, *distances)
        lines[name] = road
    return lines

def street_edges(base, lines):
    # Rejoin road geometry at retired intersections. The travel graph, rendered
    # pavement and moving traffic all use these same surviving junctions.
    by_name = defaultdict(list)
    incident = defaultdict(set)
    for edge in base['edges']:
        name = edge['name']
        if name not in lines:
            continue
        middle = LineString(edge['p']).interpolate(.5, normalized=True)
        if lines[name].distance(middle) > .015:
            continue
        by_name[name].append(edge)
        for node in (edge['a'], edge['b']):
            incident[node].add(name)
    joined = []
    for edges in by_name.values():
        run = None
        for edge in edges:
            if run and run['b'] == edge['a'] and len(incident[edge['a']]) == 1:
                run['b'] = edge['b']
                run['p'].extend(edge['p'][1:])
                run['m'] += edge['m']
            else:
                run = dict(edge, p=edge['p'][:])
                joined.append(run)
    return joined

def parcels(data, lines, transform, width):
    # Node the historic survey first so trimmed roads terminate on precisely
    # the same vertex as the cross street used for route selection.
    cuts = unary_union([atlas.land.boundary, atlas.rail.intersection(atlas.land),
                        *(atlas.streets[name][1].intersection(atlas.land) for name in lines)])
    retained = unary_union([atlas.land.boundary, atlas.rail.intersection(atlas.land), *lines.values()])
    segments = [g for g in cuts.geoms if retained.distance(g.interpolate(.5, normalized=True)) < 1e-7]
    faces = [transform(g) for g in polygonize(segments)
             if g.area > 28 and atlas.land.covers(g.representative_point())]
    data['blocks'] = [(g, i) for i,g in enumerate(faces)]

    corridors = {name: transform(line) for name,line in lines.items()}
    streets = [line.buffer(width[atlas.streets[name][0]]) for name,line in corridors.items()]
    setbacks = unary_union(streets + [data['rail'][0][0].buffer(3.5)] +
                           [g for g,_,kind in data['water_landscape'] if kind in ('sand','landscape')])
    old = data['land_use']
    original = STRtree([g for g,*_ in old])
    civic = unary_union([g for g,_,name in old if name])
    lots = []
    def polygons(g):
        if g.geom_type == 'Polygon':
            if g.area > 18:
                yield g
        elif hasattr(g, 'geoms'):
            for part in g.geoms:
                yield from polygons(part)
    for face in faces:
        yard = face.difference(setbacks)
        # Preserve named schools, gardens and works inside a joined street
        # block. Ordinary parcels gain the land vacated by the former streets.
        for i in sorted(original.query(yard, predicate='intersects')):
            shape, use, name = old[i]
            if name:
                lots.extend((g,use,name) for g in polygons(yard.intersection(shape)))
        for g in polygons(yard.difference(civic)):
            areas = defaultdict(float)
            for i in original.query(g, predicate='intersects'):
                shape, use, name = old[i]
                if not name:
                    areas[use] += g.intersection(shape).area
            lots.append((g,max(areas,key=areas.get) if areas else 'mixed',''))
    data['land_use'] = sorted(lots, key=lambda row: (round(row[0].centroid.y,3),round(row[0].centroid.x,3)))
    # When two trimmed streets end against each other the road simply turns.
    # Keep a signal only where traffic still has at least three approaches.
    def approaches(pt, road):
        if road.distance(pt) > .025:
            return 0
        d = road.project(pt)
        return int(d > .025) + int(road.length - d > .025)
    data['signals'] = [(pt,a,b) for pt,a,b in data['signals'] if a in corridors and b in corridors
                       and approaches(pt,corridors[a]) and approaches(pt,corridors[b])
                       and sum(approaches(pt,road) for name,road in corridors.items()
                               if atlas.streets[name][0] != 'foot') >= 3]
