class_name LibMapsGlobe
extends Prop
## A great globe that turns by hand, heavily, and stops where it likes. A needle on
## its brass meridian names what is under it. The stand is in
## tools/floors/lib_maps.py. `which` is "earth", Rand McNally's of 1887, or "stars",
## Croswell's of 1810 in gold on blue, seen from outside as if from beyond them.

const LEAN := 23.5
const FRICTION := 0.34
const FASTEST := 5.0
const HINT := "[Mouse] or [A D]  Turn it      [W S]  Move the needle      [Space]  Give it a push      [Esc]  Step back"

@export var which := "earth"
@export var radius := 0.55
@export var height := 0.98 ## Of its middle.

var speed := 0.0 ## Radians a second.
var turned := 0.0
var tilt := 0.0 ## Degrees of latitude under the needle.

var _places: Array = []
var _axis: Node3D
var _ball: Node3D
var _needle: Node3D
var _card: LibMapsCard
var _station: PropStation
var _rumble: AudioStreamPlayer3D
var _named := ""
var _spoken := false


func _ready() -> void:
	remember()
	_places = Building.read_json("res://data/grand_library/maps_places.json")[which]
	turned = -deg_to_rad(-74.0 if which == "earth" else 84.0)
	tilt = 41.0 if which == "earth" else 5.0
	_axis = pivot(Vector3(0, height, 0))
	_axis.rotation.z = -deg_to_rad(LEAN)
	_ball = pivot(Vector3.ZERO, _axis)
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 72
	sphere.rings = 36
	var paint := LibMaps.paint(load(LibMaps.FOLDER + "globe/%s.webp" % which), 0.1)
	paint.roughness = 0.32
	sphere.material = paint
	part(sphere, Vector3.ZERO, _ball)
	_make_meridian()
	_rumble = loop("loop_lib_maps_globe", Vector3(0, height, 0), -60.0, 7.0)
	_station = station("Turn the globe" if which == "earth" else "Turn the heavens", HINT, Vector3.ONE * radius * 1.7, Vector3(0, height, 0), Vector3(0, height + 0.24, radius + 0.82), Vector3(0, height + 0.02, 0))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_card.visible = true
		_named = ""
		set_process(true))
	_station.finished.connect(func() -> void: _card.visible = false)
	_station.pressed.connect(_press)
	_card = LibMapsCard.new(380.0)
	add_child(_card)
	var rim := radius + 0.13
	handle("Give it a push", Vector3(rim * 2.0, 0.1, rim * 2.0), Vector3(0, height - 0.08, 0), func(_player: Player) -> void: push(2.4))
	set_process(false)
	_show_turn()


func _make_meridian() -> void:
	var ring: PackedVector3Array = []
	for i: int in 49:
		ring.append(Vector3(sin(i * TAU / 48.0), cos(i * TAU / 48.0), 0) * (radius + 0.026))
	var pieces: Array[Array] = [
		[Shapes.tube(ring, 0.011, Blocks.material(Ironwork.BRASS), 8), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.016, 0), Vector2(0.02, 0.012), Vector2(0.01, 0.03), Vector2(0.014, 0.042), Vector2(0.008, 0.056), Vector2(0, 0.062)], Ironwork.BRASS), Vector3(0, radius + 0.03, 0)],
		[Ironwork.rod(Vector3(0, -radius - 0.03, 0), Vector3(0, radius + 0.03, 0), 0.008, Ironwork.BRASS), Vector3.ZERO]]
	part(Ironwork.join(pieces), Vector3.ZERO, _axis)
	# The needle's own half ring stands in front, clear of the ball.
	var front: PackedVector3Array = []
	for i: int in 25:
		var up := deg_to_rad(-90.0 + i * 7.5)
		front.append(Vector3(0, sin(up), cos(up)) * (radius + 0.03))
	part(Shapes.tube(front, 0.006, Blocks.material(Ironwork.BRASS), 8), Vector3.ZERO, _axis)
	_needle = pivot(Vector3.ZERO, _axis)
	part(Ironwork.join([
		[Ironwork.box(Vector3(0.03, 0.022, 0.022), 0.005, "#20304f r0.35 m0.5"), Vector3(0, 0, radius + 0.03)],
		[Ironwork.spun([Vector2(0.007, 0), Vector2(0.0045, 0.01), Vector2(0.0006, 0.026)], Ironwork.BRASS, 10), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, radius + 0.028))]]), Vector3.ZERO, _needle)


