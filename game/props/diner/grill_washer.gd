extends Prop
## The dish machine. A rack of plates slides in on the left, and out on the right, clean and hot.

const LEFT := -0.78
const RIGHT := 0.78
const RACK_Y := 0.93
const SECONDS := 7.0

var plates := 5
## 0 waits on the left, 1 is washing, 2 is clean on the right.
var stage := 0

var _rack: Node3D
var _dishes: Array[MeshInstance3D] = []
var _doors: Array[Node3D] = []
var _rack_use: Interactable
var _steam: MultiMesh
var _rush: AudioStreamPlayer3D
var _left := 0.0


func _ready() -> void:
	remember()
	_rack = pivot(Vector3(LEFT, RACK_Y, 0))
	var made := BowlingAssembly.new()
	const BLUE := "#3f8fa0 r0.5"
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.48, 0.05, 0.012), Vector3(0, 0.03, side * 0.234), BLUE)
		made.box(Vector3(0.012, 0.05, 0.48), Vector3(side * 0.234, 0.03, 0), BLUE)
	for i: int in 9:
		made.box(Vector3(0.006, 0.006, 0.47), Vector3((i - 4) * 0.055, 0.01, 0), BLUE)
	for i: int in 7:
		for side: float in [-1.0, 1.0]:
			made.cylinder(0.004, 0.07, Vector3((i - 3) * 0.062 + 0.02, 0.045, side * 0.07), BLUE, Vector3.ZERO, 6)
	part(made.build(), Vector3.ZERO, _rack)
	for i: int in 7:
		var plate := part(DinerGrillFood.plate_mesh(), Vector3((i - 3) * 0.062, 0.115, 0), _rack)
		plate.rotation = Vector3(0, 0, PI / 2.0 - 0.12)
		plate.set_instance_shader_parameter(&"done", Vector2(-1, -1))
		_dishes.append(plate)
	for side: float in [-1.0, 1.0]:
		var door := pivot(Vector3(side * 0.335, 0.95, 0))
		rounded(Vector3(0.018, 0.42, 0.56), 0.008, Vector3(0, 0.21, 0), "#c3c8cb r0.3 m0.85", door)
		_doors.append(door)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.8)
	quad.center_offset = Vector3(0, 0.4, 0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/diner/grill_smoke.gdshader")
	quad.material = paint
	_steam = MultiMesh.new()
	_steam.transform_format = MultiMesh.TRANSFORM_3D
	_steam.use_custom_data = true
	_steam.mesh = quad
	_steam.instance_count = 3
	for i: int in 3:
		_steam.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3([-0.4, 0.4, 0.78][i], [1.1, 1.1, 0.98][i], 0)))
		_steam.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_steam.custom_aabb = AABB(Vector3(-1, 0.9, -0.4), Vector3(2, 1.1, 0.8))
	var clouds := MultiMeshInstance3D.new()
	clouds.multimesh = _steam
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	_rush = loop("loop_diner_grill_washer", Vector3(0, 1.1, 0), -9.0, 14.0)
	_rack_use = handle("", Vector3(0.52, 0.3, 0.54), Vector3(0, 0.13, 0), _use, _rack)
	set_process(false)
	_show()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var dish := hands.item as DinerDish
	if stage == 0 and dish != null:
		if not dish.data.get("eaten", false):
			Captions.say(self, "There's food on that.")
			return
		if plates >= _dishes.size():
			Captions.say(self, "The rack is full. Push it in.")
			return
		plates += 1
		hands.discard()
		sound("diner_grill_china", _rack.position, -7.0)
		_show()
		return
	if stage == 0:
		stage = 1
		_left = SECONDS
		sound("diner_grill_rack", _rack.position, -6.0)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_doors[0], "position:y", 1.36, 0.25)
		move.tween_property(_rack, "position:x", 0.0, 0.6)
		move.tween_property(_doors[0], "position:y", 0.95, 0.25)
		move.tween_callback(func() -> void:
			_rush.play()
			set_process(true))
	elif stage == 2:
		stage = 0
		plates = 3
		sound("diner_grill_china", _rack.position, -5.0)
		_rack.position.x = LEFT
		_steam.set_instance_custom_data(2, Color(0, 0, 0, 0))
		Captions.say(self, "Clean ones on the shelf. There are more. There are always more.")
	_show()


func _process(delta: float) -> void:
	_left -= delta
	for i: int in 2:
		_steam.set_instance_custom_data(i, Color(0.35, 0, 0, 0))
	if _left > 0.0:
		return
	set_process(false)
	_rush.stop()
	stage = 2
	sound("diner_grill_rack", _rack.position, -6.0, 1.1)
	_steam.set_instance_custom_data(0, Color(0, 0, 0, 0))
	_steam.set_instance_custom_data(1, Color(0, 0, 0, 0))
	_steam.set_instance_custom_data(2, Color(0.5, 0, 0, 0))
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_doors[1], "position:y", 1.36, 0.2)
	move.tween_property(_rack, "position:x", RIGHT, 0.6)
	move.tween_property(_doors[1], "position:y", 0.95, 0.25)
	_show()


func _show() -> void:
	for i: int in _dishes.size():
		_dishes[i].visible = i < plates
	_rack_use.enabled = stage != 1
	_rack_use.prompt = "Push the rack in" if stage == 0 else "Put the clean plates away"


func capture() -> Variant:
	return {"plates": plates, "stage": 2 if stage == 1 else stage}


func restore(state: Variant) -> void:
	plates = clampi(int((state as Dictionary).get("plates", 5)), 0, _dishes.size())
	stage = int((state as Dictionary).get("stage", 0))
	_rack.position.x = RIGHT if stage == 2 else LEFT
	_show()
