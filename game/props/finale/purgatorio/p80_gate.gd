class_name P80Gate
extends Prop
## Peter's gate: three steps, two keys, and an angel of stone over the door, who cuts the seven marks into
## the hand of whoever comes up. If nobody turns the keys, they turn by themselves.
##
## The prop stands on the threshold and faces the path. The rock round it is cut by tools/finale/land/p80.py.

signal opened

const STEP := preload("res://game/props/finale/purgatorio/p80_step.gdshader")
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
const MARBLE := "res://art/textures/hotel_marble_cream/color.jpg"
const STEP_HIGH := 0.65 / 3.0
const STEP_DEEP := 0.42
const HALF := 1.12
const WAIT := 5.5 ## Seconds on the top step before the keys turn by themselves.
const SHELF := 4.7
const SWING := 1.42

var is_open := false
var turned := 0 ## How many keys: the silver one is first.

var _doors: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _key_handles: Array[Interactable] = []
var _solid: CollisionShape3D
var _white: ShaderMaterial
var _sword: ShaderMaterial
var _is_cut := false
var _waited := 0.0


func _ready() -> void:
	remember()
	_lay_steps()
	_hang_doors()
	_seat_angel()
	if Finale.act_is_done(Finale.SHORE):
		_stand_open()


func capture() -> Dictionary:
	return {"open": is_open, "cut": _is_cut}


func restore(state: Dictionary) -> void:
	_is_cut = state.get("cut", false)
	if state.get("open", false):
		_stand_open()


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if is_open or player == null:
		return
	var at := to_local(player.global_position)
	var is_here := absf(at.x) < 1.7 and at.z > -0.3 and at.z < 1.5 and at.y > -STEP_HIGH * 2.2 and at.y < 1.5
	if not is_here or player.station != null:
		return
	if not _is_cut:
		_cut_marks(player)
	_waited += delta
	if _waited > WAIT + 3.0 * turned:
		turn_key()


func _lay_steps() -> void:
	for i: int in 3:
		var step := part(P80Shore.thing("step_%d" % i), Vector3(0, -0.65 + STEP_HIGH * i + (0.003 if i == 2 else 0.0), STEP_DEEP * (2 - i))) # The top one lies just above the rock.
		var paint := ShaderMaterial.new()
		paint.shader = STEP
		paint.set_shader_parameter(&"marble", load(MARBLE))
		paint.set_shader_parameter(&"kind", i)
		step.material_override = paint
		PurgatorioHeavens.of(self).mirror(paint)
		if i == 0:
			_white = paint
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var box_ := step.mesh.get_aabb()
		shape.size = Vector3(box_.size.x, STEP_HIGH, box_.size.z)
		solid.shape = shape
		solid.position = step.position + Vector3(0, STEP_HIGH / 2.0, box_.get_center().z)
		add_child(solid)
		# Low slopes, so that nobody has to jump.
		var slope := CollisionShape3D.new()
		var ramp := ConvexPolygonShape3D.new()
		var front := step.position.z + box_.end.z
		var wide := box_.size.x / 2.0
		var low := step.position.y
		ramp.points = PackedVector3Array([Vector3(-wide, low, front), Vector3(wide, low, front), Vector3(-wide, low, front + 0.36), Vector3(wide, low, front + 0.36),
			Vector3(-wide, low + STEP_HIGH, front), Vector3(wide, low + STEP_HIGH, front)])
		slope.shape = ramp
		add_child(slope)
	handle("Touch", Vector3(3.6, STEP_HIGH, 0.5), Vector3(0, -0.65 + STEP_HIGH / 2.0, STEP_DEEP * 2 + 0.42), _touch)


func _hang_doors() -> void:
	var bronze := FinaleFigures.stone(Color("#a67239"), 0.4, 0.45, 0.0)
	bronze.set_shader_parameter(&"shine", 1.1)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var hinge := pivot(Vector3(side * HALF, 0, -0.62))
		part(P80Shore.thing("door_l" if i == 0 else "door_r"), Vector3.ZERO, hinge).material_override = bronze
		_doors.append(hinge)
		var metal := FinaleFigures.stone(Color("#d8dce4") if i == 0 else Color("#ffb648"), 0.25, 0.3, 0.0)
		metal.set_shader_parameter(&"shine", 1.5)
		var key := pivot(Vector3(side * -0.99, 1.17, 0.11), hinge)
		part(P80Shore.thing("key_silver" if i == 0 else "key_gold"), Vector3.ZERO, key).material_override = metal
		_keys.append(key)
		var hand := handle("Turn the silver key" if i == 0 else "Turn the gold key", Vector3(0.24, 0.42, 0.34), Vector3(side * 0.13, 1.17, -0.42), func(_player: Player) -> void: turn_key())
		hand.enabled = false
		hand.collision_layer = 0
		_key_handles.append(hand)
	_solid = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF * 2.0, 3.9, 0.12)
	_solid.shape = shape
	_solid.position = Vector3(0, 1.95, -0.6)
	add_child(_solid)


