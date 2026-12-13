"""Compile the seven-part PCM probe, not arbitrary Vector tables."""
import json,sys,math
from pathlib import Path
t=json.loads(Path(sys.argv[1]).read_text())
base=json.loads(Path('../Research/probe.json').read_text())
els={x['id']:x for x in t['elements']}
bumper=els['pop']
x,y=map(float,bumper['position'])
points=int(bumper['score'])
assert 2.5<=x<=13.5 and 8<=y<=21.5 and 0<points<=999
base['elements'][-1].update(position=bumper['position'],score=points)
for key in ['targetTimeRatio','launchDeadZone']:
    t.pop(key,None)
assert t==base,'Only the reference table and bumper edits are supported'
lines=[]
def define(key,n):
    lines.append('#define '+key+' '+(str(float(n))+'f'))
for k,v in dict(BX=x,BY=y,BR=bumper['radius'],KICK=bumper['kick'],R=t['ballradius'],G=t['gravity'],
    LX=t['launchPosition'][0],LY=t['launchPosition'][1],VX=t['launchVelocity'][0],VY=t['launchVelocity'][1],
    WEST=els['west']['position'][0],EAST=els['east']['position'][0],TOP=els['top']['position'][1],DRAIN=els['drain']['position'][1]).items(): define(k,v)
lines.append('#define POINTS '+str(points))
for key in ('left','right'):
    el=els[key]
    lines.append('static const float '+key+'[][4]={')
    for i in range(54):
        a=math.radians(el['minangle']+i)
        lines.append('{%f,%f,%f,%f},'%(*el['position'],el['length']*math.cos(a),abs(el['length'])*math.sin(a)))
    lines.append('};')
Path('build/table.h').write_text('\n'.join(lines))
