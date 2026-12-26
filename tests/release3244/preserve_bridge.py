"""Keep all prior bridge/flow entries byte-identical except eight compiled
game scripts, embedded flow and compiled bridge. Requires exact 3243 inputs."""
import hashlib,json,struct,subprocess,sys,tempfile
from pathlib import Path
def unpack(path):
    data=Path(path).read_bytes()
    assert data[:8]==b"GDPC\x04\0\0\0"
    base,index=struct.unpack_from("<QQ",data,24)
    count,=struct.unpack_from("<I",data,index);p=index+4;out={}
    for _ in range(count):
        n,=struct.unpack_from("<I",data,p);p+=4
        k=data[p:p+n].rstrip(b"\0").decode();p+=n
        o,s=struct.unpack_from("<QQ",data,p);md=data[p+16:p+32];p+=36
        assert k not in out and not Path(k).is_absolute() and ".." not in Path(k).parts
        out[k]=data[base+o:base+o+s];assert hashlib.md5(out[k]).digest()==md
    return out
def pack(entries,dest,project):
    with tempfile.TemporaryDirectory() as d:
        d=Path(d);r=d/"entries";r.mkdir()
        for k,v in entries.items():
            f=r/k;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(v)
        l=d/"list.json";l.write_text(json.dumps(list(entries)))
        subprocess.run(["godot","--headless","--path",str(project),"--script",str(Path(__file__).with_name("preserve_pack.gd").resolve()),"--",str(r),str(l),str(dest)],check=True)
    assert unpack(dest)==entries
old_flow,raw_flow,old_bridge,bridge_source,game,output=map(lambda x:Path(x).resolve(),sys.argv[1:])
output.mkdir(exist_ok=True)
assert hashlib.sha256(old_flow.read_bytes()).hexdigest()=="fe34a179e9720209c224d331c313cfa9be9efcf818166bbf6ec3f84deee0a702"
assert hashlib.sha256(old_bridge.read_bytes()).hexdigest()=="a102a669ade879b3215d552c66e6d08bb6d0b502d98751e3662f6317e60a2f41"
a,b=unpack(old_flow),unpack(raw_flow)
changed={k+".gdc" for k in ("camp_journeys","party_quest_plan","realm_store","realm_progression","adventure_log","trial_sim","trial_runtime","release_info")}
assert set(b)==set(a) and all(a[k]!=b[k] for k in changed if k in a)
assert all(a[k]==b[k] for k in a.keys()-changed-{".godot/uid_cache.bin"})
flow=output/"flow.bin";pack({**{k:b[k] if k in changed else v for k,v in a.items()},**{k:b[k] for k in b.keys()-a.keys()}},flow,game)
text=bridge_source.read_text().replace("fe34a179e9720209c224d331c313cfa9be9efcf818166bbf6ec3f84deee0a702",hashlib.sha256(flow.read_bytes()).hexdigest()).replace("FLOW_BYTES = 1087660","FLOW_BYTES = "+str(flow.stat().st_size)).replace("Preparing Eldryth 0.32.43","Preparing Eldryth 0.32.44")
(output/"release_bridge.gd").write_text(text)
with tempfile.TemporaryDirectory() as d:
    d=Path(d);(d/"project.godot").write_text("[application]\nconfig/name=\"Bridge compile\"\n[rendering]\nrenderer/rendering_method=\"gl_compatibility\"\n")
    (d/"release_bridge.gd").write_text(text)
    p=(game/"export_presets.cfg").read_text().replace('export_filter="all_resources"','export_filter="resources"\nexport_files=PackedStringArray("res://release_bridge.gd")',1)
    (d/"export_presets.cfg").write_text(p);(d/"main.tscn").write_text('[gd_scene format=3]\n[node name="Main" type="Control"]\n')
    compiled=d/"compiled.pck";subprocess.run(["godot","--headless","--path",str(d),"--export-pack","Windows Desktop",str(compiled)],check=True)
    code=unpack(compiled)["release_bridge.gdc"]
old=unpack(old_bridge);assert len(old)==8
old["flow.bin"]=flow.read_bytes();old["release_bridge.gdc"]=code
pack(old,output/"game.pck",game)
print("Preserved original flow entries other than explicitly changed scripts, 6/8 bridge entries.",hashlib.sha256((output/"game.pck").read_bytes()).hexdigest())
