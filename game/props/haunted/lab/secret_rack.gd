class_name HauntedReserve
extends Prop
## One bottle in the north rack is a lever. The rack swings out from Josiah's
## private reserve.

const HINGE := Vector3(-0.72, 0, 0.72)

var is_open := false

var _door: Node3D
var _solid: StaticBody3D
var _lever: Node3D
var _use: Interactable
var _candle: HauntedFlame
var _tween: Tween


func _ready() -> void:
	remember()
	_door = pivot(HINGE)
	_build_rack()
	_solid = AnimatableBody3D.new()
	(_solid as AnimatableBody3D).sync_to_physics = false
	_door.add_child(_solid)
	Blocks.add_shape(_solid, "Shape", Vector3(1.42, 2.1, 0.24), Vector3(0.71, 1.05, -0.02))
	_lever = pivot(Vector3(0.71, 1.41, -0.1), _door)
	var lying := pivot(Vector3.ZERO, _lever)
	lying.rotation.x = PI / 2.0
	HauntedWineRack.build({"name": "First", "year": 1871, "kind": "red", "color": "#c8a050"}, lying)
	_use = handle("", Vector3(0.16, 0.16, 0.2), Vector3(0.71, 1.41, 0.16), func(_by: Player) -> void: swing(not is_open), _door)
	_candle = HauntedFlame.add_to(self, Vector3(0.36, 1.165, 0.3), 1.2, 0.6, 3.0)
	_show()


func _build_rack() -> void:
	var wood := SurfaceTool.new()
	var add := func(size: Vector3, at: Vector3) -> void: wood.append_from(Blocks.box_mesh(size, "haunted_wood"), 0, Transform3D(Basis.IDENTITY, at))
	add.call(Vector3(1.42, 2.1, 0.02), Vector3(0.71, 1.05, -0.13))
	for x: float in [0.02, 1.4]:
		add.call(Vector3(0.04, 2.1, 0.24), Vector3(x, 1.05, -0.01))
	for i: int in 11:
		add.call(Vector3(1.38, 0.018, 0.22), Vector3(0.71, 0.06 + i * 0.202, -0.01))
	for i: int in 6:
		add.call(Vector3(0.018, 2.02, 0.2), Vector3(0.71 + (i - 2.5) * 0.2, 1.06, -0.01))
	part(wood.commit(), Vector3.ZERO, _door).material_override = Blocks.material("haunted_wood")
	var glass := SurfaceTool.new()
	var end := HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0.004), Vector2(0.035, 0), Vector2(0.037, 0.01), Vector2(0.037, 0.15), Vector2(0, 0.15)]), Blocks.material("#1a2c1c r0.08"), 10)
	for column: int in 7:
		for row: int in 10:
			if column == 3 and row == 6 or (column * 5 + row * 3) % 11 == 0:
				continue
			glass.append_from(end, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.71 + (column - 3) * 0.2, 0.111 + row * 0.202, 0.075)))
	part(glass.commit(), Vector3.ZERO, _door).material_override = Blocks.material("#1a2c1c r0.08")


func swing(now: bool) -> void:
	is_open = now
	var pull := create_tween()
	pull.tween_property(_lever, ^"position:z", 0.02, 0.25).set_trans(Tween.TRANS_BACK)
	pull.tween_property(_lever, ^"position:z", -0.1, 0.35)
	sound("haunted_lab_shelf", Vector3(0, 1, 0.8), -5.0, 1.0 if now else 1.15)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(0.35)
	_tween.tween_property(_door, ^"rotation:y", deg_to_rad(-108.0) if now else 0.0, 2.3).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_show)
	_candle.lit = true
	_use.prompt = "Push the bottle back" if now else "Pull the '71"
	if now:
		Captions.say(self, "Click. The rack was waiting to be asked.")
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 6.0)
		fact("haunted_lab_reserve")


func _show() -> void:
	_door.rotation.y = deg_to_rad(-108.0) if is_open else 0.0
	_use.prompt = "Push the bottle back" if is_open else "Pull the '71"
	_candle.lit = is_open


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show()
