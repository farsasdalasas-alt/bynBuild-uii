# In-game mod manager. Touch is routed here by main.gd through tap().
extends ColorRect
const Loader=preload("res://mod_loader.gd")
var hits=[]
var msg=""
func _init():
	color=Color(0,0,0,.95);visible=false;mouse_filter=MOUSE_FILTER_IGNORE
func open():
	visible=true;size=get_viewport_rect().size;draw_list()
func button(text,pos,w,action):
	var b=Button.new();b.text=text;b.position=pos;b.size=Vector2(w,62);b.mouse_filter=MOUSE_FILTER_IGNORE;b.clip_text=true
	add_child(b);hits.append([b.get_rect(),action])
func disabled()->Array:
	var d=Loader.new().read_json(Loader.ROOT+"/disabled.json")
	return d if d is Array else []
func draw_list():
	for c in get_children(): c.queue_free()
	hits=[]
	button("CLOSE",Vector2(60,20),150,func(): visible=false)
	button("IMPORT ZIP",Vector2(230,20),200,pick)
	button("ADD SAMPLES",Vector2(450,20),220,samples)
	button("APPLY",Vector2(690,20),150,func(): get_tree().reload_current_scene())
	var off=disabled();var y=100
	DirAccess.make_dir_recursive_absolute(Loader.ROOT)
	for id in DirAccess.get_directories_at(Loader.ROOT):
		button(("OFF  " if id in off else "ON  ")+id,Vector2(60,y),600,toggle.bind(id))
		button("REMOVE",Vector2(690,y),150,remove.bind(id));y+=68
	var l=Label.new();l.text=msg;l.position=Vector2(870,100);add_child(l)
func tap(p):
	for h in hits:
		if h[0].has_point(p): h[1].call();return
func save_off(off):
	var f=FileAccess.open(Loader.ROOT+"/disabled.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(off))
func toggle(id):
	var off=disabled()
	if id in off: off.erase(id)
	else: off.append(id)
	save_off(off);draw_list()
func remove(id):
	var dir=Loader.ROOT+"/"+id
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir+"/"+f)
	DirAccess.remove_absolute(dir);draw_list()
func pick():
	var d=FileDialog.new();d.file_mode=FileDialog.FILE_MODE_OPEN_FILE;d.access=FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog=true;d.filters=PackedStringArray(["*.zip ; Mod ZIP"])
	d.file_selected.connect(func(p): msg=install(p);draw_list())
	get_parent().add_child(d);d.popup_centered(Vector2i(900,600))
func samples():
	for f in DirAccess.get_files_at("res://bundled_mods"):
		if f.ends_with(".zip"): msg=install("res://bundled_mods/"+f)
	draw_list()
# flat ZIP: mod.json plus .glb files; nothing else is extracted
func install(path:String)->String:
	var src=FileAccess.open(path,FileAccess.READ)
	if src==null or src.get_length()>Loader.MAX_BYTES: return "Cannot read or too large"
	var tmp=FileAccess.open("user://import.zip",FileAccess.WRITE)
	tmp.store_buffer(src.get_buffer(src.get_length()));tmp.close()
	var z=ZIPReader.new()
	if z.open("user://import.zip")!=OK: return "Not a ZIP"
	var names=z.get_files()
	if not "mod.json" in names or names.size()>16: return "Invalid mod"
	var j=JSON.new()
	if j.parse(z.read_file("mod.json").get_string_from_utf8())!=OK or not j.data is Dictionary: return "Bad mod.json"
	var id=j.data.get("id")
	if not id is String or not id.is_valid_ascii_identifier(): return "Bad id"
	for n in names:
		if n!="mod.json" and (n.get_file()!=n or n.get_extension()!="glb"): return "Forbidden file "+n
	var dir=Loader.ROOT+"/"+id
	DirAccess.make_dir_recursive_absolute(dir)
	for n in names:
		var data=z.read_file(n)
		if data.size()>Loader.MAX_BYTES: return "File too large"
		var f=FileAccess.open(dir+"/"+n,FileAccess.WRITE)
		if f==null: return "Write failed"
		f.store_buffer(data)
	return "Installed "+id+" - press APPLY"
