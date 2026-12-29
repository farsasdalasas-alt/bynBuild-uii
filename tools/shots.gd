extends SceneTree
# Studio screenshots of human.glb, rendered by the engine. usage (needs a display):
#   godot --rendering-driver opengl3 --resolution 700x1000 -s res://tools/shots.gd -- <out dir> [face|views|motion]
var model:Node3D
var cam=Camera3D.new()
var out="user://"
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size()>0: out=a[0]
	run(a[1] if a.size()>1 else "views")
func shot(name,anim_name,t,az,height=.93,dist=3.6,fov=30.0,shirt=true,shape="",x=0.0):
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	ap.play(anim_name);ap.seek(t,true);ap.pause()
	for mi in model.find_children("*","MeshInstance3D",true,false):
		if mi.name=="Shirt": mi.visible=shirt
		for i in mi.mesh.get_blend_shape_count():
			mi.set_blend_shape_value(i,1.0 if mi.mesh.get_blend_shape_name(i)==shape else 0.0)
	model.rotation.y=-az
	if name=="hand":
		for i in 2: await process_frame
		var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var h=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("LeftHandMiddle1"))).origin
		x=h.x;height=h.y
	cam.fov=fov;cam.position=Vector3(x,height,dist);cam.look_at(Vector3(x,height,0))
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func run(mode):
	var w=Node3D.new();root.add_child(w)
	var we=WorldEnvironment.new();var e=Environment.new();we.environment=e
	e.background_mode=Environment.BG_COLOR;e.background_color=Color(.56,.60,.66)
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color(.55,.55,.6);w.add_child(we)
	var sun=DirectionalLight3D.new();sun.rotation=Vector3(-.7,.55,0);sun.shadow_enabled=true;w.add_child(sun)
	var floor_m=MeshInstance3D.new();floor_m.mesh=PlaneMesh.new();floor_m.mesh.size=Vector2(20,20)
	var mat=StandardMaterial3D.new();mat.albedo_color=Color(.36,.38,.40);floor_m.material_override=mat;w.add_child(floor_m)
	model=load("res://human.glb").instantiate();w.add_child(model);w.add_child(cam)
	for i in 3: await process_frame
	if mode=="face":
		await shot("face_front","idle",0,0,1.65,1.1,20)
		await shot("face_34","idle",0,.7,1.65,1.1,20)
		await shot("face_side","idle",0,PI/2,1.65,1.1,20)
		await shot("hand","idle",0,-.9,.84,.75,20)
		await shot("feet","idle",0,.6,.12,1.3,22)
	elif mode=="views":
		for v in [["front",0.0],["back",PI],["left",-PI/2],["right",PI/2],["three_quarter",.7]]:
			await shot(v[0],"idle",0,v[1])
		await shot("body_base_front","idle",0,0,.93,3.6,30,false)
		await shot("body_base_back","idle",0,PI,.93,3.6,30,false)
		for s in ["heavier","slimmer","muscular"]:
			await shot("shape_"+s,"idle",0,.5,.93,3.6,30,false,s)
	else:
		for k in [["walk_a","walk",0.0],["walk_b","walk",.2],["walk_c","walk",.58],["run_a","run",.05],["run_b","run",.22],["run_c","run",.42],["jump","unarmed_jump",.4],["fall","fall",.3]]:
			await shot(k[0]+"_side",k[1],k[2],PI/2,.95,3.9)
			await shot(k[0]+"_34",k[1],k[2],.6,.95,3.9)
	quit()
