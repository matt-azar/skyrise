extends LabFilesInside
## An egg, not ours. Knock, and it knocks back once more than you did.

var knocks := 0
var _egg: Node3D
var _heard := 0
var _wait := 0.0
var _answer := 0
var _warm := 0.0
var _spots: StandardMaterial3D


func fill() -> void:
	straw(110, 0.12)
	_egg = crate.pivot(Vector3(0, 0.1, 0.03), self)
	var outline: Array[Vector2] = []
	for i: int in 25:
		var a := -PI / 2 + PI * i / 24
		outline.append(Vector2(cos(a) * 0.165 * (1.0 - 0.13 * sin(a)), 0.235 + sin(a) * 0.235))
	var shell := crate.part(Shapes.lathe(PackedVector2Array(outline), Blocks.material("#cfc6ae r0.35"), 32), Vector3.ZERO, _egg)
	shell.visibility_range_end = 0
	var art := BowlingAssembly.new()
	for i: int in 34: # Speckles, lying on the shell
		var a := -1.2 + 2.5 * fmod(i * 0.618, 1.0)
		var turn := i * 2.399
		var r := cos(a) * 0.165 * (1.0 - 0.13 * sin(a))
		var spot := 0.012 + 0.014 * fmod(i * 0.37, 1.0)
		var slope := rad_to_deg(asin(clampf(sin(a), -1, 1)))
		art.ball(Vector3(spot, spot * 1.2, 0.004), Vector3(sin(turn) * r, 0.235 + sin(a) * 0.235, cos(turn) * r), "#ffffff r0.5", Vector3(-slope * 0.8, rad_to_deg(turn), 0), 8)
	var spots := crate.part(art.build(), Vector3.ZERO, _egg)
	spots.visibility_range_end = 0
	_spots = LabFilesKit.own_paint(spots, Color("7a6a9a"), 0.0)
	_spots.emission = Color("b9a2ff")
	use("Knock on it", Vector3(0.34, 0.26, 0.34), Vector3(0, 0.45, 0.03), func(_player: Player) -> void:
		_heard += 1
		knocks += 1
		_wait = 1.3
		_answer = 0
		hear("lab_files_egg", -4.0, randf_range(0.97, 1.03))).name = "Shell"
	use("Warm your hands", Vector3(0.36, 0.22, 0.36), Vector3(0, 0.2, 0.04), func(_player: Player) -> void:
		_warm = 1.0
		tell("It is warmer than you are. Something in it turns over, to be nearer.")
		create_tween().tween_property(_egg, "rotation:x", 0.07, 1.2).set_trans(Tween.TRANS_SINE)).name = "Warm"


func _process(delta: float) -> void:
	if not is_seen():
		_heard = 0
		return
	_warm = move_toward(_warm, 0.0, delta * 0.35)
	_spots.emission_energy_multiplier = _warm * 1.6
	if _warm <= 0.0 and _egg.rotation.x > 0.0:
		_egg.rotation.x = move_toward(_egg.rotation.x, 0.0, delta * 0.1)
	if _heard == 0 and _answer == 0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _answer == 0:
		_answer = _heard + 1
		_heard = 0
	hear("lab_files_egg_back", 2.0, randf_range(0.95, 1.05))
	_warm = 0.7
	_egg.rotation.z = randf_range(-0.03, 0.03)
	_answer -= 1
	_wait = 0.42
	if _answer == 0:
		tell("Once more than you did.")


func capture() -> Variant:
	return knocks


func restore(state: Variant) -> void:
	knocks = int(state)
