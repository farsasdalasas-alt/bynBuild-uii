# Local offline mods: user://mods/<id>/mod.json. Data and GLB only; scripts are never executed.
extends RefCounted
const API=1
const ROOT="user://mods"
const TYPES=["data","character","clothing","prop"]
const LIMITS={"walk_speed":[0.5,3.0],"run_speed":[2.0,9.0],"jump_velocity":[2.0,8.0],"double_jump":[0.0,1.0]}
const MAX_BYTES=40*1024*1024
var errors:Array[String]=[]
var mods:Array=[] # valid and enabled, in load order

func fail(id,msg): errors.append("%s: %s"%[id,msg]);push_warning(errors[-1])

func read_json(path):
	var j=JSON.new()
	if not FileAccess.file_exists(path) or j.parse(FileAccess.get_file_as_string(path))!=OK: return null
	return j.data

func safe_file(m,rel)->String:
	if not rel is String or rel.is_absolute_path() or ".." in rel or "\\" in rel or ":" in rel or rel.get_extension().to_lower()!="glb":
		fail(m.id,"rejected path "+str(rel));return ""
	var p=m.dir.path_join(rel)
	var f=FileAccess.open(p,FileAccess.READ)
	if f==null or f.get_length()>MAX_BYTES: fail(m.id,"missing or too large "+rel);return ""
	return p

func scan(root:=ROOT):
	errors=[];mods=[]
	DirAccess.make_dir_recursive_absolute(root)
	var off=read_json(root.path_join("disabled.json"))
	if not off is Array: off=[]
	var found={}
	for d in DirAccess.get_directories_at(root):
		var m=read_json(root.path_join(d).path_join("mod.json"))
		if not m is Dictionary: fail(d,"mod.json missing or invalid");continue
		if m.get("id")!=d: fail(d,"id must equal folder name");continue
		if d in off: continue
		if m.get("api")!=API: fail(d,"incompatible api");continue
		if not m.get("type") in TYPES: fail(d,"unsupported type (script mods are blocked)");continue
		var bad=false
		for k in ["name","version","author"]:
			if not m.get(k) is String: bad=true
		if not m.get("requires",[]) is Array or not m.get("priority",0) is float and not m.get("priority",0) is int: bad=true
		if bad: fail(d,"bad manifest fields");continue
		m.dir=root.path_join(d);found[d]=m
	var queue=found.values()
	queue.sort_custom(func(a,b): return a.id<b.id if a.get("priority",0)==b.get("priority",0) else a.get("priority",0)<b.get("priority",0))
	var done={}
	var progress=true
	while progress:
		progress=false
		for m in queue.duplicate():
			if m.get("requires",[]).all(func(r): return done.has(r)):
				mods.append(m);done[m.id]=true;queue.erase(m);progress=true
				break
	for m in queue: fail(m.id,"missing or circular dependency")

# merged data; later mods win and the conflict is reported
func settings(base:Dictionary)->Dictionary:
	var out=base.duplicate();var owner={}
	for m in mods:
		if m.type!="data": continue
		var s=m.get("settings")
		if not s is Dictionary: fail(m.id,"settings missing");continue
		for k in s:
			if not LIMITS.has(k) or not (s[k] is float or s[k] is int): fail(m.id,"bad setting "+str(k));continue
			if owner.has(k): fail(m.id,"overrides %s from %s"%[k,owner[k]])
			out[k]=clampf(s[k],LIMITS[k][0],LIMITS[k][1]);owner[k]=m.id
	return out

func load_glb(path:String)->Node3D:
	var doc=GLTFDocument.new();var state=GLTFState.new()
	if doc.append_from_file(path,state)!=OK: return null
	return doc.generate_scene(state) as Node3D

# a replacement character must satisfy the animation and skeleton contract
func compatible(n:Node)->bool:
	var a=n.find_children("*","AnimationPlayer",true,false)
	var s=n.find_children("*","Skeleton3D",true,false)
	if a.is_empty() or s.is_empty(): return false
	return ["idle","walk","run","fall","unarmed_jump"].all(func(c): return a[0].has_animation(c))

func character()->Node3D:
	var list=mods.filter(func(m): return m.type=="character")
	list.reverse()
	for m in list:
		var p=safe_file(m,m.get("model"))
		if p=="": continue
		var n=load_glb(p)
		if n and compatible(n): return n
		fail(m.id,"incompatible character, using fallback")
		if n: n.free()
	return null

func apply_world(world:Node3D,model:Node3D):
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	for m in mods:
		if not m.type in ["prop","clothing"]: continue
		var p=safe_file(m,m.get("model"))
		var n=load_glb(p) if p!="" else null
		if n==null: fail(m.id,"model failed to load");continue
		if m.type=="prop":
			var a=m.get("position",[0,0,-6])
			if not (a is Array and a.size()==3): fail(m.id,"bad position");n.free();continue
			n.position=Vector3(float(a[0]),float(a[1]),float(a[2]));world.add_child(n)
			for mi in n.find_children("*","MeshInstance3D",true,false): mi.create_trimesh_collision()
		else:
			for g in n.find_children("*","MeshInstance3D",true,false):
				var ok=g.skin!=null
				for i in (g.skin.get_bind_count() if ok else 0):
					if sk.find_bone(g.skin.get_bind_name(i))<0: ok=false
				if not ok: fail(m.id,"garment does not fit skeleton");continue
				g.owner=null;g.get_parent().remove_child(g);HumanCharacter.wear(model,g)
			n.free()
