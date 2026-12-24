extends Prop
## A tank of fish nobody can see. The food goes, and the weed parts for them.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const FLAKES := 28
const BUBBLES := 26

## Half the inside of the tank, and its middle.
@export var inside := Vector3(1.05, 0.3, 0.24)
@export var middle := Vector3(0, 1.2, 0)

var eaten := 0

var _flakes: MultiMesh
var _food: Array[Dictionary] = []
var _bubbles: MultiMesh
var _rising: Array[Vector3] = []
var _weeds: Array[Node3D] = []
var _bends: Array[float] = []
var _light: OmniLight3D
var _clock := 0.0
var _visit := 3.0
var _said := false


func _ready() -> void:
	var gone: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i: int in FLAKES:
		gone.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), middle))
		colors.append(Color(["#d9583f", "#f0b040", "#8aa040"][i % 3]))
	_flakes = Stock.boxes(self, gone, colors).multimesh
	var round_mesh := SphereMesh.new()
	round_mesh.radius = 0.5
	round_mesh.height = 1.0
	round_mesh.radial_segments = 8
	round_mesh.rings = 4
	round_mesh.material = Blocks.material("#c8f4ff r0.1 a0.5")
	_bubbles = MultiMesh.new()
	_bubbles.transform_format = MultiMesh.TRANSFORM_3D
	_bubbles.mesh = round_mesh
	_bubbles.instance_count = BUBBLES
	for i: int in BUBBLES:
		_rising.append(Vector3(inside.x * (-0.72 if i % 2 else 0.55), randf_range(-inside.y, inside.y), 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _bubbles
	node.custom_aabb = AABB(middle - inside, inside * 2)
	add_child(node)
	for i: int in 9:
		var x := -inside.x * 0.88 + inside.x * 1.76 * i / 8.0
		var weed := pivot(middle + Vector3(x, -inside.y + 0.05, (0.1 if i % 2 else -0.1)))
		var tall := 0.24 + 0.2 * fposmod(i * 0.618, 1.0)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(["#2f9a6a r0.6", "#5ab04a r0.6", "#c0568a r0.6"][i % 3]))
		for k: int in 5:
			var blade := PackedVector3Array()
			for step: int in 6:
				blade.append(Vector3(sin(k * 1.3 + step * 0.9) * 0.018 + (k - 2) * 0.012 * step / 3.0, tall * (0.7 + 0.07 * k) * step / 5.0, cos(k * 2.1) * 0.02))
			tool.append_from(Shapes.tube(blade, 0.0055, null, 5), 0, Transform3D.IDENTITY)
		part(tool.commit(), Vector3.ZERO, weed)
		_weeds.append(weed)
		_bends.append(0.0)
	_light = lamp(middle + Vector3(0, inside.y + 0.5, 0), Color("8af0ff"), 1.0, 3.0)
	loop("loop_mall_tank", middle, -14.0, 9.0).play.call_deferred()
	for side: float in [1.0, -1.0]:
		handle("Feed the fish", Vector3(0.5, 0.34, 0.24), middle + Vector3(-side * 0.55, inside.y + 0.1, side * 0.24), func(_player: Player) -> void: feed(-side * 0.55))
		handle("Tap the glass", Vector3(1.1, 0.5, 0.1), middle + Vector3(side * 0.42, -0.04, side * (inside.z + 0.04)), _tap)


## Drops a pinch of food at `x`.
func feed(x: float) -> void:
	sound("mall_kibble", middle + Vector3(x, inside.y, 0), -18.0, 1.8)
	for i: int in 9:
		if _food.size() >= FLAKES:
			return
		_food.append({"at": Vector3(x + randf_range(-0.12, 0.12), inside.y - 0.03 - randf() * 0.02, randf_range(-0.14, 0.14)), "life": randf_range(2.0, 7.5), "turn": randf() * TAU, "pull": Vector3.ZERO})
	_visit = 1.2


func _tap(_player: Player) -> void:
	sound("museum_glass_tap", middle, -5.0)
	for i: int in _bends.size():
		_bends[i] = 0.7 * signf(_weeds[i].position.x + 0.01)
	Captions.say(self, "Everyone in there goes somewhere else.")


func _process(delta: float) -> void:
	if not Stock.near(self, 11.0):
		return
	_clock += delta
	_light.light_energy = 1.0 + sin(_clock * 1.7) * 0.07 + sin(_clock * 2.9) * 0.05
	for i: int in BUBBLES:
		var at := _rising[i]
		at.y += delta * (0.16 + 0.05 * (i % 4))
		if at.y > inside.y - 0.04:
			at.y = -inside.y + 0.06
		_rising[i] = at
		var size := 0.006 + 0.004 * (i % 3)
		_bubbles.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), middle + at + Vector3(sin(at.y * 22.0 + i) * 0.02, 0, cos(at.y * 17.0 + i) * 0.02)))
	_visit -= delta
	if _visit < 0.0: # Someone swims through the weed.
		_visit = randf_range(1.5, 5.0)
		_bends[randi() % _bends.size()] = randf_range(0.25, 0.5) * [-1.0, 1.0].pick_random()
	for i: int in _weeds.size():
		_bends[i] = lerpf(_bends[i], 0.0, 1.0 - exp(-1.4 * delta))
		_weeds[i].rotation.z = _bends[i] + sin(_clock * 0.9 + i) * 0.05
	_sink(delta)


func _sink(delta: float) -> void:
	var left: Array[Dictionary] = []
	for flake: Dictionary in _food:
		flake.life -= delta
		var at: Vector3 = flake.at
		at.y = maxf(at.y - delta * 0.045, -inside.y + 0.07)
		at.x += sin(_clock * 1.5 + flake.turn) * delta * 0.02
		if flake.life < 0.35: # Someone has it, and turns away with it.
			if flake.pull == Vector3.ZERO:
				flake.pull = Vector3(randf_range(-1, 1), randf_range(-0.2, 0.4), randf_range(-0.2, 0.2)).normalized()
				sound("mall_nibble", middle + at, -16.0, randf_range(0.8, 1.5))
			at += flake.pull * delta * 0.4
		flake.at = at.clamp(-inside * 0.95, inside * 0.95)
		if flake.life > 0.0:
			left.append(flake)
		else:
			eaten += 1
	if not _food.is_empty() and left.is_empty() and not _said:
		_said = true
		Facts.put("mall_east16.fed")
		Captions.say(self, "All gone. There must be about a dozen of them.")
	_food = left
	for i: int in FLAKES:
		if i < _food.size():
			var flake: Dictionary = _food[i]
			var turn := Basis.from_euler(Vector3(flake.turn + _clock, flake.turn * 2.0, _clock * 0.7))
			_flakes.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(0.012, 0.002, 0.01)), middle + (flake.at as Vector3)))
		else:
			_flakes.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), middle))
