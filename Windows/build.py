from pathlib import Path
from base64 import b64encode
root=Path(__file__).parent
out=root/'.build'
out.mkdir(exist_ok=True)
source=(root/'index.html').read_text(encoding='utf-8')
code='\n'.join((root/(name+'.js')).read_text(encoding='utf-8') for name in ['game','studio','screen','player','editing'])
(out/'GrandHarvest.html').write_text(source.replace('ARTWORK',b64encode((root/'cabinet.png').read_bytes()).decode()).replace('GAME_CODE',code),encoding='utf-8')
