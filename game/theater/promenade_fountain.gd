class_name PromenadeFountain
extends Prop
## A marble drinking fountain. The water is colder than the building is.

const NOZZLE := Vector3(-0.09, 1.066, 0.2)
const LANDS := Vector3(0.1, 0.945, 0.26)
const RUNS := 9.0 # Seconds.

var running := 0.0

var _water: Node3D
var _ripple: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _lever: Node3D
var _use: Interactable
var _drinks := 0


func _ready() -> void:
	_water = pivot(Vector3.ZERO)
	var arc: Array[Vector3] = []
	for i: int in 11:
		var part_way := i / 10.0
		arc.append(NOZZLE.lerp(LANDS, part_way) + Vector3.UP * (part_way * (1.0 - part_way) * 0.36))
	tube(arc, 0.0052, "#d8ecf4 r0.05 a0.55", _water)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.012
	ring.outer_radius = 0.018
	ring.rings = 20
	ring.ring_segments = 5
	ring.material = Blocks.material("#d8ecf4 r0.05 a0.55")
	_ripple = part(ring, LANDS + Vector3.UP * 0.001, _water)
	_water.hide()
	_lever = pivot(Vector3(0.15, 0.985, 0.32))
	cylinder(0.02, 0.012, Vector3.ZERO, "brass", _lever)
	tube([Vector3.ZERO, Vector3(0.0, 0.012, 0.03), Vector3(0.0, 0.01, 0.07)], 0.006, "brass", _lever)
	ball(0.012, Vector3(0, 0.01, 0.075), "brass", _lever)
	ManagerParts.merge(_lever)
	_hiss = loop("loop_water_tap", LANDS, -14.0, 9.0)
	_use = handle("Turn on the fountain", Vector3(0.5, 0.36, 0.5), Vector3(0, 1.02, 0.24), _drink)
	set_process(false)
	Blocks.light_from_probes(self)


func _drink(player: Player) -> void:
	var carried := Hands.carried(self)
	if running <= 0.0:
		running = RUNS
		_water.show()
		_hiss.play()
		sound("switch", _lever.position, -12.0, 1.3)
		create_tween().tween_property(_lever, "rotation:y", 0.7, 0.15)
		set_process(true)
	if carried != null and carried.data.has("water"):
		carried.data["water"] = 1.0
		carried.data["filled"] = true
		Captions.say(self, "Filled to the top.")
		Hands.of(player).describe()
	elif running < RUNS:
		running = maxf(running, 3.0)
		sound("slurp", NOZZLE, -12.0, 1.15)
		Captions.say(self, ["Very cold. It tastes of pennies.", "Colder.", "You were not this thirsty when you came in."][mini(_drinks, 2)])
		_drinks += 1
	_use.prompt = "Take a drink"


## Only runs while the water does.
func _process(delta: float) -> void:
	running -= delta
	var time := Time.get_ticks_msec() / 1000.0
	_water.scale.y = 1.0 + sin(time * 23.0) * 0.0016
	var spread := fmod(time * 2.2, 1.0)
	_ripple.scale = Vector3(1.0 + spread * 2.4, 1.0 - spread, 1.0 + spread * 2.0)
	var carried := Hands.carried(self)
	_use.prompt = "Fill " + carried.title.to_lower() if carried != null and carried.data.has("water") else "Take a drink"
	if running <= 0.0:
		_water.hide()
		_hiss.stop()
		_use.prompt = "Turn on the fountain"
		create_tween().tween_property(_lever, "rotation:y", 0.0, 0.3)
		set_process(false)
