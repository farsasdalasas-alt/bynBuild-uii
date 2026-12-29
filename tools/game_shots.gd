extends SceneTree
# Screenshots of the real game scene, driven through real touch events.
var m
var out="user://"
func _initialize():
	if OS.get_cmdline_user_args().size()>0: out=OS.get_cmdline_user_args()[0]
	m=load("res://main.tscn").instantiate();root.add_child(m);run()
func touch(id,pos,down):
	var e=InputEventScreenTouch.new();e.index=id;e.position=root.get_final_transform()*pos;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func drag(id,pos):
	var e=InputEventScreenDrag.new();e.index=id;e.position=root.get_final_transform()*pos;Input.parse_input_event(e);Input.flush_buffered_events()
func wait(n):
	for i in n: await physics_frame
func snap(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("game_"+name+".png"))
func run():
	await wait(30);await snap("idle")
	var o=Vector2(250,450)
	touch(0,o,true);drag(0,o+Vector2(0,-100));await wait(30);await snap("walk")
	touch(1,m.buttons["RUN"].get_center(),true);await wait(30);await snap("run")
	touch(2,m.buttons["JUMP"].get_center(),true);await wait(14);await snap("jump")
	for i in 90:
		await wait(1)
		if m.absorb_t>=0: break
	await wait(6);await snap("land")
	quit()
