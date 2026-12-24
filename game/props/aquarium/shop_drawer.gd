class_name ShopDrawer
extends Node3D
## A drawer that slides out, with a brass pull and whatever is put in `tray`.
## The origin is the middle of its shut front.

var is_open := false
## Things in the drawer go here. Its origin is the middle of the drawer's floor.
var tray: Node3D

var _slide: Node3D
var _handle: Interactable
var _reach := 0.3
var _name := "drawer"


func _init(prop: Prop, size: Vector3, at: Vector3, reach: float, felt := "#1d4a44 r0.95", label := "", new_name := "drawer") -> void:
	_reach = reach
	_name = new_name
	position = at
	prop.add_child(self)
	_slide = prop.pivot(Vector3.ZERO, self)
	var wood := ShopMesh.new()
	var oak := Color("7a5030")
	for side: float in [-1.0, 1.0]:
		wood.block(Vector3(0.012, size.y * 0.7, size.z), Vector3(side * (size.x / 2.0 - 0.014), -size.y * 0.1, -size.z / 2.0), oak)
	wood.block(Vector3(size.x - 0.03, size.y * 0.7, 0.012), Vector3(0, -size.y * 0.1, -size.z), oak)
	prop.part(wood.commit(ShopMesh.finish(0.6)), Vector3.ZERO, _slide)
	prop.rounded(Vector3(size.x, size.y, 0.022), 0.006, Vector3.ZERO, "aq_shop_oak", _slide)
	prop.box(Vector3(size.x - 0.03, 0.008, size.z), Vector3(0, -size.y * 0.42, -size.z / 2.0), felt, _slide)
	var brass := ShopMesh.new()
	brass.limb([Vector3(-0.045, 0.006, 0.012), Vector3(-0.03, 0.002, 0.026), Vector3(0, -0.002, 0.03), Vector3(0.03, 0.002, 0.026), Vector3(0.045, 0.006, 0.012)], [Vector2(0.006, 0.006), Vector2(0.012, 0.005), Vector2(0.015, 0.005), Vector2(0.012, 0.005), Vector2(0.006, 0.006)] as Array[Vector2], Color("c8924a"), 7, Vector3.UP)
	brass.block(Vector3(0.09, 0.03, 0.003), Vector3(0, size.y * 0.3, 0.012), Color("c8924a"))
	prop.part(brass.commit(ShopMesh.finish(0.28, 1.0)), Vector3.ZERO, _slide)
	if not label.is_empty():
		prop.words(label, 0.017, Vector3(0, size.y * 0.3, 0.0142), Color("2a1a08"), "typed", _slide)
	tray = prop.pivot(Vector3(0, -size.y * 0.42 + 0.005, -size.z / 2.0), _slide)
	_handle = prop.handle("Open the " + new_name, Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(not is_open), _slide)
	slide(false, true)


func slide(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = ("Shut the " if now else "Open the ") + _name
	for thing: Node in tray.find_children("*", "Interactable", true, false):
		(thing as Interactable).enabled = now
	var to := _reach if now else 0.0
	if instant:
		_slide.position.z = to
		tray.visible = now
		return
	tray.show()
	Sounds.play(self, "aquarium_drawer", Vector3.ZERO, -8.0, randf_range(0.95, 1.05))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_slide, "position:z", to, 0.42)
	if not now:
		tween.tween_callback(func() -> void: tray.visible = is_open)