func capture() -> Variant:
	return [turned, tilt]


func restore(state: Variant) -> void:
	turned = state[0]
	tilt = state[1]
	speed = 0.0
	_show_turn()


func push(by: float) -> void:
	speed = clampf(speed + by, -FASTEST, FASTEST)
	sound("lib_maps_globe", Vector3(0, height, radius), -12.0)
	_spoken = _station.in_use()
	if not _rumble.playing:
		_rumble.play()
	set_process(true)


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * Settings.mouse_sensitivity
		speed = clampf(speed + by.x * 0.0035, -FASTEST, FASTEST)
		tilt = clampf(tilt - by.y * 0.05, -85, 85)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		push(2.4)


func _process(delta: float) -> void:
	if _station.in_use():
		var way := _station.stick()
		speed = clampf(speed + way.x * delta * 2.2, -FASTEST, FASTEST)
		tilt = clampf(tilt - way.y * delta * 28.0, -85, 85)
	turned = wrapf(turned + speed * delta, -PI, PI)
	speed = move_toward(speed * exp(-FRICTION * delta), 0.0, delta * 0.05)
	_show_turn()
	var loud := clampf(absf(speed) / 2.5, 0.0, 1.0)
	_rumble.volume_db = linear_to_db(loud * 0.3 + 0.0001)
	_rumble.pitch_scale = 0.7 + loud * 0.5
	if loud > 0.01 and not _rumble.playing:
		_rumble.play()
	if _station.in_use():
		_write()
	elif speed == 0.0:
		_rumble.stop()
		if not _spoken:
			_spoken = true
			Captions.say(self, "It stops at %s." % place(), 3.0)
		set_process(false)


func _show_turn() -> void:
	# On Godot's sphere the middle of the picture, longitude 0, is at -Z.
	_ball.rotation.y = turned + PI
	_needle.rotation.x = -deg_to_rad(tilt)


## Longitude and latitude under the needle, in degrees.
func under() -> Vector2:
	return Vector2(wrapf(rad_to_deg(-turned), -180, 180), tilt)


## What is under the needle, in words.
func place() -> String:
	var at := _way(under())
	var best := ""
	var near := 10.0
	for each: Array in _places:
		var away := at.angle_to(_way(Vector2(each[0], each[1])))
		if away < near:
			near = away
			best = each[2]
	if which == "stars" or near < 0.085:
		return best
	return "%d miles from %s" % [snappedi(int(near * 3959.0), 100), best]


func _way(at: Vector2) -> Vector3:
	return Vector3(sin(deg_to_rad(at.x)) * cos(deg_to_rad(at.y)), sin(deg_to_rad(at.y)), cos(deg_to_rad(at.x)) * cos(deg_to_rad(at.y)))


func _write() -> void:
	var at := under()
	var line := "%d° %s,  %d° %s" % [absi(roundi(at.y)), "N" if at.y >= 0.0 else "S", absi(roundi(at.x)), "E" if at.x >= 0.0 else "W"]
	if which == "stars":
		var hours := fposmod(at.x, 360.0) / 15.0
		line = "%d h %02d m,  %d° %s" % [int(hours), int(fmod(hours, 1.0) * 60.0), absi(roundi(at.y)), "N" if at.y >= 0.0 else "S"]
	var now := place() + line
	if now != _named:
		_named = now
		var where := place()
		_card.write(where[0].to_upper() + where.substr(1), "Rand, McNally and Co.'s globe, 1887" if which == "earth" else "William Croswell's stars, 1810", "", line)
