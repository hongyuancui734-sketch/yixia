#!/usr/bin/env python3
"""Runtime-only Ark check. Never prints credentials, prompts or response bodies."""
import base64, io, json, os, pathlib, urllib.request, urllib.error
from PIL import Image, ImageDraw
path = pathlib.Path(os.environ.get('ARK_ENV_FILE', '/workspace/.secrets/ark.env'))
if not path.exists():
    print('Ark smoke: SKIPPED (runtime credentials not present)')
    raise SystemExit(0)
values = {}
for line in path.read_text().splitlines():
    line = line.strip().removeprefix('export ')
    if line and not line.startswith('#') and '=' in line:
        name, value = line.split('=', 1)
        values[name.strip()] = value.strip().strip('\"\'')
key = next((values[n] for n in ['ARK_API_KEY', 'ARK_KEY', 'VOLCENGINE_API_KEY', 'OPENAI_API_KEY', 'API_KEY'] if values.get(n)), None)
if not key:
    print('Ark smoke: SKIPPED (expected runtime key variable absent)')
    raise SystemExit(0)
url = values.get('ARK_BASE_URL', 'https://ark.cn-beijing.volces.com/api/plan/v3').rstrip('/') + '/chat/completions'
model = values.get('ARK_MODEL', 'doubao-seed-2-1-pro-260915')
for mode in ['text', 'image']:
    content = 'This is a FICTIONAL integration test. Reply only OK.'
    if mode == 'image':
        pic = Image.new('RGB', (600, 280), '#ffffff')
        ImageDraw.Draw(pic).text((24, 40), 'FICTIONAL TEST CARD\nNAME: TEST PERSON\nID: DEMO-1234\nNOT A REAL DOCUMENT', fill='#111111', font_size=26)
        buffer = io.BytesIO(); pic.save(buffer, format='PNG')
        content = [{'type':'text','text':'This is a fictional test image. Read the ID text only.'},
          {'type':'image_url','image_url':{'url':'data:image/png;base64,'+base64.b64encode(buffer.getvalue()).decode()}}]
    data = json.dumps({'model':model,'max_tokens':256,'messages':[{'role':'user','content':content}]}).encode()
    try:
        req=urllib.request.Request(url, data=data, headers={'Authorization':'Bearer '+key,'Content-Type':'application/json'})
        with urllib.request.urlopen(req, timeout=90) as response:
            body=json.loads(response.read(1024*1024))
            output=body.get('choices',[{}])[0].get('message',{}).get('content','')
            print(f'Ark {mode} smoke: HTTP {response.status}, text_present={bool(output)}, synthetic_only=True')
    except urllib.error.HTTPError as error:
        print(f'Ark {mode} smoke: HTTP {error.code} (body suppressed)')
    except Exception:
        print(f'Ark {mode} smoke: connection failed (details suppressed)')
