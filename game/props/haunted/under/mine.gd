class_name HauntedMine
extends HauntedProp
## A mine painted on the cellar wall, with rails that run up to the paint and a
## cart. Touch it, and it is paint. Look away, and it is not.

const START := 1.35
const WALL := 0.52
const AWAY := 13.0

var is_deep := false
var knocks := 0
var is_gone := false
var is_loaded := false

var _painting: ShaderMaterial
var _cart: Node3D
var _load: Node3D
var _body: StaticBody3D
var _push: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_painting = ShaderMaterial.new()
	_painting.shader = load(HauntedUnder.FOLDER + "mine.gdshader") as Shader
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.7, 2.05)
	sheet.material = _painting
	part(sheet, Vector3(0, 1.03, 0.03))
	_cart = pivot(Vector3(0, 0, START))
	_body = StaticBody3D.new()
	_cart.add_child(_body)
	Blocks.add_shape(_body, "Shape", Vector3(0.62, 0.72, 0.84), Vector3(0, 0.36, 0))
	_build_cart()
	handle("Touch the tunnel", Vector3(1.6, 1.9, 0.08), Vector3(0, 1.0, 0.06), _on_touched)
	_push = handle("Push the cart", Vector3(0.7, 0.66, 0.9), Vector3(0, 0.42, 0), func(_by: Player) -> void: push(), _cart)
	HauntedHouse.behind_back(self, 3.0, Vector3(0, 1.0, 0.1), _change)
	_show()


func capture() -> Variant:
	return {"deep": is_deep, "knocks": knocks, "loaded": is_loaded}


func restore(state: Variant) -> void:
	is_deep = state.deep
	knocks = int(state.knocks)
	is_loaded = state.loaded
	_show()


## Rolls the cart along its rails: against the wall, or on into the dark.
func push() -> void:
	if _busy or is_gone:
		return
	_busy = true
	knocks += 1
	is_loaded = false
	_load.visible = false
	sound("haunted_under_gate", Vector3(0, 0.2, START), -16.0, 0.6)
	var roll := create_tween()
	if is_deep:
		_body.collision_layer = 0
		roll.tween_property(_cart, ^"position:z", -1.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await roll.finished
		_cart.visible = false
		is_gone = true
		_busy = false
		for i: int in 4: # Going away, down a hill that is not there.
			sound("haunted_under_gate", Vector3(0, 0.4, -1.0 - i * 3.0), -14.0 - i * 5.0, 0.6 + 0.05 * i)
			await get_tree().create_timer(1.1).timeout
		Captions.say(self, "It goes a long way.")
		fact("haunted_mine")
		return
	roll.tween_property(_cart, ^"position:z", WALL, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await roll.finished
	sound("haunted_under_lid_knock", Vector3(0, 0.4, 0.1), -2.0, 1.2)
	var back := create_tween()
	back.tween_property(_cart, ^"position:z", START, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Captions.say(self, "A wall. Naturally.")
	await back.finished
	_busy = false


func _on_touched(_player: Player) -> void:
	if is_deep:
		sound("haunted_under_water", Vector3(0, 1.0, -3.0), -16.0, 0.6)
		Captions.say(self, "Your hand goes in to the wrist. It is raining in there.")
	else:
		knocks += 1
		sound("haunted_under_lid_knock", Vector3(0, 1.2, 0.1), -14.0, 1.5)
		Captions.say(self, "Paint, and still tacky. The shadows are very well done.")


## Only while nobody looks.
func _change() -> void:
	if not HauntedUnder.near(self, 14.0):
		return
	if is_gone:
		is_gone = false
		is_loaded = true
		_cart.position.z = START
		_cart.visible = true
		_body.collision_layer = 1
		_show()
		sound("haunted_under_gate", Vector3(0, 0.3, 0.5), -14.0, 0.7)
	elif knocks > 0 and not is_deep and not _busy:
		is_deep = true
		_show()


func _show() -> void:
	_painting.set_shader_parameter(&"truth", 1.0 if is_deep else 0.0)
	_load.visible = is_loaded


func _build_cart() -> void:
	var wood := "haunted_boards"
	for side: float in [-1.0, 1.0]:
		var plank := box(Vector3(0.03, 0.42, 0.8), Vector3(side * 0.27, 0.47, 0), wood, _cart)
		plank.rotation.z = -side * 0.12
		var end := box(Vector3(0.54, 0.42, 0.03), Vector3(0, 0.47, side * 0.385), wood, _cart)
		end.rotation.x = side * 0.06
		for z: float in [-0.24, 0.24]:
			var wheel := cylinder(0.1, 0.035, Vector3(side * 0.24, 0.13, z), "haunted_iron", _cart)
			wheel.rotation.z = PI / 2.0
		box(Vector3(0.012, 0.43, 0.05), Vector3(side * 0.29, 0.47, 0.28), "haunted_iron", _cart).rotation.z = -side * 0.12
		box(Vector3(0.012, 0.43, 0.05), Vector3(side * 0.29, 0.47, -0.28), "haunted_iron", _cart).rotation.z = -side * 0.12
	box(Vector3(0.5, 0.04, 0.78), Vector3(0, 0.25, 0), wood, _cart)
	box(Vector3(0.12, 0.08, 0.86), Vector3(0, 0.19, 0), "haunted_iron", _cart)
	_load = pivot(Vector3(0, 0.6, 0), _cart)
	for i: int in 12:
		var lump := ball(0.08, Vector3(sin(i * 2.4) * 0.17, 0.03 * sin(i * 5.0), cos(i * 1.7) * 0.27), "haunted_under_coal", _load)
		lump.scale = Vector3(1, 0.7, 1.2)
	box(Vector3(0.19, 0.002, 0.13), Vector3(0, 0.09, 0.05), "#e2d6b8 r0.9", _load).rotation = Vector3(0.1, 0.3, 0)
	var note := words("Much obliged.\nSend the other cart.", 0.022, Vector3(0, 0.093, 0.05), Color("2a2430"), "hand", _load)
	note.rotation = Vector3(-PI / 2.0 + 0.1, 0.3, 0)
