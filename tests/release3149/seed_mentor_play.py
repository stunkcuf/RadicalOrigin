"""Synthetic v17 fixture only; no live identities or data."""
import json, hashlib, pathlib, sys
root=pathlib.Path(sys.argv[1]);root.mkdir(parents=True,exist_ok=True)
home=lambda role:root/role/'godot/app_userdata/Radical Origins'
for role in ['server','0','1','2']:home(role).mkdir(parents=True,exist_ok=True)
profiles={}
for i,name in enumerate(['Mentor Aster','Learner Briar','Learner Rowan']):
    p=dict(name=name,people=4,style=1,story=[3199 if i==0 else 1083,0,0,0,0,0,0,0],commissions=0,clears=0,heartwood=0,tidal=0,aether=2 if i==0 else 0,supplies=[0,3,0] if i==0 else [0,0,0],advancement=[75 if i==0 else 0,0,0,0],armor=[0,0],weapon_choice=[0,0],relic=0,relics=0,ore=0,seal=0,commission_active=False,expeditions=0,atlas=0,routes=0,glass=0)
    key=str(i+3)*64
    profiles[hashlib.sha256(key.encode()).hexdigest()]=p
    (home(str(i))/'radical_origin_realm_keys.json').write_text(json.dumps({'version':1,'keys':{'127.0.0.1:24800':key}}))
(home('server')/'radical_realm_127_0_0_1_24800.json').write_text(json.dumps({'version':17,'profiles':profiles}))
