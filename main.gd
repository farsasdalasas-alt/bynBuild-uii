extends Node3D
var body=CharacterBody3D.new()
var model:Node3D
var anim:AnimationPlayer
var cam=Camera3D.new()
var arm=SpringArm3D.new()
var label=Label.new()
var knob=ColorRect.new()
var move_id=-1
var look_id=-1
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var yaw=0.0
var pitch=-0.25
var jump=false
var run=false
var run_id=-1
var look_idle=0.0
var base=ColorRect.new()
var home=Vector2.ZERO
var WALK=1.4
var RUN=4.8
var JUMP_V=4.5
var loader=preload("res://mod_loader.gd").new()
var modded=false
var f_rig=false
var manager
var air_jumps=0
var double_jump=0.0
const DEAD=.12
var quit_fn:Callable
var times=[]
var buttons={}
var nodes={}
var info=RichTextLabel.new()
var info_bg=ColorRect.new()
var close_b=Button.new()
var note=""
var air=false
# landing: a shock-absorbing layer on top of whatever idle/walk/run is doing, so the legs keep
# stepping with the body while the knees bend. The planted foot is held where it touched the floor.
const ABSORB=.45
# leg lengths and ankle height of human.glb, printed by tools/build_human.py
var L1=.43428
var L2=.45179
var ANKLE=.07321
var holder=Node3D.new()
var cam_dist=3.2
var absorb_t=-1.0
var absorb_amp=0.0
var locks={}
var off_t=0.0
var jump_buf=0.0
var skel:Skeleton3D
var fling=0.0
const GUARD=[[["LeftToeBase",1.00000,Vector3(-0.02511,-0.01865,0.05147)]],[["LeftFoot",0.50000,Vector3(-0.03445,-0.06777,0.18558)],["LeftToeBase",0.50000,Vector3(-0.03099,-0.02488,0.03797)]],[["LeftToeBase",1.00000,Vector3(-0.02169,-0.01652,0.05416)]],[["LeftFoot",1.00000,Vector3(0.00358,-0.04270,-0.06306)]],[["LeftFoot",1.00000,Vector3(-0.01337,-0.05728,-0.05821)]],[["LeftFoot",1.00000,Vector3(0.00318,-0.05437,-0.06113)]],[["LeftFoot",1.00000,Vector3(0.00307,-0.06832,-0.04516)]],[["LeftFoot",1.00000,Vector3(0.01261,-0.05533,-0.05552)]],[["LeftFoot",0.50000,Vector3(0.01744,-0.06395,0.18809)],["LeftToeBase",0.50000,Vector3(0.02090,-0.02105,0.04049)]],[["LeftFoot",1.00000,Vector3(0.02603,-0.06323,-0.02920)]],[["LeftFoot",1.00000,Vector3(-0.02307,-0.06421,-0.03755)]],[["LeftToeBase",1.00000,Vector3(-0.01768,-0.02035,0.05248)]],[["LeftToeBase",1.00000,Vector3(-0.01834,-0.02690,0.04681)]],[["LeftFoot",0.50000,Vector3(-0.01544,-0.07321,0.12828)],["LeftToeBase",0.50000,Vector3(-0.01198,-0.03032,-0.01932)]],[["LeftFoot",0.50000,Vector3(0.04812,-0.06388,0.16081)],["LeftToeBase",0.50000,Vector3(0.05158,-0.02099,0.01321)]],[["RightToeBase",1.00000,Vector3(0.02511,-0.01865,0.05147)]],[["RightToeBase",1.00000,Vector3(0.03099,-0.02488,0.03797)]],[["RightToeBase",1.00000,Vector3(0.02169,-0.01652,0.05416)]],[["RightFoot",1.00000,Vector3(-0.00358,-0.04270,-0.06306)]],[["RightFoot",1.00000,Vector3(0.01337,-0.05728,-0.05821)]],[["RightFoot",1.00000,Vector3(-0.00318,-0.05437,-0.06113)]],[["RightFoot",1.00000,Vector3(-0.00307,-0.06832,-0.04516)]],[["RightFoot",1.00000,Vector3(-0.01261,-0.05533,-0.05552)]],[["RightToeBase",1.00000,Vector3(-0.02090,-0.02105,0.04049)]],[["RightFoot",1.00000,Vector3(-0.02603,-0.06323,-0.02920)]],[["RightFoot",1.00000,Vector3(0.02307,-0.06421,-0.03755)]],[["RightToeBase",1.00000,Vector3(0.01768,-0.02035,0.05248)]],[["RightToeBase",1.00000,Vector3(0.01834,-0.02690,0.04681)]],[["RightToeBase",0.50000,Vector3(0.01198,-0.03032,-0.01932)],["RightFoot",0.50000,Vector3(0.01544,-0.07321,0.12828)]],[["RightToeBase",0.50000,Vector3(-0.05158,-0.02099,0.01321)],["RightFoot",0.50000,Vector3(-0.04812,-0.06388,0.16081)]]]
var nat={"walk":1.4,"run":4.8}
func box(pos,size,col):
	var s=StaticBody3D.new();var m=MeshInstance3D.new();var c=CollisionShape3D.new()
	m.mesh=BoxMesh.new();m.mesh.size=size;var mat=StandardMaterial3D.new();mat.albedo_color=col;m.material_override=mat
	c.shape=BoxShape3D.new();c.shape.size=size;s.position=pos;s.add_child(m);s.add_child(c);add_child(s)
