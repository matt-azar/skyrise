class_name CathedralNaveFont
extends Prop
## The font. Its cover is a spire of oak as heavy as two people, hung on a chain over two pulleys,
## with a weight at the other end that makes it light enough for one hand.

const SHUT := 1.17 ## The underside of the cover, on the rim.
const LIFT := 1.0
const PULLEY := 4.21
const WEIGHT := Vector3(-1.50, 2.35, 0) ## With the cover down.
const WATER := 1.085

var is_open := false
var touches := 0

var _cover: Node3D
var _weight: Node3D
var _chain: MeshInstance3D
var _other_chain: MeshInstance3D
var _water: ShaderMaterial
var _pull: Interactable
var _dip: Interactable
var _part := 0.0
var _clock := 100.0
var _tween: Tween


func _ready() -> void:
	remember()
	_water = ShaderMaterial.new()
	_water.shader = load("res://game/props/cathedral/nave_water.gdshader") as Shader
	part(Shapes.lathe(PackedVector2Array([Vector2(0.356, 0), Vector2(0, 0.0001)]), _water, 28), Vector3(0, WATER, 0))
	_cover = pivot(Vector3(0, SHUT, 0))
	part(_spire(), Vector3.ZERO, _cover)
	_weight = pivot(WEIGHT)
	var gull := BowlingAssembly.new() # A lead sea bird, polished where it is pulled.
	gull.ball(Vector3(0.13, 0.26, 0.13), Vector3(0, -0.20, 0), "#5b6068 r0.45 m0.6")
	gull.ball(Vector3(0.075, 0.085, 0.10), Vector3(0, -0.055, 0.02), "#6d737c r0.35 m0.6")
	gull.lathe([Vector2(0.012, 0), Vector2(0, 0.05)], Vector3(0, -0.06, 0.06), "#a8843f r0.32 m0.9", Vector3(90, 0, 0), 6)
	for side: float in [-1.0, 1.0]:
		gull.ball(Vector3(0.035, 0.23, 0.10), Vector3(side * 0.06, -0.22, -0.012), "#4c5057 r0.5 m0.6", Vector3(6, 0, side * 5.0))
	gull.lathe([Vector2(0.008, 0), Vector2(0.018, 0.01), Vector2(0.018, 0.02), Vector2(0.008, 0.03)], Vector3(0, -0.02, 0), "#25272a r0.55 m0.7", Vector3.ZERO, 8)
	gull.tube([Vector3(0, -0.32, 0), Vector3(0, -0.62, 0)], 0.007, "#27468f r0.9", 6)
	gull.ball(Vector3(0.05, 0.07, 0.05), Vector3(0, -0.65, 0), "#27468f r0.95")
	part(gull.build(), Vector3.ZERO, _weight)
	_chain = _link()
	_other_chain = _link()
	_pull = handle("", Vector3(0.24, 0.75, 0.24), Vector3(0, -0.35, 0), func(_player: Player) -> void: move(not is_open), _weight)
	handle("Lift the cover", Vector3(0.7, 0.5, 0.7), Vector3(0, 0.27, 0), func(_player: Player) -> void:
		if not is_open:
			sound("cathedral_nave_cover", Vector3(0, SHUT, 0), -10.0, 1.3)
			Captions.say(self, "It won't budge by hand. The lead gull by the wall is the other end of the chain.", 4.0), _cover)
	_dip = handle("Touch the water", Vector3(0.62, 0.10, 0.62), Vector3(0, 1.13, 0), _touch)
	_carry(0.0)
	_name_things()
	set_process(false)


