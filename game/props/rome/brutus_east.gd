extends Prop
## The round table in the orchard, with the year's sunrises cut in it, and Casca's sword to
## point with. Three men argued here over where the east was while two others whispered.
## A bearing is counted from north, and 90 is east.

const TOP := 0.785
const IDES := 94.0 # Where the sun comes up in the middle of March.
const CAPITOL := 47.0 # As it lies from this table.
const CLOSE := 4.5
const SPEED := 55.0

var station_: PropStation
var bearing := 205.0
var is_settled := false

var _sword: Node3D
var _voice: Voice
var _dawn: OmniLight3D
var _speed := 0.0
var _said := 0
var _tween: Tween


func _ready() -> void:
	_sword = pivot(Vector3(0, TOP + 0.02, 0))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.024, -0.12), Vector2(0.024, -0.12), Vector2(0.021, 0.42), Vector2(0.0, 0.52), Vector2(-0.021, 0.42)]), 0.007, Blocks.material("#b9bcbd r0.25 m0.95")), Vector3.ZERO, _sword).rotation.x = -PI / 2.0
	part(Shapes.prism(PackedVector2Array([Vector2(-0.004, -0.1), Vector2(0.004, -0.1), Vector2(0.002, 0.4), Vector2(-0.002, 0.4)]), 0.009, Blocks.material("#7f8486 r0.4 m0.9")), Vector3.ZERO, _sword).rotation.x = -PI / 2.0
	rounded(Vector3(0.17, 0.022, 0.026), 0.009, Vector3(0, 0, 0.13), "#7a5a30 r0.42 m0.85", _sword)
	var grip := cylinder(0.014, 0.1, Vector3(0, 0, 0.192), "#3a2018 r0.8", _sword)
	grip.rotation.x = PI / 2.0
	ball(0.021, Vector3(0, 0, 0.255), "#b8923f r0.35 m0.9", _sword)
	station_ = station("Point the sword", "[A] [D]  Turn it      [Space]  “Here the sun arises”      [Esc]  Leave it", Vector3(1.1, 0.2, 1.1), Vector3(0, TOP, 0), Vector3(0, 1.86, 0.62), Vector3(0, TOP, 0.03))
	station_.pressed.connect(_pressed)
	station_.began.connect(func() -> void: set_process(true))
	station_.finished.connect(func() -> void: set_process(false))
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.8), -3.0)
	_dawn = lamp(Vector3(2.6, 1.0, 0.2), Color("ffb27a"), 0.0, 5.5)
	_dawn.visible = false
	remember()
	_show()
	set_process(false)


func capture() -> Dictionary:
	return {"bearing": bearing, "settled": is_settled}


func restore(state: Dictionary) -> void:
	bearing = float(state.get("bearing", bearing))
	is_settled = bool(state.get("settled", false))
	_show()


func _show() -> void:
	_sword.rotation.y = -deg_to_rad(bearing)


func _process(delta: float) -> void:
	var push := station_.stick().x
	_speed = move_toward(_speed, push * SPEED, delta * 90.0)
	if absf(_speed) > 0.01:
		var before := floori(bearing / 15.0)
		bearing = fposmod(bearing + _speed * delta, 360.0)
		if floori(bearing / 15.0) != before:
			sound("rome_brutus_sword", Vector3(0, TOP, 0), -24.0, randf_range(0.9, 1.15))
		_show()


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo():
		_speed = 0.0
		point()


## Holds that the sun comes up where the sword points. The others have views.
func point() -> void:
	var off := wrapf(bearing - IDES, -180.0, 180.0)
	if absf(off) <= CLOSE:
		_voice.speak("rome_brutus/sun")
		_brighten()
		var first := not is_settled
		is_settled = true
		await _voice.said
		if station_.in_use():
			Captions.say(self, "Casca was right. It was the one thing they all looked at, and nobody thanked him." if first else "The same place as last time. The sun is constant, for now.")
		return
	_said += 1
	if absf(wrapf(bearing - CAPITOL, -180.0, 180.0)) < 9.0:
		Captions.say(self, "“The high East stands, as the Capitol, directly here.” So that is the Capitol. They will all find it by the eighth hour.")
	elif off < 0.0 and off > -24.0:
		_voice.speak("rome_brutus/east")
		await _voice.said
		_voice.speak("rome_brutus/no")
	elif absf(off) > 60.0:
		Captions.say(self, ["Nobody has ever seen the sun do that.", "Decius points one way and Cinna another. Neither points there."][_said % 2])
	else:
		_voice.speak("rome_brutus/deceived")
		await _voice.said
		if station_.in_use():
			Captions.say(self, "Too far to the north. That is for April." if off < 0.0 else "Too far to the south. That is for February.")


func _brighten() -> void:
	if _tween != null:
		_tween.kill()
	_dawn.visible = true
	_tween = create_tween()
	_tween.tween_property(_dawn, ^"light_energy", 1.6, 2.5).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(3.0)
	_tween.tween_property(_dawn, ^"light_energy", 0.0, 5.0).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void: _dawn.visible = false)
