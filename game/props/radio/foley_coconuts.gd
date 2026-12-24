extends RadioFoley
## Two halves of a coconut and a tray of gravel: any horse you like.

const GAITS: Array[String] = ["walk", "trot", "gallop"]
## When each hoof lands, in seconds.
const BEATS: Dictionary[String, Array] = {
	"walk": [0.0, 0.42, 0.84, 1.26, 1.68, 2.1],
	"trot": [0.0, 0.1, 0.36, 0.46, 0.72, 0.82, 1.08, 1.18, 1.44, 1.54],
	"gallop": [0.0, 0.12, 0.24, 0.52, 0.64, 0.76, 1.04, 1.16, 1.28, 1.56, 1.68, 1.8, 2.08, 2.2],
}

var _shells: Array[Node3D] = []
var _gait := 0
var _handle: Interactable


func effects() -> PackedStringArray:
	return ["coconuts:walk", "coconuts:trot", "coconuts:gallop"]


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var shell := pivot(Vector3(side * 0.085, 0.032, 0.0))
		var outline: Array[Vector2] = [Vector2(0.046, 0.0), Vector2(0.058, 0.0), Vector2(0.063, 0.018), Vector2(0.058, 0.042), Vector2(0.04, 0.062), Vector2(0.016, 0.071), Vector2(0, 0.072)]
		lathe(outline, Vector3.ZERO, "#5a3c26 r0.95", shell)
		var flesh: Array[Vector2] = [Vector2(0, 0.055), Vector2(0.03, 0.045), Vector2(0.046, 0.012), Vector2(0.047, -0.0005), Vector2(0.056, -0.0005)]
		lathe(flesh, Vector3.ZERO, "#efe6d2 r0.7", shell)
		for i: int in 3: # The three eyes of a coconut.
			ball(0.006, Vector3(sin(TAU * i / 3.0) * 0.016, 0.068, cos(TAU * i / 3.0) * 0.016), "#2c1c12 r1", shell)
		fuse(shell)
		_shells.append(shell)
	_handle = handle("", Vector3(0.44, 0.2, 0.32), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		try_out("coconuts:" + GAITS[_gait])
		_gait = (_gait + 1) % GAITS.size()
		_describe())
	add_card(Vector3(0, 0.005, 0.185))
	_describe()


func perform(effect: String) -> void:
	super(effect)
	var beats: Array = BEATS[effect.get_slice(":", 1)]
	for i: int in beats.size():
		_hop(_shells[i % 2], float(beats[i]), 0.045 if beats.size() < 8 else 0.03)


func _hop(shell: Node3D, at: float, height: float) -> void:
	var tween := create_tween()
	tween.tween_interval(at + 0.001)
	tween.tween_property(shell, "position:y", 0.032 + height, 0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(shell, "position:y", 0.032, 0.045).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		sound("radio_hoof", shell.position, 0.0, (0.94 if shell == _shells[0] else 1.06) * randf_range(0.97, 1.03)))


func _describe() -> void:
	_handle.prompt = "Make the horse " + GAITS[_gait]
