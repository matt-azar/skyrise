class_name RomeStreetFountain
extends Prop
## The street's fountain. It runs day and night, and it can be drunk from, or stopped
## with a thumb.

const SPOUT := Vector3(0, 0.98, 0.0)
const WATER := 0.5
const LANDS := Vector3(0, WATER, 0.3)

var _stream: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _drink: Interactable
var _time := 0.0
var _sips := 0


func _ready() -> void:
	var path: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		path.append(Vector3(0, SPOUT.y - (SPOUT.y - WATER) * t * t, SPOUT.z + (LANDS.z - SPOUT.z) * t))
	_stream = tube(path, 0.013, "#bcd2dc r0.05 a0.55")
	var thin := tube(path.slice(2), 0.021, "#dce8ee r0.05 a0.18")
	thin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 3:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.0
		torus.rings = 26
		torus.ring_segments = 4
		torus.material = Blocks.material("#cfe0e8 r0.1 a0.35")
		var ring := part(torus, LANDS + Vector3.UP * 0.004)
		ring.visibility_range_end = 12.0
		_rings.append(ring)
	var running := loop("loop_rome_street_fountain", LANDS, -9.0, 14.0)
	running.autoplay = true
	running.play()
	_drink = handle("Drink", Vector3(0.5, 0.6, 0.6), Vector3(0, 0.78, 0.26), _use)


func _process(delta: float) -> void:
	_time += delta
	for i: int in 3:
		var part_ := fmod(_time * 0.9 + i / 3.0, 1.0)
		_rings[i].scale = Vector3(0.03 + part_ * 0.17, 0.12 * (1.0 - part_), 0.03 + part_ * 0.17)
		_rings[i].transparency = part_


func _use(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		sound("rome_street_pour", LANDS, -8.0)
		Captions.say(self, "Filled to the top.")
		return
	if held != null and held.id == &"rome_cup":
		RomeStreetVessel.serve(held, "Cup of water", "#5f747c r0.06", [], ["Cold, with a little lead in it, for character.", "Cold. The street goes by, and so does the water."])
		Hands.of(player).describe()
		sound("rome_street_pour", LANDS, -8.0)
		return
	sound("slurp", LANDS, -8.0, 0.9)
	_sips += 1
	Captions.say(self, ["Cold. It came eleven miles downhill to get here.", "Colder. It tastes of the hills, and slightly of the lion.", "Any more and you’ll be part of the aqueduct."][mini(_sips - 1, 2)])