func safe_rect(vis:Rect2,area:Rect2,win:Vector2)->Rect2:
	var k=vis.size/win
	return Rect2(area.position*k,area.size*k).intersection(vis)
func layout(safe:Rect2):
	label.position=safe.position+Vector2(20,20)
	home=Vector2(safe.position.x+170,safe.end.y-170)
	base.position=home-base.size/2
	var x=safe.end.x-190
	for n in [["JUMP",x,safe.end.y-200,160,160],["RUN",x-200,safe.end.y-175,160,135],["MASK",x-400,safe.position.y+20,160,70],["MODS",x-200,safe.position.y+20,160,70],["SAVE",x,safe.position.y+20,160,70],["SHARE",x,safe.position.y+105,160,70],["LICENSES",x,safe.position.y+190,160,70]]:
		var r=nodes[n[0]];r.position=Vector2(n[1],n[2]);r.size=Vector2(n[3],n[4]);buttons[n[0]]=r.get_rect()
	info_bg.position=safe.position;info_bg.size=safe.size
	info.size=safe.size-Vector2(220,40);close_b.position=Vector2(safe.size.x-180,20)
func _ready():
	quit_fn=func(): get_tree().quit()
	box(Vector3(0,-.5,0),Vector3(200,1,200),Color(.35,.4,.35))
	for i in 12: box(Vector3(cos(i*.52)*12,1,sin(i*.52)*12),Vector3(1,2,1),Color(.6,.5,.4))
	var sun=DirectionalLight3D.new();sun.rotation=Vector3(-1,.6,0);sun.shadow_enabled=true;add_child(sun)
	var we=WorldEnvironment.new();we.environment=Environment.new();we.environment.background_mode=Environment.BG_COLOR
	we.environment.background_color=Color(.55,.7,.85);we.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;we.environment.ambient_light_color=Color(.5,.5,.55);add_child(we)
	var cs=CollisionShape3D.new();cs.shape=CapsuleShape3D.new();cs.shape.radius=.3;cs.shape.height=1.75;cs.position.y=.875;body.add_child(cs)
	loader.scan()
	var cfg=loader.settings({"walk_speed":WALK,"run_speed":RUN,"jump_velocity":JUMP_V,"double_jump":0.0})
	double_jump=cfg.double_jump
	WALK=cfg.walk_speed;RUN=cfg.run_speed;JUMP_V=cfg.jump_velocity
	model=loader.character();modded=model!=null
	if not modded: model=load("res://human.glb").instantiate()
	body.add_child(model);add_child(body)
	model.rotation.y=PI # glTF characters face +Z; turn the back to the camera
	box(Vector3(-8,1.5,0),Vector3(.5,3,8),Color(.5,.5,.55)) # wall for the camera collision test
	anim=model.find_children("*","AnimationPlayer",true,false)[0]
	for n in ["idle","walk","run","fall"]: anim.get_animation(n).loop_mode=Animation.LOOP_LINEAR
	arm.spring_length=3.2;arm.margin=.1;arm.shape=SphereShape3D.new();arm.shape.radius=.25;arm.position=Vector3(0,1.5,0);arm.rotation=Vector3(pitch,yaw,0);arm.add_excluded_object(body.get_rid());arm.add_child(holder);holder.add_child(cam);add_child(arm)
	var ui=CanvasLayer.new();add_child(ui);label.position=Vector2(20,20);ui.add_child(label)
	knob.size=Vector2(60,60);knob.color=Color(1,1,1,.4);knob.visible=false;knob.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(knob)
	ui.add_child(base);ui.move_child(base,knob.get_index());base.size=Vector2(200,200);base.color=Color(1,1,1,.12);base.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for n in ["JUMP","RUN","SAVE","SHARE","LICENSES","MODS","MASK"]:
		var r=Button.new();r.name=n;r.text=n;r.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(r);nodes[n]=r
		if n in ["JUMP","RUN"]: r.add_theme_font_size_override("font_size",36)
	info_bg.color=Color(0,0,0,.92);info_bg.visible=false;info_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(info_bg)
	info.add_theme_font_size_override("normal_font_size",28);info.add_theme_color_override("default_color",Color.WHITE);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.position=Vector2(20,20);info.mouse_filter=Control.MOUSE_FILTER_IGNORE;info.scroll_active=true;info_bg.add_child(info)
	close_b.text="CLOSE";close_b.size=Vector2(150,80);close_b.mouse_filter=Control.MOUSE_FILTER_IGNORE;info_bg.add_child(close_b)
	info.text=license_text()
	manager=preload("res://mod_manager.gd").new();ui.add_child(manager)
	var vis=get_viewport().get_visible_rect()
	if OS.has_feature("mobile"):
		layout(safe_rect(vis,Rect2(DisplayServer.get_display_safe_area()),Vector2(DisplayServer.window_get_size())))
	else: layout(vis)
	skel=model.find_children("*","Skeleton3D",true,false)[0]
	if modded: measure_legs()
	anim.mixer_applied.connect(pose_fix)
	anim.animation_finished.connect(anim_done)
	get_tree().quit_on_go_back=false
	anim.play("idle")
	loader.apply_world(self,model)
	if loader.errors: note="MOD: "+loader.errors[0]
