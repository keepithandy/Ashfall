"""Render the profile survey; this is not an assembled-scene collision map."""
import csv
import json
from pathlib import Path
from xml.sax.saxutils import escape

root = Path(__file__).resolve().parents[1]
out = root / 'docs/production'
survey = json.loads((out / 'af04_profile_survey.json').read_text(encoding='utf-8'))
world = json.loads((out / 'af04_world_survey.json').read_text(encoding='utf-8'))
walk = json.loads((out / 'af04_walk_survey.json').read_text(encoding='utf-8'))
assert len(walk) == 98 and len({(w['route'], w['direction']) for w in walk}) == 98
walks = {(w['route'],w['direction']):w for w in walk}
registry = json.loads((root / 'docs/masterplan/mp04_plot_candidate.json').read_text(encoding='utf-8'))
lots = {p['id']: p for p in registry['lots']}
assert len(survey['plots']) == len(lots) == 30
assert {p['id'] for p in survey['plots']} == set(lots)
svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="-240 -380 480 760">',
       '<rect x="-240" y="-380" width="480" height="760" fill="#f5f2e8"/>',
       '<text x="-230" y="-365" font-size="6">AF04 terrain-profile survey · metres · x east / z south</text>']
for name, points in survey['routes'].items():
    color = '#397da3' if name.startswith('creek') else '#303030' if name == 'main_road' else '#ad6b32'
    coords = ' '.join(f'{p[0]:.2f},{p[1]:.2f}' for p in points)
    svg.append(f'<polyline points="{coords}" fill="none" stroke="{color}" stroke-width="1.4"><title>{escape(name)}</title></polyline>')
bridge_a = survey['routes']['creek_trail'][-1]
bridge_b = survey['routes']['creek_overlook'][0]
svg.append(f'<line x1="{bridge_a[0]}" y1="{bridge_a[1]}" x2="{bridge_b[0]}" y2="{bridge_b[1]}" stroke="#8b5c33" stroke-width="2"><title>footbridge</title></line>')
for p in survey['plots']:
    x,z = p['center']; hx,hz = p['half']
    svg.append(f'<rect x="{x-hx}" y="{z-hz}" width="{2*hx}" height="{2*hz}" fill="none" stroke="#536ab2" stroke-width="0.8"/><text x="{x+hx}" y="{z}" font-size="4">{escape(p["id"])}</text>')
x,z=survey['police_station']
svg.append(f'<circle cx="{x}" cy="{z}" r="3" fill="#b12e2e"/><text x="{x+4}" y="{z}" font-size="5">Police</text>')
for site in world['sites']:
    if 'position' in site:
        x,_,z=site['position']
        svg.append(f'<circle cx="{x}" cy="{z}" r="2" fill="#9628a0"/><text x="{x+3}" y="{z-2}" font-size="3">{escape(site["id"])}</text>')
for pole in world.get('utility_poles', []):
    x,_,z=pole['position']
    svg.append(f'<circle cx="{x}" cy="{z}" r="1.5" fill="#e28c00"><title>{escape(pole["path"])}</title></circle>')
for name, route in world['routes'].items():
    for hit in route['blockers']:
        x,z=hit['at']
        svg.append(f'<circle cx="{x}" cy="{z}" r="2" fill="#db4500"><title>{escape(name)}: {escape(", ".join(hit["colliders"]))}</title></circle>')
for run in walk:
    if run['status'] != 'reached' and 'position' in run:
        x,_,z=run['position']
        svg.append(f'<path d="M{x-2},{z-2} l4,4 m0,-4 l-4,4" stroke="#d00000" stroke-width="1"><title>{escape(run["route"])} direction {run["direction"]}: {escape(run["status"])}</title></path>')
svg += ['<text x="-230" y="355" font-size="5">Black: main road · brown: profile routes · blue: creek / plots · red: police</text>',
        '<text x="-230" y="363" font-size="5">Purple: cases · gold: poles · orange: contact · red cross: walk failure.</text>',
        '<path d="M-220 370h50 M-220 368v4 M-170 368v4" stroke="#222"/><text x="-205" y="376" font-size="4">50 m</text></svg>']
(out / 'af04_source_plan.svg').write_text('\n'.join(svg),encoding='utf-8')
fields=['id','center_x_m','center_z_m','frontage_route','approach_length_m','center_height_m','approach_grade_pct','max_half_meter_grade_pct','recorded_access_length_m','recorded_access_peak_grade_pct','recorded_access_peak_3m_grade_pct','collision_samples','collision_hits','access_samples','access_hits','max_road_drain_mask','nearest_runoff_vertex_m','nearest_pole_m','nearest_pole','walk_forward','walk_reverse','access_status']
world_plots={p['id']:p for p in world['plots']}
with (out / 'af04_plot_ledger.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=fields); w.writeheader()
    for p in survey['plots']:
        row={k:p[k] for k in fields if k in p}
        wp=world_plots[p['id']]
        row.update(center_x_m=p['center'][0],center_z_m=p['center'][1],frontage_route=lots[p['id']]['frontage_route'],collision_samples=wp['samples'],collision_hits=len(wp['blockers']),access_samples=wp['access_samples'],access_hits=len(wp['access_blockers']),max_road_drain_mask=wp['max_drain_mask'],nearest_runoff_vertex_m=wp['nearest_runoff_vertex_m'],nearest_pole_m=wp['nearest_pole_m'],nearest_pole=wp['nearest_pole'],walk_forward=walks[('plot_'+p['id'],1)]['status'],walk_reverse=walks[('plot_'+p['id'],-1)]['status'],access_status='candidate')
        w.writerow(row)
with (out / 'af04_route_ledger.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['route','samples','collision_hits','hit_details','walk_forward','forward_seconds','walk_reverse','reverse_seconds'])
    for name, route in sorted(world['routes'].items()):
        details='; '.join(f"{hit['at']}: {', '.join(hit['colliders'])}" for hit in route['blockers'])
        forward=walks[(name,1)]; reverse=walks[(name,-1)]
        w.writerow([name,route['samples'],len(route['blockers']),details,forward['status'],round(forward.get('ticks',0)/60,2),reverse['status'],round(reverse.get('ticks',0)/60,2)])
