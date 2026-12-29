# Wardrobe and body-shape access for human.glb; the base for a future editor and closet.
# Every garment is its own mesh bound to the same skeleton, so swapping one never touches the body.
extends RefCounted
class_name HumanCharacter
const BODY=["Body","Feet","Eyes","Lashes"]
static func parts(model:Node)->Dictionary:
	var out={}
	for mi in model.find_children("*","MeshInstance3D",true,false): out[str(mi.name)]=mi
	return out
static func set_visible(model:Node,part:String,on:bool)->bool:
	var p=parts(model)
	if part in BODY or not p.has(part): return false
	p[part].visible=on
	return true
# shape: "heavier", "slimmer" or "muscular"; applied to the body and to every garment that has it
static func set_shape(model:Node,shape:String,amount:float)->int:
	var n=0
	for mi in parts(model).values():
		var i=mi.find_blend_shape_by_name(shape)
		if i>=0: mi.set_blend_shape_value(i,clamp(amount,0.0,1.0));n+=1
	return n
# add a garment made for this skeleton (same bone names); it follows every animation
static func wear(model:Node,garment:MeshInstance3D)->void:
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	sk.add_child(garment);garment.skeleton=NodePath("..")
