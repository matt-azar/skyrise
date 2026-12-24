class_name RewindBench
extends Prop
## Two spindles and a crank, for winding a film back to its beginning before
## anybody can show it again.

const HEIGHT := 1.13
const APART := 0.4
const LONG := 26.0 # Turns of the crank from one end to the other.

## How much of the film is on the right-hand spool, from 0 to 1.
var wound := 0.12

var winder: RewindBenchStation

var _spools: Array[Node3D] = []
var _handle: Node3D
var _film: MeshInstance3D
var _ended := true


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var axle := pivot(Vector3(side * APART, HEIGHT, 0.0))
		var spool := Reels.spool(0.5)
		axle.add_child(spool)
		_spools.append(axle)
	_handle = pivot(Vector3(APART, HEIGHT, 0.045))
	cylinder(0.018, 0.05, Vector3(0, 0, 0.01), "brass", _handle).rotation.x = PI / 2.0
	rounded(Vector3(0.024, 0.15, 0.012), 0.005, Vector3(0, 0.06, 0.034), "brass", _handle)
	cylinder(0.015, 0.07, Vector3(0, 0.122, 0.07), "walnut", _handle).rotation.x = PI / 2.0
	_film = part(BoxMesh.new(), Vector3.ZERO)
	(_film.mesh as BoxMesh).material = Blocks.material("#1d120d r0.3")
	winder = RewindBenchStation.new()
	winder.name = "Winder"
	winder.bench = self
	winder.position = Vector3(0, HEIGHT, 0.09)
	add_child(winder)
	Blocks.light_from_probes(self)
	_show()


## Turns the crank by some radians. Clockwise winds onto the right-hand spool.
func wind(angle: float) -> void:
	var before := wound
	wound = clampf(wound + angle / TAU / LONG, 0.0, 1.0)
	var moved := (wound - before) * TAU * LONG
	_handle.rotation.z -= moved
	# The fuller spool turns more slowly.
	for i: int in 2:
		var full := wound if i == 1 else 1.0 - wound
		_spools[i].rotation.z -= moved * lerpf(1.6, 0.75, full)
	var end := wound <= 0.0 or wound >= 1.0
	if end and not _ended:
		sound("tile", Vector3(APART, HEIGHT, 0), -8.0)
		Captions.say(self, "All the way back. Ready to show." if wound >= 1.0 else "Tail out. Now it has to be wound back.")
	_ended = end
	_show()


func _show() -> void:
	Reels.fill(_spools[0].get_child(0) as Node3D, 1.0 - wound)
	Reels.fill(_spools[1].get_child(0) as Node3D, wound)
	# The film runs along the bottom, from one spool to the other.
	var a := Vector3(-APART, HEIGHT - _radius(1.0 - wound), 0)
	var b := Vector3(APART, HEIGHT - _radius(wound), 0)
	(_film.mesh as BoxMesh).size = Vector3(a.distance_to(b), 0.0015, 0.034)
	_film.position = (a + b) / 2.0
	_film.rotation.z = (b - a).angle_to(Vector3.RIGHT) * signf(b.y - a.y)


func _radius(full: float) -> float:
	return sqrt(lerpf(0.05 * 0.05, 0.158 * 0.158, full))


func capture() -> float:
	return wound


func restore(state: float) -> void:
	wound = state
	_ended = wound <= 0.0 or wound >= 1.0
	_show()
