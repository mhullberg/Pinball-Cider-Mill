"""Compile the seven-part PCM probe, not arbitrary Vector tables."""
import json
import math
import sys
from pathlib import Path


def validate(table, base):
    if not isinstance(table, dict) or not isinstance(table.get("elements"), list):
        raise ValueError("Expected a table with an elements array")
    elements = table["elements"]
    if len(elements) != len(base["elements"]) or not isinstance(elements[-1], dict):
        raise ValueError("Expected the seven-element reference layout")

    bumper = elements[-1]
    points = bumper.get("score")
    if type(points) is not int or not 1 <= points <= 999:
        raise ValueError("Bumper score must be an integer from 1 to 999")

    position = bumper.get("position")
    if not isinstance(position, list) or len(position) != 2:
        raise ValueError("Bumper position must be a pair of coordinates")
    try:
        # Vector's inspector also writes decimal coordinates as strings.
        x, y = map(float, position)
    except (ValueError, TypeError, OverflowError):
        raise ValueError("Invalid bumper position") from None
    if not (math.isfinite(x) and math.isfinite(y) and 2.5 <= x <= 13.5 and 8 <= y <= 21.5):
        raise ValueError("Bumper position must be finite and inside the supported bounds")

    base["elements"][-1].update(position=position, score=points)
    for key in ("targetTimeRatio", "launchDeadZone"):
        table.pop(key, None)
    # Compare JSON types too, so true cannot replace 1 in a fixed field.
    if json.dumps(table, sort_keys=True) != json.dumps(base, sort_keys=True):
        raise ValueError("Only the reference layout and bumper edits are supported")
    return x, y, points


try:
    t = json.loads(Path(sys.argv[1]).read_text())
    x, y, points = validate(t, json.loads(Path("../Research/probe.json").read_text()))
except ValueError as exc:
    raise SystemExit(f"Invalid table: {exc}") from None

els = {element["id"]: element for element in t["elements"]}
bumper = els["pop"]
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
