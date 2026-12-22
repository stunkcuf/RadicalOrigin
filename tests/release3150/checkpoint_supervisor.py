from pathlib import Path
import sys,time,json
home=Path(sys.argv[1])
while True:
    p=home/'commit.pending'
    if p.exists():
        try: req=json.loads(p.read_text());p.unlink()
        except (FileNotFoundError, json.JSONDecodeError): continue
        tmp=home/'commit.done.tmp';tmp.write_text(str(req['seq']));tmp.replace(home/'commit.done')
        print('QA checkpoint ack',req['seq'],req['file'],req['size'],flush=True)
    time.sleep(.004)
