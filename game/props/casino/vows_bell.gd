extends CasinoVowsProp
## The chapel's bell and its rope. Anybody may ring it. After a wedding it counts.

const TOP := Vector3(0, 3.5, 0)
const SWINGS := 3.4

var _bell: Node3D
var _rope: Node3D
var _since := 99.0
var _force := 0.0


func _ready() -> void:
	_bell = pivot(TOP)
	lathe([Vector2(0.2, -0.42), Vector2(0.215, -0.41), Vector2(0.17, -0.3), Vector2(0.135, -0.16), Vector2(0.1, -0.08), Vector2(0.03, -0.04), Vector2(0.03, 0.0), Vector2(0, 0.0)], Vector3.ZERO, GOLD, _bell)
	lathe([Vector2(0, -0.1), Vector2(0.09, -0.12), Vector2(0.125, -0.2), Vector2(0.19, -0.42)], Vector3.ZERO, "#6a4a20 r0.6 m0.5", _bell).scale = Vector3(-1, 1, 1)
	tube([Vector3(0, -0.08, 0), Vector3(0, -0.4, 0)], 0.008, INK, _bell)
	ball(0.035, Vector3(0, -0.41, 0), INK, _bell)
	cylinder(0.02, 0.5, Vector3.ZERO, INK, _bell).rotation.z = PI / 2.0
	merge_parts(_bell)
	_rope = pivot(Vector3(0, 0, 0.24))
	tube([Vector3(0, 3.45, 0), Vector3(0, 0.95, 0)], 0.011, "#efe2c4 r1", _rope)
	rounded(Vector3(0.05, 0.26, 0.05), 0.022, Vector3(0, 1.2, 0), "#c8452f r1", _rope)
	lathe([Vector2(0.03, -0.12), Vector2(0.026, -0.03), Vector2(0.02, 0.0), Vector2(0, 0.02)], Vector3(0, 0.95, 0), GOLD, _rope)
	merge_parts(_rope)
	words("RING FOR THEM", 0.045, Vector3(0, 1.82, -0.42), Color("ffe2a4"), "sign")
	words("AFTER, NOT BEFORE", 0.024, Vector3(0, 1.765, -0.42), Color("ffe2a4"), "sign_light")
	handle("Pull the bell rope", Vector3(0.26, 0.8, 0.26), Vector3(0, 1.2, 0.24), func(_player: Player) -> void: pull())
	set_process(false)


func pull() -> void:
	if _since < 0.5:
		return
	_force = 1.0
	_since = 0.0
	set_process(true)
	sound("moby_chapel_rope", Vector3(0, 1.3, 0.2), -12.0)
	sound("casino_vows_bell", TOP, 2.0)
	var about := notes(self)
	if bool(about.get("bell", false)):
		about["bell"] = false
		about["rung"] = int(about.get("rung", 0)) + 1
		var pair: Array = about.get("license", [0, "They", "they"])
		Captions.say(self, "For %s and %s. They heard that at the bar." % [pair[1], pair[2]], 4.5)
		Casino.win(self, "vows")
		fact("casino_vows_bell")
	elif int(about.get("rung", 0)) == 0:
		Captions.say(self, "A good bell. It would mean more after a wedding.", 3.5)


func _process(delta: float) -> void:
	_since += delta
	var left := maxf(1.0 - _since / SWINGS, 0.0)
	_bell.rotation.z = sin(_since * 5.2) * 0.62 * left * left
	_rope.position.y = -0.24 * sin(clampf(_since / 0.9, 0.0, 1.0) * PI)
	if left <= 0.0:
		_bell.rotation.z = 0.0
		set_process(false)
