class_name AirportWalkway
extends Prop
## A moving walkway. It really carries the player, and anything they drop on it, from
## its -X end to its +X end. A red button at each end stops and starts it.

const SPEED := 0.78
const WIDTH := 1.0 # Of the belt.
const RAIL := 0.62 # From the middle to each side.
const WARN := 2.6 # Meters from the end.
const WARNINGS: Array[String] = ["walkway_1", "walkway_2", "walkway_1", "walkway_3", "walkway_4"]

@export var length := 11.0

var running := true
var speed := SPEED

var _belt: ShaderMaterial
var _hand: ShaderMaterial
var _gone := 0.0
var _voice: Voice
var _hum: AudioStreamPlayer3D
var _buttons: Array[Interactable] = []
var _warned := false
var _times := 0
var _on := false


func _ready() -> void:
	_build()
	remember()
	_voice = Voice.add_to(self, Vector3(length / 2.0 - 0.3, 1.1, 0), -5.0)
	_hum = loop("loop_airport_walkway", Vector3(0, 0.1, 0), -15.0, 16.0)
	_hum.unit_size = 5.0


func _build() -> void:
	_belt = _moving(0, WIDTH)
	_hand = _moving(2, 0.2)
	var half := length / 2.0
	var line := PackedVector3Array([Vector3(-half + 0.35, 0, 0), Vector3(half - 0.35, 0, 0)])
	part(AirportKit.sweep(PackedVector2Array([Vector2(-WIDTH / 2, 0.012), Vector2(WIDTH / 2, 0.012)]), line, _belt), Vector3.ZERO).name = "Belt"
	var weld := Office80Weld.new()
	for end: float in [-1.0, 1.0]:
		weld.box(Vector3(0.5, 0.016, WIDTH + 0.1), Vector3(end * (half - 0.2), 0.008, 0), AirportKit.STEEL)
		weld.box(Vector3(0.05, 0.02, WIDTH), Vector3(end * (half - 0.42), 0.01, 0), AirportKit.YELLOW)
		for groove: int in 5:
			weld.box(Vector3(0.012, 0.0175, WIDTH), Vector3(end * (half - 0.08 - groove * 0.055), 0.00875, 0), AirportKit.DARK)
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(length - 0.3, 0.2, 0.1), Vector3(0, 0.1, side * RAIL), AirportKit.STEEL)
		weld.box(Vector3(length - 0.3, 0.03, 0.012), Vector3(0, 0.215, side * RAIL), AirportKit.DARK)
		weld.box(Vector3(length - 0.5, 0.03, 0.05), Vector3(0, 0.885, side * RAIL), AirportKit.STEEL)
		# The rubber rail turns down at each end and goes back underneath.
		var path := PackedVector3Array()
		var reach := half - 0.36
		for i: int in 9:
			var a := PI / 2.0 + PI * i / 8.0
			path.append(Vector3(-reach + cos(a) * 0.3, 0.62 + sin(a) * 0.3, 0))
		path.reverse()
		for i: int in 9:
			var a := PI / 2.0 - PI * i / 8.0
			path.append(Vector3(reach + cos(a) * 0.3, 0.62 + sin(a) * 0.3, 0))
		part(_rail(path, side * RAIL), Vector3.ZERO)
		for post: float in [-1.0, 1.0]:
			weld.cylinder(0.27, 0.05, Vector3(post * reach, 0.62, side * RAIL), AirportKit.STEEL, Vector3(90, 0, 0))
			weld.box(Vector3(0.46, 0.45, 0.05), Vector3(post * (reach - 0.03), 0.4, side * RAIL), AirportKit.STEEL)
		Blocks.add_shape(self, "Side", Vector3(length - 0.1, 0.92, 0.12), Vector3(0, 0.46, side * RAIL))
	var still := part(weld.done(), Vector3.ZERO)
	still.name = "Frame"
	for side: float in [-1.0, 1.0]:
		box(Vector3(length - 1.2, 0.66, 0.012), Vector3(0, 0.55, side * RAIL), "glass")
	for end: float in [-1.0, 1.0]: # On the end that faces whoever steps on or off.
		var at := Vector3(end * (half - 0.36), 0.62, -end * (RAIL + 0.036))
		cylinder(0.06, 0.012, at, AirportKit.YELLOW).rotation.x = PI / 2.0
		cylinder(0.034, 0.04, at, "#b8231c r0.3 g0.25").rotation.x = PI / 2.0
		_buttons.append(handle("Stop the walkway", Vector3(0.22, 0.22, 0.12), at, func(_player: Player) -> void: toggle()))


