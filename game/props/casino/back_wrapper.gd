class_name CasinoBackWrapper
extends Prop
## A coin wrapping machine. Choose a coin, then turn the crank: it counts them into the
## glass and folds the paper over when there are enough.

const KINDS: Array[Dictionary] = [
	{"name": "nickels", "count": 40, "sum": 2, "paper": "#3f6fa8 r0.8", "coin": "#b9bcc0 r0.3 m0.9", "radius": 0.021},
	{"name": "dimes", "count": 50, "sum": 5, "paper": "#4e8a55 r0.8", "coin": "#cfd2d6 r0.25 m0.95", "radius": 0.016},
	{"name": "quarters", "count": 40, "sum": 10, "paper": "#d5792f r0.8", "coin": "#cfd2d6 r0.25 m0.95", "radius": 0.022},
	{"name": "dollars", "count": 20, "sum": 20, "paper": "#a8322c r0.8", "coin": "#dcdee0 r0.25 m0.95", "radius": 0.026},
]
const TUBE := Vector3(-0.06, 0.41, -0.04)
const TALL := 0.17
const TRAY := Vector3(0.26, 0.014, 0.06)
const ROOM := 9 # Rolls that fit the tray.
const EACH := 0.1 # Seconds for a coin.

var kind := 2
var inside := 0
var rolls: Array[int] = []
var total := 0

var _station: PropStation
var _crank: Node3D
var _coins: MultiMeshInstance3D
var _label: Label3D
var _shown: Array[MeshInstance3D] = []
var _wait := 0.0
var _folding := false


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.036, 0), Vector2(0.038, 0.012), Vector2(0.034, 0.016)], TUBE - Vector3(0, 0.02, 0), "#d9a441 r0.35 m0.6")
	art.lathe([Vector2(0.034, 0), Vector2(0.075, 0.07), Vector2(0.078, 0.075), Vector2(0.07, 0.07), Vector2(0.03, 0.005)], TUBE + Vector3(0, TALL, 0), "#d9a441 r0.35 m0.6")
	art.text("COUNT", 0.022, Vector3(-0.06, 0.3, 0.063), "#ecdcb6 r0.6", "sign")
	art.rounded(Vector3(0.09, 0.055, 0.008), 0.003, Vector3(-0.06, 0.25, 0.063), "#17130f r0.4")
	art.tube([Vector3(0.05, 0.2, -0.04), Vector3(0.09, 0.2, -0.04)], 0.014, "#d9a441 r0.35 m0.6")
	art.prism(PackedVector2Array([Vector2(0.05, 0.12), Vector2(0.24, 0.02), Vector2(0.24, 0.012), Vector2(0.05, 0.1)]), 0.07, Vector3(0, 0, 0.06), "#c9ccd0 r0.3 m0.9")
	part(art.build(), Vector3.ZERO)
	cylinder(0.031, TALL, TUBE + Vector3(0, TALL / 2.0, 0), "#d8ecf4 r0.05 a0.22")
	_label = words("0", 0.042, Vector3(-0.06, 0.25, 0.0685), Color("ffe2a4"), "typed")
	_crank = pivot(Vector3(0.095, 0.2, -0.04))
	tube([Vector3.ZERO, Vector3(0.012, 0, 0), Vector3(0.014, 0.085, 0), Vector3(0.02, 0.088, 0), Vector3(0.065, 0.088, 0)], 0.007, "chrome", _crank)
	ball(0.017, Vector3(0.066, 0.088, 0), "#c8452f r0.45", _crank)
	_coins = MultiMeshInstance3D.new()
	_coins.multimesh = MultiMesh.new()
	_coins.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_coins.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_coins)
	_station = station("Wrap a roll of coin", "", Vector3(0.62, 0.68, 0.4), Vector3(0.05, 0.34, 0), Vector3(0.08, 0.52, 0.82), Vector3(0.08, 0.26, 0))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		set_process(true)
		_tell())
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(_on_pressed)
	set_process(false)
	_fill()


func capture() -> Variant:
	return {"kind": kind, "inside": inside, "rolls": rolls, "total": total}