func _spire() -> Mesh:
	var made := BowlingAssembly.new()
	var oak := "#5a3d28 r0.6"
	made.lathe([Vector2(0, 0), Vector2(0.53, 0), Vector2(0.55, 0.03), Vector2(0.55, 0.07), Vector2(0.48, 0.10), Vector2(0.44, 0.24), Vector2(0.46, 0.27), Vector2(0.40, 0.30), Vector2(0.26, 0.50), Vector2(0.15, 0.80), Vector2(0.085, 1.10), Vector2(0.10, 1.13), Vector2(0.05, 1.17), Vector2(0, 1.17)], Vector3.ZERO, oak, Vector3(0, 22.5, 0), 8)
	for i: int in 8:
		var turn := TAU * i / 8.0
		var way := Vector3(sin(turn), 0, cos(turn))
		made.box(Vector3(0.24, 0.11, 0.012), way * 0.432 + Vector3(0, 0.165, 0), "#33231a r0.6", Vector3(-12, rad_to_deg(turn), 0))
		made.prism(PackedVector2Array([Vector2(-0.02, -0.03), Vector2(0.02, -0.03), Vector2(0.035, 0.01), Vector2(0, 0.06), Vector2(-0.035, 0.01)]), 0.012, way * 0.440 + Vector3(0, 0.16, 0), "#c79a45 r0.35 m0.9", Vector3(-12, rad_to_deg(turn), 0))
		var edge := Vector3(sin(turn + PI / 8.0), 0, cos(turn + PI / 8.0))
		for step: int in 5: # Leaves up the ridges
			var up := 0.36 + step * 0.16
			var out: float = [0.355, 0.25, 0.185, 0.135, 0.10][step]
			made.ball(Vector3(0.045, 0.06, 0.035), edge * out + Vector3(0, up, 0), "#6b4a30 r0.6", Vector3(20, rad_to_deg(turn + PI / 8.0), 0), 6)
	made.lathe([Vector2(0, 0), Vector2(0.03, 0.01), Vector2(0.05, 0.05), Vector2(0.03, 0.10), Vector2(0.045, 0.12), Vector2(0, 0.17)], Vector3(0, 1.17, 0), "#c79a45 r0.35 m0.9", Vector3.ZERO, 10)
	made.tube([Vector3(0, 1.33, 0), Vector3(0.03, 1.36, 0), Vector3(0, 1.40, 0), Vector3(-0.03, 1.36, 0), Vector3(0, 1.33, 0)], 0.006, "#25272a r0.55 m0.7", 5)
	return made.build()


func _link() -> MeshInstance3D:
	return tube([Vector3(0, 0, 0), Vector3(0, 1, 0)], 0.007, "#25272a r0.55 m0.7")


func _carry(now: float) -> void:
	_part = now
	_cover.position.y = SHUT + now * LIFT
	_weight.position.y = WEIGHT.y - now * LIFT
	var top := _cover.position.y + 1.40
	_chain.position = Vector3(0, top, 0)
	_chain.scale.y = PULLEY + 0.08 - top
	_other_chain.position = Vector3(WEIGHT.x, _weight.position.y, 0)
	_other_chain.scale.y = PULLEY + 0.08 - _weight.position.y


func move(up: bool) -> void:
	is_open = up
	_name_things()
	if _tween != null:
		_tween.kill()
	sound("cathedral_nave_chain", Vector3(WEIGHT.x, 2.0, 0), -4.0, 1.0 if up else 0.94)
	_tween = create_tween()
	_tween.tween_method(_carry, _part, 1.0 if up else 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	if not up:
		_tween.tween_callback(sound.bind("cathedral_nave_cover", Vector3(0, SHUT, 0), -6.0))


func _touch(player: Player) -> void:
	touches += 1
	var ahead := to_local(player.camera.global_position)
	var at := Vector2(ahead.x, ahead.z).limit_length(0.16)
	_water.set_shader_parameter(&"at", at)
	_clock = 0.0
	_water.set_shader_parameter(&"touched", 0.0)
	set_process(true)
	sound("cathedral_nave_drop", Vector3(at.x, WATER, at.y), -2.0, randf_range(0.93, 1.07))
	Captions.say(self, ["Cold, and very clear. Somebody drew it this morning.", "The rings go out to the stone and come back.", "Twelve rings. The last one takes its time."][mini(touches - 1, 2)], 3.5)


func _process(delta: float) -> void:
	_clock += delta
	_water.set_shader_parameter(&"clock", _clock)
	if _clock > 6.0:
		set_process(false)


func _name_things() -> void:
	_pull.prompt = "Let the cover down" if is_open else "Pull the gull down"
	_dip.enabled = is_open
	_dip.collision_layer = Interactable.LAYER if is_open else 0


func capture() -> Variant:
	return {"open": is_open, "touches": touches}


func restore(state: Variant) -> void:
	is_open = bool((state as Dictionary).get("open", false))
	touches = int((state as Dictionary).get("touches", 0))
	_carry(1.0 if is_open else 0.0)
	_name_things()
