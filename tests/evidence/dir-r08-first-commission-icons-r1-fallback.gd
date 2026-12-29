extends SceneTree
const Bag=preload("res://qa_realm_inventory.gd")
func _initialize():call_deferred("run")
func run():
 var b=Bag.new()
 if b.first_commission_icons_loaded or b.first_commission_icons_enabled:quit(2);return
 b.first_commission_icons_enabled=true
 var missing=b.first_commission_texture({"id":"ore"},"tile")
 var wrong_size=b.first_commission_texture({"id":"seal"},"tile")
 var actual_wrong_size=load(b.FIRST_COMMISSION_ICON_DIR+"seal.png")
 var good=b.first_commission_texture({"id":"tonic"},"tile")
 if ResourceLoader.exists(b.FIRST_COMMISSION_ICON_DIR+"ore.png","Texture2D"):printerr("missing fixture violated");quit(3);return
 if actual_wrong_size==null or actual_wrong_size.get_size()!=Vector2(128,128):printerr("wrong-size fixture violated");quit(4);return
 if missing!=null or wrong_size!=null or good==null or b.first_commission_icons.size()!=5:printerr("fallback invariant",b.first_commission_icons.keys());quit(5);return
 print("ACTUAL MISSING ore and wrong-dimension seal skipped; five exact valid resources retained, stock fallback caller selected.")
 quit()
