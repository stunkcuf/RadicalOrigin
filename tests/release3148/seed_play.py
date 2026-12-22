"""Synthetic isolated mounted-client fixture. No live profile data."""
import json,hashlib,pathlib,sys
root=pathlib.Path(sys.argv[1]);root.mkdir(parents=True,exist_ok=True)
home=lambda role:root/role/'godot/app_userdata/Radical Origins'
for role in ['server','client']:
 home(role).mkdir(parents=True,exist_ok=True)
p=dict(name='Charm Aster',people=4,style=1,story=[1083,1147,0,0,0,0,0,0],commissions=1,clears=0,heartwood=0,tidal=0,aether=0,supplies=[0,0,2],advancement=[0,0,0,0],armor=[0,0],weapon_choice=[0,0],relic=0,relics=0,ore=0,seal=0,commission_active=False,expeditions=0,atlas=0,routes=0,glass=0)
key='7'*64
(home('server')/'radical_realm_127_0_0_1_24796.json').write_text(json.dumps({'version':17,'profiles':{hashlib.sha256(key.encode()).hexdigest():p}}))
(home('client')/'radical_origin_realm_keys.json').write_text(json.dumps({'version':1,'keys':{'127.0.0.1:24796':key}}))