func restore(state: Variant) -> void:
	kind = clampi(int(state.get("kind", 2)), 0, KINDS.size() - 1)
	inside = clampi(int(state.get("inside", 0)), 0, int(KINDS[kind].count) - 1)
	total = int(state.get("total", 0))
	rolls.clear()
	for one: Variant in state.get("rolls", []):
		rolls.append(int(one))
	_fill()
	_show_rolls()


func _on_pressed(event: InputEvent) -> void:
	var way := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
	if way == 0 or _folding:
		return
	if inside > 0:
		sound("casino_back_coins", TUBE, -10.0)
	kind = posmod(kind + way, KINDS.size())
	inside = 0
	sound("click", TUBE, -8.0)
	_fill()
	_tell()


func _process(delta: float) -> void:
	if not _station.is_held() or _folding:
		return
	_crank.rotation.x += delta * TAU * 1.4
	_wait -= delta
	while _wait <= 0.0 and not _folding:
		_wait += EACH
		drop()


## One more coin.
func drop() -> void:
	inside += 1
	_place_coins()
	sound("casino_back_coin", TUBE, -14.0, randf_range(0.92, 1.08))
	if inside >= int(KINDS[kind].count):
		_fold()


func _fold() -> void:
	_folding = true
	sound("casino_back_crimp", TUBE, -4.0)
	await get_tree().create_timer(0.4, false).timeout
	inside = 0
	total += 1
	_fill()
	if rolls.size() >= ROOM:
		rolls.pop_front()
	rolls.append(kind)
	_show_rolls()
	var roll := _shown.back() as MeshInstance3D
	var home := roll.position
	roll.position = Vector3(0.08, 0.12, 0.06)
	create_tween().tween_property(roll, "position", home, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Captions.say(self, "%d %s, $%d. %s" % [KINDS[kind].count, KINDS[kind].name, KINDS[kind].sum, ["Very satisfying.", "A good, heavy sound.", "Toll would nod.", "The paper folds itself."][total % 4]], 3.0)
	fact("casino_wrapper")
	await get_tree().create_timer(0.4, false).timeout
	_folding = false
	_tell()


func _tell() -> void:
	_station.say_hint("%s, %d to a roll      [A] [D]  Change      Hold [Space]  Turn the crank" % [String(KINDS[kind].name).capitalize(), KINDS[kind].count])


func _fill() -> void:
	var one: Dictionary = KINDS[kind]
	var coin := CylinderMesh.new()
	coin.top_radius = one.radius
	coin.bottom_radius = one.radius
	coin.height = TALL / int(one.count) * 0.86
	coin.radial_segments = 14
	coin.rings = 0
	coin.material = Blocks.material(one.coin)
	_coins.multimesh.instance_count = 0
	_coins.multimesh.mesh = coin
	_coins.multimesh.instance_count = one.count
	for i: int in int(one.count):
		_coins.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, TUBE + Vector3(sin(i * 3.1) * 0.0015, TALL * (i + 0.5) / int(one.count), cos(i * 2.3) * 0.0015)))
	_place_coins()


func _place_coins() -> void:
	_coins.multimesh.visible_instance_count = inside
	_label.text = str(inside)


func _show_rolls() -> void:
	for old: MeshInstance3D in _shown:
		old.queue_free()
	_shown.clear()
	for i: int in rolls.size():
		var one: Dictionary = KINDS[rolls[i]]
		var level := 0 if i < 4 else 1 if i < 7 else 2
		var along := i - [0, 4, 7][level] as int
		var art := BowlingAssembly.new()
		art.cylinder(one.radius, 0.075, Vector3.ZERO, one.paper, Vector3(90, 0, 0), 14)
		art.cylinder(float(one.radius) * 0.8, 0.077, Vector3.ZERO, one.coin, Vector3(90, 0, 0), 14)
		var roll := part(art.build(), TRAY + Vector3(0.05 * along + 0.025 * level, 0.024 + 0.042 * level, 0))
		_shown.append(roll)