# foot fix for mod characters built on the same rig: unrotated leg rests, lengths read from the skeleton
func measure_legs():
	var ids=[]
	for n in ["Hips","Spine","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase","LeftArm","RightArm"]:
		var i=skel.find_bone(n)
		if i<0 or not skel.get_bone_rest(i).basis.is_equal_approx(Basis.IDENTITY): return
		ids.append(i)
	L1=skel.get_bone_rest(ids[3]).origin.length();L2=skel.get_bone_rest(ids[4]).origin.length()
	ANKLE=skel.get_bone_global_rest(ids[4]).origin.y;f_rig=true
func bone_angle(i):
	# every bone of this rig turns about X only and rests with no rotation
	var q=skel.get_bone_pose_rotation(i)
	return 2.0*atan2(q.x,q.w)
func set_angle(i,a):
	skel.set_bone_pose_rotation(i,Quaternion(Vector3.RIGHT,a))
func down(a):
	return Vector2(-cos(a),-sin(a)) # (height, forward) of a hanging limb turned by a
func absorb():
	if absorb_t<0: return
	model.position=Vector3.ZERO
	var e=sin(PI/2*absorb_t/.12) if absorb_t<.12 else .5+.5*cos(PI*min((absorb_t-.12)/(ABSORB-.12),1.0))
	var drop=absorb_amp*e
	var weight=clamp((ABSORB-absorb_t)/.15,0.0,1.0)
	var hips=skel.find_bone("Hips")
	var hp=skel.get_bone_pose_position(hips)
	var to_world=skel.global_transform
	for side in ["Left","Right"]:
		var up=skel.find_bone(side+"UpLeg")
		var knee=skel.find_bone(side+"Leg")
		var foot=skel.find_bone(side+"Foot")
		var a=bone_angle(up)
		var b=bone_angle(knee)
		var f=bone_angle(foot)
		var joint=hp+skel.get_bone_pose_position(up)
		var v=down(a)*L1+down(a+b)*L2
		var gait_pos=Vector3(joint.x,joint.y+v.x,joint.z+v.y)
		var target=gait_pos
		if gait_pos.y>ANKLE+.012: locks.erase(side)
		else:
			if not locks.has(side): locks[side]=to_world*gait_pos
			var held=to_world.affine_inverse()*locks[side]
			if abs(held.z-gait_pos.z)>.25:
				locks[side]=to_world*gait_pos;held=gait_pos
			target.z=lerp(gait_pos.z,held.z,weight)
		joint.y-=drop
		var t=Vector2(target.y-joint.y,target.z-joint.z)
		var r=min(t.length(),L1+L2-.00001)
		var k=acos(clamp((r*r-L1*L1-L2*L2)/(2*L1*L2),-1.0,1.0))
		var na=atan2(-t.y,-t.x)-atan2(L2*sin(k),L1+L2*cos(k))
		set_angle(up,na);set_angle(knee,k);set_angle(foot,a+b+f-na-k)
	skel.set_bone_pose_position(hips,hp-Vector3(0,drop,0))
	var spine=skel.find_bone("Spine")
	set_angle(spine,bone_angle(spine)+2.2*drop)
	for side in ["Left","Right"]:
		var arm_bone=skel.find_bone(side+"Arm")
		set_angle(arm_bone,bone_angle(arm_bone)-.6*e)
