extends SceneTree
# Feed fixture uses complete byte-exact publicly fetched files, no credentials.
const Boot=preload("res://boot.gd")
class Fixture extends Boot:
 var channel_bytes:PackedByteArray
 var owner_bytes:PackedByteArray
 var game_bytes:PackedByteArray
 var downloads:=0
 func _ready():pass
 func fetch(url:String,limit:int,seconds:int)->PackedByteArray:
  await get_tree().process_frame
  var bytes:=PackedByteArray()
  if url==FEED+"channel.json" and limit==1024 and seconds==5:bytes=channel_bytes
  elif url==OWNER and limit==65536 and seconds==5:bytes=owner_bytes
  elif url==FEED+"game.pck" and seconds==60:
   downloads+=1
   bytes=game_bytes
  return bytes if bytes.size()<=limit else PackedByteArray()
func _initialize():call_deferred("run")
func run():
 var args=OS.get_cmdline_user_args()
 var base=OS.get_environment("RO_RECOVERY")
 var data=OS.get_environment("XDG_DATA_HOME")
 if args.size()!=1 or args[0]!="--isolated-local-qa" or not data.contains("repair-test-") or base.is_empty() or DirAccess.dir_exists_absolute(Boot.CACHE):
  print("FAIL unsafe fixture profile");quit(2);return
 var f=Fixture.new()
 root.add_child(f)
 f.channel_bytes=FileAccess.get_file_as_bytes(base+"/readback/public-channel.json")
 f.owner_bytes=FileAccess.get_file_as_bytes(base+"/readback/public-owner.json")
 f.game_bytes=FileAccess.get_file_as_bytes(base+"/readback/repair-candidate-game.pck")
 var m=Boot.channel(f.channel_bytes)
 if m.get("build")!=3255 or m.get("sha256")!="5db07aa7f29eb74ad1e2715bc280e62a8308ce47a8fd257d6905d86d7872a2f9":
  print("FAIL wrong manifest");quit(3);return
 var result=await f.update()
 if result!="Update installed":
  print("FAIL cold: ",result);quit(4);return
 var active=Boot.installed()
 if active.size()!=1 or active[0].build!=3255 or FileAccess.get_sha256(active[0].path)!=m.sha256:
  print("FAIL cold cache identity");quit(5);return
 print("PASS actual downloaded candidate bytes: cold install activates exact advertised 3255")
 var downloads=f.downloads
 if await f.update()!="Up to date" or f.downloads!=downloads:
  print("FAIL warm");quit(6);return
 print("PASS verified warm cache not disturbed")
 var bad=FileAccess.open(active[0].path,FileAccess.WRITE)
 bad.store_string("isolated corrupted cache");bad.close()
 if await f.update()!="Update installed" or FileAccess.get_sha256(active[0].path)!=m.sha256:
  print("FAIL corrupt cache repair");quit(7);return
 print("PASS actual downloaded candidate bytes: corrupt disposable cache repairs same build")
 if not ProjectSettings.load_resource_pack(active[0].path,true):
  print("FAIL bridge mount");quit(8);return
 var cls=load("res://release_bridge.gd")
 var installer=cls.new()
 DirAccess.make_dir_recursive_absolute(installer.CACHE)
 var flow=installer.install_flow()
 if flow.is_empty() or FileAccess.get_sha256(flow)!="e4e7db55bf48556ea5fd195e7cd2adc09d352d24a8bb4198a84b5857dc458643":
  print("FAIL embedded flow");quit(9);return
 print("PASS exact 3255 bridge and embedded flow")
 var pins=[
 ["game","b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3",143991700],
 ["patch","3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70",97020536],
 ["trail","c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8",52369928],
 ["field","cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4",82105100],
 ["encounter","0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64",144970692],
 ["settlements","4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98",24722152]]
 for p in pins:
  var path=base+"/../recovery39/readback/"+p[0]+"-"+p[1]+".pck"
  if not installer.check(path,p[1],p[2]) or not ProjectSettings.load_resource_pack(path,true):
   print("FAIL pinned pack ",p[0]);quit(10);return
 installer.free()
 if not ProjectSettings.load_resource_pack(flow,true) or load("res://release_info.gd").BUILD!=3255 or ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)==null:
  print("FAIL compiled release/main scene");quit(11);return
 print("PASS six unchanged full graphics pins + exact compiled 3255 + actual main PackedScene loads")
 print("Source/pack diagnostic only; no physical Windows, hosted login, graphics or gameplay.")
 quit(0)
