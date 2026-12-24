extends Prop
## A globe on a stand. Spin it, then put a finger on it.

const RADIUS := 0.165
const MIDDLE := Vector3(0, 0.27, 0)
const FINGER := 0.45 # Radians up from the equator.
const OSMERE := -31.0
## Longitudes, west to east, and what is under a finger at about 25 degrees north.
const PLACES: Array[Array] = [[-180, "Nothing but ocean."], [-114, "Mexico. Warm."], [-97, "The Gulf. Your finger is wet."], [-80, "Ocean."], [-40, "Osmere."], [-22, "Ocean, and one ship."], [-16, "The Sahara. Sand gets everywhere."], [34, "A desert, with roads."], [60, "Sea."], [68, "India. It's morning there."], [92, "Mountains."], [98, "Forest, and rain."], [122, "Ocean."], [170, "Nothing but ocean."]]

var speed := 0.0
var _ball: Node3D
var _handle: Interactable
var _whirr: AudioStreamPlayer3D
var _tries := 0


func _ready() -> void:
	set_process(false)
	var tilt := pivot(MIDDLE)
	tilt.rotation.z = -0.41
	_ball = pivot(Vector3.ZERO, tilt)
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 40
	mesh.rings = 20
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(SchoolKit.FOLDER + "globe.webp") as Texture2D
	skin.roughness = 0.35
	mesh.material = skin
	part(mesh, Vector3.ZERO, _ball)
	_ball.rotation.y = 1.9
	_handle = handle("Spin the globe", Vector3(0.36, 0.4, 0.36), MIDDLE, func(_player: Player) -> void: touch())


func touch() -> void:
	if absf(speed) < 0.35:
		speed = randf_range(7.0, 10.0)
		if _whirr == null:
			_whirr = loop("loop_school_globe", MIDDLE, -14.0)
		_whirr.play()
		_handle.prompt = "Put a finger on it"
		set_process(true)
		return
	speed = 0.0
	_tries += 1
	if _tries % 3 == 2: # It has a way of being there.
		_ball.rotation.y -= deg_to_rad(OSMERE - under_finger())
	sound("school_hop", MIDDLE, -16.0, 1.5)
	Captions.say(self, place(under_finger()) + (" Again." if _tries > 4 and absf(under_finger() - OSMERE) < 9.0 else ""))
	_rest()


## The longitude facing whoever stands in front.
func under_finger() -> float:
	var way := _ball.global_basis.inverse() * (global_basis * Vector3(0, sin(FINGER), cos(FINGER)))
	return wrapf(rad_to_deg(atan2(way.x, way.z)) - 180.0, -180.0, 180.0)


static func place(longitude: float) -> String:
	var found := ""
	for spot: Array in PLACES:
		if longitude >= float(spot[0]):
			found = spot[1]
	return found


func _rest() -> void:
	set_process(false)
	speed = 0.0
	if _whirr != null:
		_whirr.stop()
	_handle.prompt = "Spin the globe"


func _process(delta: float) -> void:
	_ball.rotation.y += speed * delta
	speed *= exp(-0.42 * delta)
	_whirr.pitch_scale = clampf(speed / 8.0, 0.3, 1.3)
	_whirr.volume_db = linear_to_db(clampf(speed / 30.0, 0.01, 0.3))
	if speed < 0.12:
		_rest()