func pose_fix():
	if modded and not f_rig: return
	absorb()
	ground_guard()
func guard_low():
	var low=INF
	for point in GUARD:
		var y=0.0
		for part in point:
			var i=skel.find_bone(part[0])
			if i<0: return NAN
			y+=part[1]*((skel.global_transform*skel.get_bone_global_pose(i))*part[2]).y
		low=min(low,y)
	return low-body.global_position.y
func ground_guard():
	model.position.y=0.0
	var low=guard_low()
	if not is_nan(low) and low<0: model.position.y=-low
func license_text():
	var t=FileAccess.get_file_as_string("res://ASSET_NOTICES.txt")
	t+="\n\n===== Godot Engine =====\n"+Engine.get_license_text()+"\n===== Third-party components =====\n"
	for c in Engine.get_copyright_info():
		t+="\n"+c.name+"\n"
		for p in c.parts: t+="  (c) "+", ".join(p.copyright)+"\n  License: "+p.license+"\n"
	var all=Engine.get_license_info()
	for k in all: t+="\n===== "+k+" =====\n"+all[k]+"\n"
	return t
func report(share):
	var r={"version":"0.1.8","time":Time.get_datetime_string_from_system(),"device":OS.get_model_name(),"os":OS.get_version(),"fps":Engine.get_frames_per_second(),"frames_ms":times}
	var f=FileAccess.open("user://report.json",FileAccess.WRITE)
	if f==null: note="SAVE FAILED";return
	f.store_string(JSON.stringify(r));f.close()
	note="SAVED" if JSON.parse_string(FileAccess.get_file_as_string("user://report.json")) is Dictionary else "SAVE FAILED"
	if share and Engine.has_singleton("AndroidRuntime"):
		var I=JavaClassWrapper.wrap("android.content.Intent");var i=I.Intent(I.ACTION_SEND)
		i.setType("text/plain");i.putExtra(I.EXTRA_TEXT,JSON.stringify(r))
		Engine.get_singleton("AndroidRuntime").getActivity().startActivity(I.createChooser(i,"Report"))
