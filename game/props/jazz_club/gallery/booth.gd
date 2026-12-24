class_name LullGalleryBooth
extends Prop
## A telephone booth of oak and glass. Its folding door brings on the light and the fan.
## The front faces +Z. The second one's back is a way to the cellar: dial GINS and hang
## up, or lift the catch.

const LEAF := Vector3(0.52, 2.0, 0.028)
const FRONT := 0.49
const SIDE := 0.545 # The inside faces of the side walls.
const OPEN := 1.46
const OAK := "#5a3a24 r0.42"
const LIT := "#ffd9a0 g2.2"
const DARK := "#8d7a5c r0.4"

@export var second := false

var is_open := true
var phone: LullGalleryPhone
var way: LullGalleryWay

var _leaves: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _shape: CollisionShape3D
var _tween: Tween
var _light: OmniLight3D
var _dome: MeshInstance3D
var _fan: Node3D
var _whirr: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_build_door()
	_dome = part(Shapes.sphere(Vector3(0.2, 0.09, 0.2), Blocks.material(DARK)), Vector3(0.22, 2.19, -0.05))
	_light = lamp(Vector3(0.05, 1.95, 0.0), Color("ffd9a0"), 0.0, 1.9)
	_fan = pivot(Vector3(-0.2, 2.16, -0.1))
	for i: int in 4:
		var blade := pivot(Vector3.ZERO, _fan)
		blade.rotation.y = i * PI / 2.0
		box(Vector3(0.1, 0.003, 0.045), Vector3(0.065, 0, 0), "#b8924e r0.32 m0.9", blade).rotation.x = 0.4
	ball(0.018, Vector3.ZERO, "#b8924e r0.32 m0.9", _fan)
	_whirr = loop("loop_jazz_gallery_fan", _fan.position, -20.0, 4.0)
	phone = LullGalleryPhone.new()
	phone.name = "Phone"
	phone.second = second
	phone.position = Vector3(SIDE, 1.42, -0.1)
	phone.rotation.y = -PI / 2.0
	add_child(phone)
	phone.hung_up.connect(_on_hung_up)
	var seat := Seat.new()
	seat.name = "Seat1"
	seat.position = Vector3(-0.38, 0.5, -0.28)
	seat.rotation.y = PI / 2.0
	seat.size = Vector3(0.36, 0.7, 0.36)
	add_child(seat)
	var pages := Document.new()
	pages.name = "Directory"
	pages.text = "jazz_gallery/directory"
	pages.position = Vector3(0.435, 0.985, -0.1)
	pages.rotation.y = -PI / 2.0
	add_child(pages)
	if second:
		way = LullGalleryWay.new()
		way.name = "Way"
		way.width = 0.9
		way.height = 2.1
		way.material = "jazz_wood_loose"
		way.position = Vector3(0, 0, -0.635)
		way.rotation.y = PI
		add_child(way)
	_put(true, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_put(bool(state), true)


func fold(open: bool) -> void:
	sound("jazz_gallery_fold", Vector3(0, 1.1, FRONT), -8.0, 1.05 if open else 0.97)
	_put(open)


func _on_hung_up(number: String) -> void:
	if way == null or number != LullGalleryPhone.SECRET or way.is_open:
		return
	await get_tree().create_timer(0.7, false).timeout
	if is_inside_tree() and not way.is_open:
		way.open()


func _build_door() -> void:
	var from: Node3D = self
	for i: int in 2:
		var leaf := pivot(Vector3(-LEAF.x, 0.02, FRONT) if i == 0 else Vector3(LEAF.x, 0, 0), from)
		_leaves.append(leaf)
		from = leaf
		var wide := LEAF.x - 0.006
		for x: float in [0.028, wide - 0.022]:
			box(Vector3(0.05, LEAF.y, LEAF.z), Vector3(x, LEAF.y / 2.0, 0), OAK, leaf)
		for rail: Vector2 in [Vector2(0.03, 0.06), Vector2(0.74, 0.07), Vector2(LEAF.y - 0.03, 0.06)]:
			box(Vector3(wide - 0.09, rail.y, LEAF.z), Vector3(wide / 2.0, rail.x, 0), OAK, leaf)
		rounded(Vector3(wide - 0.09, 0.64, 0.014), 0.004, Vector3(wide / 2.0, 0.385, 0), "#4c301d r0.5", leaf)
		box(Vector3(wide - 0.09, 1.17, 0.005), Vector3(wide / 2.0, 1.36, 0), "glass", leaf)
		if i == 1:
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.02, 0.14, 0.02), 0.006, Vector3(0.03, 1.02, side * 0.026), "#b8924e r0.32 m0.9", leaf)
		_handles.append(handle("", Vector3(LEAF.x, LEAF.y, 0.05), Vector3(LEAF.x / 2.0, LEAF.y / 2.0, 0), func(_by: Player) -> void: fold(not is_open), leaf))
	var body := StaticBody3D.new()
	add_child(body)
	_shape = CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(LEAF.x * 2.0, LEAF.y, 0.02)
	_shape.shape = solid
	_shape.position = Vector3(0, LEAF.y / 2.0, FRONT)
	_shape.disabled = true
	body.add_child(_shape)


func _put(open: bool, instant := false) -> void:
	is_open = open
	for one: Interactable in _handles:
		one.prompt = "Shut the door" if open else "Open the door"
	if _tween != null:
		_tween.kill()
	_shape.set_deferred(&"disabled", true)
	if open:
		_power(false)
	var to := OPEN if open else 0.0
	if instant:
		_turn(to)
		_settle()
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_turn, _leaves[0].rotation.y, to, 0.6)
	_tween.tween_callback(_settle)


func _turn(angle: float) -> void:
	_leaves[0].rotation.y = angle
	_leaves[1].rotation.y = -angle * 2.0


func _settle() -> void:
	if is_open:
		return
	_power(true)
	while is_inside_tree() and _is_blocked():
		await get_tree().create_timer(0.2, false).timeout
		if is_open:
			return
	_shape.disabled = false


func _is_blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := to_local(player.global_position)
	return absf(at.x) < 0.85 and absf(at.z - FRONT) < 0.36 and absf(at.y) < 2.0


func is_lit() -> bool:
	return _light.light_energy > 0.0


func _power(on: bool) -> void:
	_light.light_energy = 0.7 if on else 0.0
	_dome.material_override = Blocks.material(LIT if on else DARK)
	set_process(on)
	if on:
		_whirr.play()
	else:
		_whirr.stop()


func _process(delta: float) -> void:
	_fan.rotation.y += delta * 21.0
