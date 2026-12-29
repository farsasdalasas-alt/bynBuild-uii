extends SceneTree
func _init():
	var M=load("res://mod_manager.gd").new();var L=load("res://mod_loader.gd")
	var bad=0
	for f in DirAccess.get_files_at("res://bundled_mods"):
		if f.ends_with(".zip"):
			var r=M.install("res://bundled_mods/"+f);print(r)
			if not r.begins_with("Installed"): bad+=1
	var l=L.new();l.scan()
	var c=l.character()
	if l.mods.size()!=5 or c==null: bad+=1
	else:
		root.add_child(c);var world=Node3D.new();root.add_child(world);l.apply_world(world,c)
		if c.find_child("GoldCoat",true,false)==null or world.get_child_count()!=1: bad+=1
	print(l.errors)
	M.save_off(["rami_character"]);l.scan()
	if l.mods.size()!=4 or l.character()!=null: bad+=1
	M.save_off([])
	for d in DirAccess.get_directories_at(L.ROOT): M.remove(d)
	l.scan()
	if l.mods.size()!=0 or l.character()!=null: bad+=1
	print("MODS PASS" if bad==0 else "MODS FAIL %d"%bad)
	quit(bad)
