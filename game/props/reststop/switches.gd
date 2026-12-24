extends Prop
## The switches for the big sign, on the office wall.

const NAMES: Array[String] = ["MOTEL", "VACANCY", "NO"]
const KEYS: Array[StringName] = [&"sign_motel", &"sign_vacancy", &"sign_no"]

var _levers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _lights: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in 3:
		var at := Vector3((i - 1) * 0.11, 0, 0.03)
		var lever := pivot(at)
		rounded(Vector3(0.018, 0.045, 0.018), 0.006, Vector3(0, 0, 0.018), "#e8e4d8 r0.4", lever)
		_levers.append(lever)
		words(NAMES[i], 0.022, at + Vector3(0, -0.055, -0.001), Color(0.08, 0.1, 0.1), "sign")
		_lights.append(ball(0.007, at + Vector3(0, 0.055, 0), "#ff6a28 g3 r0.3"))
		_handles.append(handle("", Vector3(0.1, 0.15, 0.07), at, func(_player: Player) -> void:
			var now := not is_on(i)
			sound("reststop_toggle", at, -6.0, 1.0 if now else 0.9)
			RestStop.of(self).put(KEYS[i], now)
			if i == 2 and now:
				Captions.say(self, "The sign outside now says NO VACANCY."))
		)
	RestStop.of(self).changed.connect(func(key: StringName) -> void:
		if key in KEYS:
			_show())
	_show()


func is_on(which: int) -> bool:
	return bool(RestStop.of(self).value(KEYS[which], which != 2))


func _show() -> void:
	for i: int in 3:
		var on := is_on(i)
		_levers[i].rotation.x = -0.5 if on else 0.5
		_lights[i].visible = on
		_handles[i].prompt = "Turn %s \"%s\"" % ["off" if on else "on", NAMES[i]]
