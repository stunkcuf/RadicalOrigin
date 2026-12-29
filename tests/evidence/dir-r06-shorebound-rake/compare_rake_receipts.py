import json,sys,collections
from pathlib import Path
d=Path(__file__).resolve().parent
def load(n):return json.load(open(d/n/'trace.json'))
def rows(o):return [r for r in o['frames'] if r['sub']<2]
stock=load('headless-stock');b=load('headless-b');remote=load('headless-b-remote');native=load('native-b');native_stock=load('native-stock')
keys=['i','sub','tick','mode','sample','seq','cast','wind','release','authority_pos','authority_yaw','foe','rig','body','player1','playerhp','remotehp','enemyhp','warning','warn_seq','support','separation','packet_site_missing']
def compare(x,y):
 x=rows(x);y=rows(y)
 return {'samples':[len(x),len(y)],'nonmatching':{k:sum(a[k]!=b[k] for a,b in zip(x,y)) for k in keys if any(a[k]!=b[k] for a,b in zip(x,y))}}
def stock_cache(x,y):
 return sum(all(a['stock'].get(k,a['pose'][k])==z['pose'][k] for k in z['pose']) for a,z in zip(rows(x),rows(y)))
comparisons={'headless_b_vs_stock':compare(b,stock),'headless_b_vs_second_recipient':compare(b,remote),'native_b_vs_native_stock':compare(native,native_stock),'native_b_vs_headless_b':compare(native,b),'headless_b_stock_cache_matches':stock_cache(b,stock),'native_b_stock_cache_matches':stock_cache(native,native_stock),'states':dict(collections.Counter(r['driver']['status'] for r in b['frames'])),'fixture_failures':{n:load(n)['failures'] for n in ['headless-stock','headless-b','headless-b-remote','native-stock','native-b']},'cold_v17_identity':{n:load(n)['cold_v17_identity'] for n in ['headless-stock','headless-b','headless-b-remote','native-stock','native-b']}}
print(json.dumps(comparisons,indent=2));(d/'rake-receipt-comparison.json').write_text(json.dumps(comparisons,indent=2)+'\n')
assert all(not x['nonmatching'] and x['samples']==[300,300] for k,x in comparisons.items() if 'vs_' in k)
assert comparisons['headless_b_stock_cache_matches']==comparisons['native_b_stock_cache_matches']==300
assert all(comparisons['cold_v17_identity'].values()) and not any(comparisons['fixture_failures'].values())