func close_licenses():
	info_bg.visible=false;fling=0.0;release_all()
func toggle_mask():
	var found=model.find_children("Mask","MeshInstance3D",true,false)
	if found: found[0].visible=not found[0].visible
func release_all():
	move_id=-1;look_id=-1;run_id=-1;run=false;stick=Vector2.ZERO;jump=false;jump_buf=0.0
func press(p,id=-1):
	if manager.visible:
		manager.tap(p);return true
	if info_bg.visible:
		if Rect2(info_bg.position+close_b.position,close_b.size).has_point(p): close_licenses()
		return true
	for n in buttons:
		if buttons[n].has_point(p):
			if n=="JUMP": jump=true
			elif n=="RUN": run_id=id;run=true
			elif n=="MASK": toggle_mask()
			elif n=="MODS": release_all();manager.open()
			elif n=="LICENSES": info_bg.visible=true;fling=0.0;release_all()
			else: report(n=="SHARE")
			return true
	return false
func _unhandled_input(e):
	if manager.visible:
		if e is InputEventScreenTouch and e.pressed: manager.tap(e.position)
		return
	if info_bg.visible:
		if e is InputEventScreenDrag:
			info.get_v_scroll_bar().value-=e.relative.y;fling=-e.velocity.y
		elif e is InputEventScreenTouch and e.pressed: fling=0.0;press(e.position)
		return
	var half=get_viewport().get_visible_rect().size.x/2
	if e is InputEventScreenTouch:
		if e.pressed:
			if press(e.position,e.index): return
			if e.position.x<half and move_id<0: move_id=e.index;origin=e.position
			elif e.position.x>=half and look_id<0: look_id=e.index;look_idle=0.0
		else:
			if e.index==move_id: move_id=-1;stick=Vector2.ZERO
			if e.index==look_id: look_id=-1
			if e.index==run_id: run_id=-1;run=false
	elif e is InputEventScreenDrag:
		if e.index==move_id: stick=((e.position-origin)/100).limit_length(1)
		elif e.index==look_id: look_idle=0.0;yaw-=e.relative.x*.006;pitch=clamp(pitch-e.relative.y*.004,-1.0,.35)
func _notification(w):
	if w==NOTIFICATION_WM_GO_BACK_REQUEST:
		if info_bg.visible: close_licenses()
		else: quit_fn.call()
	if w==NOTIFICATION_APPLICATION_PAUSED or w==NOTIFICATION_APPLICATION_FOCUS_OUT: release_all()
