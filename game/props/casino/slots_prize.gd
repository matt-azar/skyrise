class_name CasinoSlotsPrize
extends Prop
## The platform under the prize car. A button sends it once around, and the car belongs to
## whoever stops three comets on the Comet.

const RADIUS := 2.98
const RISE := 0.12
const POST := Vector3(2.35, 0, 2.35)
const SECONDS := 26.0

var won := false

var _plate: MeshInstance3D
var _left := 0.0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_plate = lathe([Vector2(RADIUS - 0.14, RISE + 0.002), Vector2(0.0001, RISE + 0.002)], Vector3.ZERO, "#7c1e26 r0.85")
	var rays := SurfaceTool.new() # Something to see it turn by.
	rays.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 16:
		var ray := PackedVector2Array([Vector2(-0.05, 0.9), Vector2(0.05, 0.9), Vector2(0.004, 2.7 if i % 2 == 0 else 2.2), Vector2(-0.004, 2.7 if i % 2 == 0 else 2.2)])
		rays.append_from(Shapes.loose(Shapes.prism(ray, 0.004, null)), 0, Transform3D(Basis(Vector3.UP, TAU * i / 16.0) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, RISE + 0.003, 0)))
	rays.set_material(Blocks.material("#d9a441 r0.4 m0.5"))
	part(rays.commit(), Vector3.ZERO, _plate)
	var rim := PackedVector3Array()
	for i: int in 96:
		var way := Vector2.from_angle(TAU * i / 96.0) * (RADIUS + 0.004)
		rim.append(Vector3(way.x, RISE * 0.55, way.y))
	CasinoBulbs.at(self, rim, CasinoBulbs.AMBER, 2.0, 0.018)
	cylinder(0.03, 0.02, POST + Vector3(0, 1.075, 0), "#ff7a3c g1.5")
	_hum = loop("loop_garage_lift", Vector3.ZERO, -24.0, 14.0)
	handle("Turn the platform", Vector3(0.2, 0.2, 0.2), POST + Vector3(0, 1.08, 0), _start)
	remember()
	set_physics_process(false)
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.news.connect(_hear))


func _hear(what: StringName, about: Dictionary) -> void:
	if what != &"slots_jackpot" or about.get("name", "") != "The Comet" or won:
		return
	won = true
	get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
		Captions.say(self, "The car is yours too. Getting it down from level 61 is your affair.", 6.0))


func _start(_player: Player) -> void:
	var car := _car()
	if car != null and car.occupied():
		Captions.say(self, "Not while somebody is in it.")
		return
	sound("button", POST + Vector3(0, 1.08, 0), -6.0)
	if won:
		Captions.say(self, "It's yours. Have a good look.", 3.0)
	if _left <= 0.0:
		_left = SECONDS
		_hum.play()
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	var car := _car()
	if car != null and car.occupied(): # It waits for whoever got in.
		return
	# Slow at both ends, and exactly one turn in all.
	var before := smoothstep(0.0, 1.0, 1.0 - _left / SECONDS)
	_left = maxf(_left - delta, 0.0)
	var turn := (smoothstep(0.0, 1.0, 1.0 - _left / SECONDS) - before) * TAU
	_plate.rotate_y(turn)
	if car != null:
		var from := car.global_position - global_position
		car.park(Transform3D(Basis(Vector3.UP, turn) * car.global_basis, global_position + from.rotated(Vector3.UP, turn)))
	if _left <= 0.0:
		_hum.stop()
		set_physics_process(false)


func _car() -> GarageCar:
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		if (node as Node3D).global_position.distance_to(global_position) < 1.5:
			return node as GarageCar
	return null


func capture() -> Dictionary:
	return {"won": won}


func restore(state: Dictionary) -> void:
	won = bool(state.get("won", false))