func _moving(kind: int, wide: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/airport/belt.gdshader") as Shader
	material.set_shader_parameter(&"kind", kind)
	material.set_shader_parameter(&"width", wide)
	return material


## A flat rubber band that follows an upright path, with its UV along it.
func _rail(path: PackedVector3Array, z: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_hand)
	var gone := 0.0
	for i: int in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var along := (b - a).normalized()
		var out := Vector3(-along.y, along.x, 0)
		var next := gone + a.distance_to(b)
		var ways: Array[Vector3] = [out, out]
		for j: int in 2: # Smooth round the bends.
			var k := i + j
			var smooth := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
			ways[j] = Vector3(-smooth.y, smooth.x, 0)
		var section: Array[Vector2] = [Vector2(-0.04, -0.012), Vector2(-0.04, 0.014), Vector2(-0.024, 0.03), Vector2(0.024, 0.03), Vector2(0.04, 0.014), Vector2(0.04, -0.012)]
		for s: int in section.size() - 1:
			var p := section[s]
			var q := section[s + 1]
			var face := Vector2(-(q.y - p.y), q.x - p.x).normalized()
			var corners: Array[Vector3] = [a + ways[0] * p.y, a + ways[0] * q.y, b + ways[1] * q.y, b + ways[1] * p.y]
			var across: Array[float] = [p.x, q.x, q.x, p.x]
			var spots: Array[Vector2] = [Vector2(0.1 + p.x, gone), Vector2(0.1 + q.x, gone), Vector2(0.1 + q.x, next), Vector2(0.1 + p.x, next)]
			var normals: Array[Vector3] = []
			for c: int in 4:
				normals.append((ways[0 if c < 2 else 1] * face.y + Vector3.BACK * face.x).normalized())
				corners[c].z = z + across[c]
			AirportKit.quad(tool, corners, normals, spots)
		gone = next
	return tool.commit()


func toggle() -> void:
	running = not running
	sound("airport_button", _buttons[0].position, -6.0)
	sound("airport_walkway_start" if running else "airport_walkway_stop", Vector3(0, 0.2, 0), -8.0)
	_name_buttons()


func _name_buttons() -> void:
	for button: Interactable in _buttons:
		button.prompt = "Stop the walkway" if running else "Start the walkway"


func _process(delta: float) -> void:
	speed = move_toward(speed, SPEED if running else 0.0, delta * (0.5 if running else 0.9))
	var player := AirportKit.player(self)
	var near := player != null and player.global_position.distance_to(global_position) < length / 2.0 + 22.0
	if speed > 0.0 and near:
		_gone = fposmod(_gone + speed * delta, 760.0) # Whole numbers of every pattern.
		_belt.set_shader_parameter(&"gone", _gone)
		_hand.set_shader_parameter(&"gone", _gone)
	if _hum.playing != (near and speed > 0.0):
		if _hum.playing:
			_hum.stop()
		else:
			_hum.play(randf() * 2.0)
	_hum.pitch_scale = maxf(speed / SPEED, 0.05)


func _physics_process(delta: float) -> void:
	if speed <= 0.0:
		return
	var player := AirportKit.player(self)
	if player == null:
		return
	var way := global_basis.x * speed
	_on = carries(player.global_position) and player.seat == null and player.station == null
	if _on:
		player.move_and_collide(way * delta)
		var left := length / 2.0 - to_local(player.global_position).x
		if left < WARN and not _warned:
			_warned = true
			_voice.speak("airport/" + WARNINGS[_times % WARNINGS.size()])
			_times += 1
	elif _warned and absf(to_local(player.global_position).x) > length / 2.0 + 2.0:
		_warned = false
	var floors := FloorManager.containing(self)
	if floors == null or floors.floor_root == null:
		return
	for i: int in range(floors.floor_root.get_child_count() - 1, 0, -1):
		var thing := floors.floor_root.get_child(i) as Hands.Dropped
		if thing != null and carries(thing.global_position):
			thing.sleeping = false
			thing.linear_velocity = Vector3(way.x, thing.linear_velocity.y, way.z)


## Whether a point is on the belt.
func carries(point: Vector3) -> bool:
	var at := to_local(point)
	return absf(at.x) < length / 2.0 - 0.35 and absf(at.z) < RAIL and at.y > -0.05 and at.y < 0.35


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	speed = SPEED if running else 0.0
	_name_buttons()
