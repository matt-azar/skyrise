extends Prop
## One of B16's five boilers. Its two fire doors open, and coal thrown in makes the fire flare.

const FIRE := preload("res://game/props/basement/plant/fire.gdshader")
const DOOR := "res://art/models/inferno_b16/door.glb"
const AT: Array[float] = [-0.8, 0.8]
const HIGH := 1.32
const MOUTH := Vector2(0.76, 0.6)

@export var number := 1

var _open: Array[bool] = [false, false]
var _hinges: Array[Node3D] = []
var _doors: Array[Interactable] = []
var _feeds: Array[Interactable] = []
var _fires: Array[ShaderMaterial] = []


func _ready() -> void:
	remember()
	var leaf := load(DOOR) as PackedScene
	for side: int in 2:
		var look := ShaderMaterial.new()
		look.shader = FIRE
		look.set_shader_parameter(&"strength", 0.5 + 0.07 * ((number * 3 + side) % 5))
		_fires.append(look)
		_furnace(AT[side], look)
		var out := -1.0 if side == 0 else 1.0
		var hinge := pivot(Vector3(AT[side] + out * 0.42, HIGH, 0.145))
		var door := leaf.instantiate() as Node3D
		door.scale = Vector3(-out, 1, 1)
		hinge.add_child(door)
		Blocks.light_from_probes(door)
		_hinges.append(hinge)
		_doors.append(handle("Open the fire door", Vector3(0.84, 0.68, 0.12), Vector3(-out * 0.42, 0, 0), func(_player: Player) -> void: _swing(side, not _open[side]), hinge))
		var mouth := handle("Throw in the coal", Vector3(MOUTH.x, MOUTH.y, 0.08), Vector3(AT[side], HIGH, 0.05), func(_player: Player) -> void: _feed(side))
		mouth.enabled = false
		mouth.collision_layer = 0
		_feeds.append(mouth)
	PlantKit.dial(self, Vector3(-1.2, 2.62, 0.1), 0.19, "STEAM", [0, 50, 100, 150, 200], Vector2(0.6, 0.8)).show_value(0.62 + 0.03 * (number % 4))
	words("No. %d" % number, 0.1, Vector3(0, 2.0, 0.083), Color("c9a45c"), "deco").visibility_range_end = 18.0
	_swing(0, number in [2, 5], true)
	_swing(1, number in [2, 3], true)


func capture() -> Variant:
	return _open.duplicate()


func restore(state: Variant) -> void:
	for side: int in 2:
		_swing(side, bool(state[side]), true)


func _process(_delta: float) -> void:
	if (Engine.get_process_frames() + number) % 15 != 0:
		return
	var carried := Hands.carried(self)
	var loaded := Hands.has(self, "plant_coal") or (carried is PlantShovel and (carried as PlantShovel).full)
	for side: int in 2:
		_feeds[side].enabled = loaded and _open[side]
		_feeds[side].collision_layer = _doors[side].collision_layer if _feeds[side].enabled else 0


## The inside: a bed of coals with fire over it, and brick round it that the fire lights.
func _furnace(x: float, look: ShaderMaterial) -> void:
	var back := QuadMesh.new()
	back.size = Vector2(MOUTH.x, MOUTH.y)
	back.material = look
	part(back, Vector3(x, HIGH, -0.42))
	const HOT := "#3a1206 r0.9"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.04, MOUTH.y, 0.46), Vector3(x + side * MOUTH.x / 2.0, HIGH, -0.2), HOT)
		box(Vector3(MOUTH.x, 0.04, 0.46), Vector3(x, HIGH + side * MOUTH.y / 2.0, -0.2), "inferno_b16_glow" if side < 0.0 else HOT)


func _swing(side: int, now: bool, instant := false) -> void:
	_open[side] = now
	_doors[side].prompt = "Close the fire door" if now else "Open the fire door"
	var turn := (-1.95 if side == 0 else 1.95) if now else 0.0
	if instant:
		_hinges[side].rotation.y = turn
		return
	sound("plant_door_open" if now else "plant_door_close", _hinges[side].position, -5.0)
	create_tween().tween_property(_hinges[side], "rotation:y", turn, 0.8).set_trans(Tween.TRANS_SINE)


func _feed(side: int) -> void:
	var carried := Hands.carried(self)
	if carried is PlantShovel and (carried as PlantShovel).full:
		(carried as PlantShovel).fill(false)
	elif Hands.has(self, "plant_coal"):
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).discard()
	else:
		return
	sound("plant_throw", Vector3(AT[side], HIGH, 0), -2.0, randf_range(0.93, 1.07))
	var look := _fires[side]
	var before: float = look.get_shader_parameter(&"strength")
	var flare := create_tween()
	flare.tween_property(look, "shader_parameter/strength", 1.0, 0.5)
	flare.tween_property(look, "shader_parameter/strength", minf(before + 0.08, 0.9), 9.0)
