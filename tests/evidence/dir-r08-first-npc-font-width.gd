extends SceneTree
func _initialize():
 var f=ThemeDB.fallback_font
 for s in ["Seal saved • Ward +6 HP • Wayfarer Knot earned","Lumenstone gathered • 3/3","Conduit Seal forged • Return to Ilyra"]:
  print("FONT WIDTH ", f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x," of 338: ",s)
 quit()
