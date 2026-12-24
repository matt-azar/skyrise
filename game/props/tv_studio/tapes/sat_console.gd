class_name SignalConsole
extends Prop
## The satellite console. Steer the dish over the sky chart, listen for the
## static to clear, and hold still to log what is there.

const SOURCE := &"dish"
const SPEED := 15.0
const HOLD_SECONDS := 1.4

var bearing := -40.0
var height := 40.0
var found: Array[String] = []
var strength := 0.0

var _picture: DishPicture
var _map: SkyMap
var _station: PropStation
var _needle: Node3D
var _stick: Node3D
var _hiss: AudioStreamPlayer3D
var _servo: AudioStreamPlayer3D
var _voice: Voice
var _held := 0.0
var _number := 0
var _next_number := 0.0
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	_picture = DishPicture.new()
	_map = SkyMap.new()
	var net := TvNet.of(self)
	net.add_picture(SOURCE, "Satellite", _picture)
	net.add_picture(&"skymap", "Sky chart", _map)
	for data: Array in [[&"skymap", -0.36], [SOURCE, 0.36]]:
		var screen := TvScreen.make(data[0], Vector2(0.62, 0.35))
		screen.position = Vector3(data[1], 1.08, -0.026)
		screen.rotation.x = -0.18
		add_child(screen)
	_needle = pivot(Vector3(0, 0.792, 0.15))
	_needle.rotation.x = -PI / 2.0
	box(Vector3(0.004, 0.085, 0.002), Vector3(0, 0.042, 0.004), "#b03020 r0.5", _needle)
	for i: int in DishPicture.SIGNALS.size():
		_lamps.append(ball(0.011, Vector3(-0.63 + i * 0.045, 0.79, 0.12), "#4cff7a g2"))
	_stick = pivot(Vector3(0.42, 0.785, 0.24))
	cylinder(0.05, 0.02, Vector3.ZERO, "#0f1013 r0.4", _stick)
	cylinder(0.009, 0.1, Vector3(0, 0.05, 0), "chrome", _stick)
	ball(0.022, Vector3(0, 0.11, 0), "#c9652a r0.35", _stick)
	_station = station("Search for signals", "", Vector3(1.4, 0.5, 0.5), Vector3(0, 1.0, 0.15), Vector3(0, 1.36, 0.88), Vector3(0, 1.02, -0.05))
	_station.began.connect(func() -> void: _station.say_hint("[W] [A] [S] [D]  Turn the dish      [Space]  Turn it slowly      [Esc]  Step away"))
	_hiss = loop("loop_tv_snow", Vector3(0.36, 1.1, 0), -24.0, 7.0)
	_servo = loop("loop_tv_servo", Vector3(0, 0.6, -0.2), -14.0, 12.0)
	_voice = Voice.add_to(self, Vector3(0.36, 1.1, 0.0), -8.0)
	_voice.earshot = 5.0
	_look()
	FloorManager.when_complete(_place)


func capture() -> Variant:
	return {"bearing": bearing, "height": height, "found": found}


func restore(saved: Variant) -> void:
	var old := saved as Dictionary
	bearing = float(old.get("bearing", bearing))
	height = float(old.get("height", height))
	found.clear()
	for id: Variant in old.get("found", []):
		if DishPicture.SIGNALS.has(String(id)):
			found.append(String(id))
	_look()
	FloorManager.when_complete(_place)


## Points the dish, in degrees east of north and above the horizon.
func point(new_bearing: float, new_height: float) -> void:
	bearing = clampf(new_bearing, -80.0, 80.0)
	height = clampf(new_height, 5.0, 82.0)
	_look()
	_place()


func _place() -> void:
	for dish: Node in get_tree().get_nodes_in_group(&"tv_dish"):
		dish.call(&"aim", bearing, height)


## Works out what the dish hears where it points now.
func _look() -> void:
	strength = 0.0
	var best := _picture.showing
	for id: String in DishPicture.SIGNALS:
		var here := DishPicture.strength_at(id, bearing, height)
		if here > strength:
			strength = here
			best = id
	if best != _picture.showing:
		_picture.showing = best
		_picture.clock = 0.0
		_held = 0.0
	_picture.strength = strength
	_map.bearing = bearing
	_map.height = height
	_map.strength = strength
	_map.found = found
	_map.note = "" if strength < 0.05 else "SIGNAL %d%%" % roundi(strength * 100.0) if strength < 0.85 else String(DishPicture.SIGNALS[_picture.showing].title).to_upper()
	for i: int in _lamps.size():
		_lamps[i].visible = i < found.size()


func _process(delta: float) -> void:
	var push := _station.stick()
	var moving := push.length() > 0.1
	if moving:
		var pace := SPEED * (0.3 if Input.is_action_pressed(&"fire") else 1.0)
		point(bearing + push.x * pace * delta / maxf(cos(deg_to_rad(height)), 0.35), height - push.y * pace * delta)
	_stick.rotation = Vector3(push.y * 0.35, 0, -push.x * 0.35)
	if moving != _servo.playing:
		if moving:
			_servo.play()
		else:
			_servo.stop()
	var shake := sin(Time.get_ticks_msec() * 0.013) * 0.03
	_needle.rotation.z = lerpf(_needle.rotation.z, lerpf(0.9, -0.9, clampf(strength + shake, 0.0, 1.0)), 1.0 - exp(-7.0 * delta))
	var near := _station.in_use()
	if near != _hiss.playing:
		if near:
			_hiss.play()
		else:
			_hiss.stop()
	_hiss.volume_db = lerpf(-16.0, -48.0, strength)
	if near and strength > 0.85 and not moving:
		_held += delta
		if _held > HOLD_SECONDS and not _picture.showing in found:
			_log(_picture.showing)
	elif moving:
		_held = 0.0
	if _picture.showing == "numbers" and strength > 0.6 and near:
		_next_number -= delta
		if _next_number <= 0.0 and not _voice.is_speaking():
			_voice.speak("tv_tapes/numbers_%d" % (_number % 6 + 1))
			_number += 1
			_next_number = 4.5


func _log(id: String) -> void:
	found.append(id)
	sound("right", Vector3(0, 1.0, 0), -10.0)
	fact("signal:" + id)
	Captions.say(self, String(DishPicture.SIGNALS[id].log), 5.0)
	if found.size() == DishPicture.SIGNALS.size():
		Captions.say(self, "That is all of them. Joined up, they make a shape you know.", 6.0)
	_look()
