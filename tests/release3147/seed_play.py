import sys, pathlib, json, hashlib, secrets
root=pathlib.Path(sys.argv[1])
template={'advancement':[0,0,0,0],'aether':0,'armor':[0,0],'atlas':0,'awakening':1,'clears':0,'commission_active':False,'commissions':0,'expeditions':0,'glass':0,'heartwood':0,'ore':0,'people':4,'relic':0,'relics':0,'routes':0,'seal':0,'story':[1083,0,0,0,0,0,0,0],'style':2,'supplies':[0,0,0],'tidal':0,'weapon_choice':[0,0]}
profiles={}
for i,name in enumerate(('Support Aster','Support Briar','Support Rowan')):
    key=secrets.token_hex(32)
    profiles[hashlib.sha256(key.encode()).hexdigest()]={**template,'name':name,'style':1,'people':4,'awakening':1}
    dest=root/str(i)/'godot/app_userdata/Radical Origins';dest.mkdir(parents=True,exist_ok=True)
    (dest/'radical_origin_realm_keys.json').write_text(json.dumps({'version':1,'keys':{'127.0.0.1:24795':key}}))
dest=root/'server/godot/app_userdata/Radical Origins';dest.mkdir(parents=True,exist_ok=True)
(dest/'radical_realm_127_0_0_1_24795.json').write_text(json.dumps({'version':17,'profiles':profiles}))