func _seat_angel() -> void:
	var ash := FinaleFigures.stone(Color("#b5b0a8"), 0.8, 0.0, 0.2)
	ash.set_shader_parameter(&"rim", 0.12)
	ash.set_shader_parameter(&"seen", Vector2(0.8, 0.9))
	var angel := FinaleFigures.one("p80_porter", ash)
	angel.position = Vector3(0, SHELF + 0.52, -0.5)
	angel.rotation.x = 0.3 # He leans out, as statues do that are seen from below.
	angel.scale = Vector3.ONE * 1.1
	add_child(angel)
	for size_and_place: Array in [[Vector3(1.7, 0.42, 1.3), Vector3(0, SHELF + 0.21, -0.15)], [Vector3(0.78, 0.5, 0.5), Vector3(0, SHELF + 0.64, -0.5)]]: # What he sits on.
		var block := BoxMesh.new()
		block.size = size_and_place[0]
		part(block, size_and_place[1]).material_override = ash
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_sword = ShaderMaterial.new()
	_sword.shader = GLOW
	_sword.set_shader_parameter(&"strength", 0.0)
	var point := part(quad, Vector3(0, SHELF + 1.0, 1.6))
	point.material_override = _sword
	point.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## "Seven P's upon my forehead he described with the sword's point."
func _cut_marks(player: Player) -> void:
	_is_cut = true
	sound("finale_p80_cut", Vector3(0, SHELF, 0.8), -4.0)
	var flash := create_tween()
	flash.tween_property(_sword, "shader_parameter/strength", 2.2, 0.8)
	flash.tween_property(_sword, "shader_parameter/strength", 0.25, 3.5)
	PurgatorioMark.show_on(player, Finale.marks(), true)
	_offer_key()


func _offer_key() -> void:
	for i: int in 2:
		_key_handles[i].enabled = not is_open and i == turned
		_key_handles[i].collision_layer = Interactable.LAYER if _key_handles[i].enabled else 0


## The silver key first, then the gold one, and the door opens.
func turn_key() -> void:
	if turned > 1 or is_open:
		return
	var key := _keys[turned]
	turned += 1
	_waited = WAIT + 3.0 * turned - 2.6 if turned == 1 else 0.0
	sound("finale_p80_key", to_local(key.global_position), -3.0, 1.0 if turned == 1 else 0.88)
	var tween := create_tween()
	tween.tween_property(key, "rotation:z", -PI / 2.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	if turned == 2:
		tween.tween_interval(0.35)
		tween.tween_callback(_open)
	_offer_key()


func _open() -> void:
	if is_open:
		return
	is_open = true
	_offer_key()
	sound("finale_p80_doors", Vector3(0, 1.8, -0.6), 2.0)
	opened.emit()
	for i: int in 2:
		var tween := create_tween()
		tween.tween_interval(0.25 + 0.2 * i)
		tween.tween_property(_doors[i], "rotation:y", SWING * (1.0 if i == 0 else -1.0), 4.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var clear := create_tween()
	clear.tween_interval(1.9)
	clear.tween_callback(func() -> void: _solid.disabled = true)


func _stand_open() -> void:
	is_open = true
	_is_cut = true
	turned = 2
	_solid.disabled = true
	for i: int in 2:
		_doors[i].rotation.y = SWING * (1.0 if i == 0 else -1.0)
		_keys[i].rotation.z = -PI / 2.0
	_offer_key()


func _touch(player: Player) -> void:
	sound("finale_p80_touch", Vector3(0, -0.5, 1.2), -6.0)
	var from := player.camera.global_position
	var way := -player.camera.global_basis.z
	var far := (to_global(Vector3(0, -0.65 + STEP_HIGH, 0)).y - from.y) / minf(way.y, -0.05)
	_white.set_shader_parameter(&"touched_at", from + way * minf(far, 2.6))
	create_tween().tween_property(_white, "shader_parameter/touched", 0.0, 3.2).from(1.0)
	if _is_cut:
		PurgatorioMark.show_on(player, Finale.marks())
