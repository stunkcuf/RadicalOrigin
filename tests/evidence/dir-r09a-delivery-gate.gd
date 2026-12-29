extends SceneTree
# Read-only public observations; no production endpoint or credentials in fixture.
const Boot=preload("res://boot.gd")
class Fixture extends Boot:
 var manifest:PackedByteArray
 var pack:PackedByteArray
 var downloads:=0
 func _ready(): pass
 func fetch(url:String,limit:int,seconds:int)->PackedByteArray:
  await get_tree().process_frame
  if url==FEED+"channel.json" and limit==1024 and seconds==5:return manifest
  if url==OWNER and limit==65536 and seconds==5:return '{"id":993001160}'.to_utf8_buffer()
  if url==FEED+"game.pck" and seconds==60:
   downloads+=1
   return pack if pack.size()<=limit else PackedByteArray()
  return PackedByteArray()
var failures=[]
func need(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures.append(label)
func _initialize():call_deferred("run")
func run():
 var args=OS.get_cmdline_user_args()
 var base=OS.get_environment("RO_RECOVERY")
 if args.size()!=1 or args[0]!="--isolated-local-qa" or not OS.get_environment("XDG_DATA_HOME").contains("patch-test-") or DirAccess.dir_exists_absolute(Boot.CACHE):
  quit(2);return
 var f=Fixture.new()
 root.add_child(f)
 f.manifest=FileAccess.get_file_as_bytes(base+"/readback/public-channel.json")
 f.pack=FileAccess.get_file_as_bytes(base+"/readback/public-game.pck")
 var m=Boot.channel(f.manifest)
 need(m.build==3255 and m.bytes==1130684,"actual channel identifies 3255")
 need(await f.update()=="Patch incomplete" and Boot.installed().is_empty(),"cold launcher rejects observed stale PCK, no activation")
 f.pack=FileAccess.get_file_as_bytes(base+"/readback/3255-exact-bridge.pck")
 need(await f.update()=="Update installed","exact published 3255 blob accepted by unchanged install logic")
 var active=Boot.installed()
 need(active.size()==1 and active[0].build==3255 and FileAccess.get_sha256(active[0].path)==m.sha256,"exact current cache identity")
 f.pack=FileAccess.get_file_as_bytes(base+"/readback/public-game.pck")
 var downloads=f.downloads
 need(await f.update()=="Up to date" and f.downloads==downloads,"warm exact 3255 remains usable without stale file fetch")
 # Same-byte repair from verified release blob after deliberately corrupted temporary cache.
 var bad=FileAccess.open(active[0].path,FileAccess.WRITE);bad.store_string("isolated damaged cache");bad.close()
 need(await f.update()=="Patch incomplete","corrupt cache cannot repair from observed stale feed")
 f.pack=FileAccess.get_file_as_bytes(base+"/readback/3255-exact-bridge.pck")
 need(await f.update()=="Update installed","exact intended blob supports repair under same build, same digest")
 if not failures.is_empty():quit(1);return
 if not ProjectSettings.load_resource_pack(active[0].path,true):quit(3);return
 var cls=load("res://release_bridge.gd")
 var installer=cls.new()
 DirAccess.make_dir_recursive_absolute(installer.CACHE)
 var flow=installer.install_flow()
 need(not flow.is_empty() and FileAccess.get_sha256(flow)=="e4e7db55bf48556ea5fd195e7cd2adc09d352d24a8bb4198a84b5857dc458643","exact 3255 embedded flow")
 if flow.is_empty():quit(3);return
 need(installer.install_flow()==flow,"warm bridge flow verified")
 var paths=[
 ["game","b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3",143991700],
 ["patch","3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70",97020536],
 ["trail","c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8",52369928],
 ["field","cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4",82105100],
 ["encounter","0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64",144970692],
 ["settlements","4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98",24722152]
 ]
 for p in paths:
  var file=base+"/../recovery39/readback/"+p[0]+"-"+p[1]+".pck"
  need(installer.check(file,p[1],p[2]) and ProjectSettings.load_resource_pack(file,true),"exact pinned pack "+p[0])
 installer.free()
 need(ProjectSettings.load_resource_pack(flow,true),"exact embedded flow mount")
 need(load("res://release_info.gd").BUILD==3255,"actual compiled release info matches 3255")
 var scene=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 need(scene!=null,"exact main packed scene loads; no hosted sign-in or actual gameplay")
 quit(0 if failures.is_empty() else 4)
