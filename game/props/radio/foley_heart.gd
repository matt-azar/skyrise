extends RadioFoley
## A bass drum with a felt beater. Hold it and the heart gets worried.

const CALM := 62.0
const WORRIED := 138.0

var rate := CALM

var _beater: Node3D
var _skin: Node3D
var _handle: Interactable
var _due := 0.0
var _beats := 0


func effects() -> PackedStringArray:
	return ["heart:beat"]


func _ready() -> void:
	_skin = pivot(Vector3(0, 0.62, 0.17))
	cylinder(0.375, 0.006, Vector3.ZERO, "#e9dcbc r0.8", _skin).rotation.x = PI / 2.0
	words("HALFLIGHT", 0.1, Vector3(0, 0.075, 0.005), Color("9a3f1c"), "deco", _skin)
	words("PLAYERS", 0.062, Vector3(0, -0.02, 0.005), Color("1f4a4c"), "deco", _skin)
	words("dramas nightly, heard or not", 0.028, Vector3(0, -0.1, 0.005), Color("4a3a28"), "serif", _skin)
	_beater = pivot(Vector3(0.12, 0.1, 0.34))
	cylinder(0.006, 0.34, Vector3(0, 0.17, 0), "steel", _beater)
	var felt := part(Shapes.sphere(Vector3(0.085, 0.085, 0.06), Blocks.material("#f0ead8 r1")), Vector3(0, 0.36, 0), _beater)
	felt.rotation.x = 0.1
	_beater.rotation.x = 0.35
	_handle = handle("Hold for a heartbeat", Vector3(0.9, 1.0, 0.5), Vector3(0, 0.6, 0.12), func(_player: Player) -> void:
		if _beats <= 0:
			try_out("heart:beat")
			_beats = 1)
	add_card(Vector3(0, 1.055, 0.1))
	set_process(false)


func perform(effect: String) -> void:
	super(effect)
	_beats = 3
	_due = 0.0
	rate = 78.0
	set_process(true)


func _process(delta: float) -> void:
	var held := is_cranked(_handle)
	rate = clampf(rate + delta * (6.0 if held else -12.0), CALM, WORRIED)
	_due -= delta
	if _due > 0.0:
		return
	if _beats <= 0 and not held:
		rate = CALM
		set_process(false)
		return
	_beats -= 1
	_due = 60.0 / rate
	_beat()


func _beat() -> void:
	sound("radio_heartbeat", Vector3(0, 0.6, 0.2), 4.0, 0.9 + (rate - CALM) / 400.0)
	var tween := create_tween()
	for strike: float in [0.0, 0.12]:
		tween.tween_interval(strike)
		tween.tween_property(_beater, "rotation:x", -0.42, 0.05)
		tween.tween_callback(func() -> void: _skin.scale = Vector3(1.0, 1.0, 1.0) * 1.012)
		tween.tween_property(_beater, "rotation:x", 0.2, 0.06)
		tween.tween_callback(func() -> void: _skin.scale = Vector3.ONE)
	tween.tween_property(_beater, "rotation:x", 0.35, 0.12)
