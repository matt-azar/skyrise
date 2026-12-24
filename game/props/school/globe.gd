extends Prop
## A globe on a stand. Spin it, then put a finger on it.

const RADIUS := 0.165
const MIDDLE := Vector3(0, 0.27, 0)
const FINGER := 0.45 # Radians up from the equator.
## Longitudes, west to east, and what is under a finger at about 25 degrees north.
const PLACES: Array[Array] = [[-180, "The Pacific Ocean."], [-114, "Mexico."], [-97, "The Gulf of Mexico."], [-80, "The Atlantic Ocean."], [-40, "Osmere."], [-22, "The Atlantic Ocean."], [-16, "The Sahara."], [34, "Arabia."], [60, "The Arabian Sea."], [68, "India."], [92, "Burma."], [98, "China."], [122, "The Pacific Ocean."]]

var speed := 0.0
var _ball: Node3D
var _handle: Interactable
var _whirr: AudioStreamPlayer3D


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
	sound("school_hop", MIDDLE, -16.0, 1.5)
	Captions.say(self, place(under_finger()))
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