func _physics_process(d):
	# the stick only walks; running needs the RUN button held
	var mag=stick.length()
	var moving=mag>DEAD
	var dir=Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw) if moving else Vector3.ZERO
	var target=(RUN if run else WALK*mag) if moving else 0.0
	var h=Vector2(body.velocity.x,body.velocity.z).move_toward(Vector2(dir.x,dir.z).normalized()*target,10.0*d)
	body.velocity.x=h.x;body.velocity.z=h.y
	if body.position.y<-10: body.position=Vector3(0,1,0);body.velocity=Vector3.ZERO
	# a press in the air is remembered for 0.15 s, then dropped (no double jump)
	jump_buf=.15 if jump else jump_buf-d
	var go=jump_buf>0 and body.is_on_floor()
	if body.is_on_floor(): air_jumps=1 if double_jump>=1.0 else 0
	elif jump and air_jumps>0: go=true;air_jumps-=1
	if go: jump_buf=0.0
	body.velocity.y=JUMP_V if go else body.velocity.y-9.8*d
	jump=false;body.move_and_slide()
	if dir.length()>.05: model.rotation.y=lerp_angle(model.rotation.y,atan2(dir.x,dir.z),10*d)
	var sp=Vector2(body.velocity.x,body.velocity.z).length()
	var grounded=body.is_on_floor()
	off_t=0.0 if grounded else off_t+d
	if absorb_t>=0:
		absorb_t+=d
		if absorb_t>=ABSORB or not grounded: absorb_t=-1.0;locks={}
	if go:
		air=true;absorb_t=-1.0;locks={};play("unarmed_jump",.1,anim.get_animation("unarmed_jump").length/.55)
	elif not grounded and (air or off_t>.15):
		air=true
		if body.velocity.y<0: play("fall",.25,1.0)
	elif air and grounded:
		air=false;absorb_t=0.0;locks={}
		absorb_amp=.16 if sp<=.15 else (.12 if sp<2.5 else .09)
		locomotion(sp,.08)
		# phase 0 of walk and run is a left-foot touchdown
		if anim.assigned_animation in nat: anim.seek(0.0)
	elif grounded:
		locomotion(sp)
	# follow camera: smoothed pivot; swings back behind the character while walking forward
	look_idle+=d
	if look_id<0 and look_idle>1.5 and moving and stick.y<-.3: yaw=lerp_angle(yaw,model.rotation.y-PI,1.0-exp(-1.5*d))
	var want=body.position+Vector3(0,1.5,0)
	var flat=arm.position.lerp(want,1.0-exp(-15.0*d))
	flat.y=lerpf(arm.position.y,want.y,1.0-exp(-8.0*d))
	arm.position=flat;arm.rotation=Vector3(pitch,yaw,0)
	var hit=arm.get_hit_length()
	cam_dist=hit if hit<cam_dist else lerpf(cam_dist,hit,1.0-exp(-4.0*d))
	cam.position.z=cam_dist-hit
	model.visible=cam_dist>.6
func locomotion(sp,blend=.25):
	# assigned_animation keeps the name after a one-shot clip ends; current_animation does not
	var cur=anim.assigned_animation
	var n="idle" if sp<.1 else ("run" if sp>(2.3 if cur=="run" else 2.7) else "walk")
	var phase=-1.0
	if n!=cur and n in nat and cur in nat: phase=anim.current_animation_position/anim.current_animation_length
	# starting from standing: enter walk at mid-stance of the left foot (30% of the cycle), so one foot
	# stays planted under the body while the other steps forward
	var start=cur=="idle" and n=="walk" and absorb_t!=0.0
	play(n,.1 if start else blend,sp/nat[n] if n in nat else 1.0)
	if start: anim.seek(.3*anim.current_animation_length)
	elif phase>=0: anim.seek(phase*anim.current_animation_length)
func anim_done(done):
	if done=="unarmed_jump": play("fall",.25,1.0)
func play(n,blend,speed):
	if anim.current_animation!=n: anim.play(n,blend)
	anim.speed_scale=speed
func _process(d):
	if info_bg.visible and look_id<0 and abs(fling)>5:
		info.get_v_scroll_bar().value+=fling*d;fling=move_toward(fling,0.0,2500*d)
	base.position=(origin if move_id>=0 else home)-base.size/2
	knob.visible=true;knob.position=(origin if move_id>=0 else home)+stick*100-Vector2(30,30)
	times.append(d*1000)
	if times.size()>900: times.pop_front()
	var s=times.duplicate();s.sort()
	var sum=0.0
	for x in s: sum+=x
	label.text="FPS %d | avg %.1f ms | p95 %.1f | p99 %.1f\n%s | %s" % [Engine.get_frames_per_second(),sum/s.size(),s[int(s.size()*.95)],s[int(s.size()*.99)],OS.get_model_name(),OS.get_version()]+"  "+note
