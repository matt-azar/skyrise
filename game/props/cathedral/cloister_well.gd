extends Prop
## The well in the garden. The windlass lets the bucket down out of the light and brings it up full.

const TOP := 1.12
const DEEP := 5.2 # How far the rope pays out. Below the rim the bucket only seems to go so far.
const BEAM := 1.56

var full := false

var _bucket: Node3D
var _water: MeshInstance3D
var _rope: MeshInstance3D
var _drum: Node3D
var _out := 0.0 # How much rope is out, from 0 to 1.
var _busy := false
var _crank: Interactable
var _drink: Interactable
var _turning: AudioStreamPlayer3D
var _asked := 0


func _ready() -> void:
	remember()
	cylinder(0.43, 0.012, Vector3(0, 0.05, 0), "#04060a r0.06")
	_drum = pivot(Vector3(0, BEAM, 0))
	var wood := BowlingAssembly.new()
	wood.cylinder(0.055, 1.18, Vector3.ZERO, "#5b4027 r0.8", Vector3(0, 0, 90), 14)
	for i: int in 7:
		wood.cylinder(0.067, 0.02, Vector3(-0.075 + i * 0.025, 0, 0), "#a08a5e r1", Vector3(0, 0, 90), 14)
	wood.tube([Vector3(0.55, 0, 0), Vector3(0.8, 0, 0), Vector3(0.82, -0.05, 0), Vector3(0.82, -0.24, 0), Vector3(0.84, -0.28, 0), Vector3(1.0, -0.28, 0)], 0.013, CathedralCloister.IRON)
	wood.cylinder(0.02, 0.13, Vector3(0.94, -0.28, 0), "#7a5a3a r0.6", Vector3(0, 0, 90), 12)
	part(wood.build(), Vector3.ZERO, _drum)
	_rope = cylinder(0.01, 1.0, Vector3.ZERO, "#a08a5e r1")
	_bucket = pivot(Vector3.ZERO)
	var pail := BowlingAssembly.new()
	pail.lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.14, 0.24), Vector2(0.128, 0.24), Vector2(0.1, 0.02), Vector2(0, 0.02)], Vector3.ZERO, "#6b4b2e r0.8")
	for y: float in [0.04, 0.19]:
		var r := 0.112 + y * 0.125
		pail.lathe([Vector2(r, 0), Vector2(r + 0.006, 0.002), Vector2(r + 0.008, 0.024), Vector2(r + 0.002, 0.026)], Vector3(0, y, 0), CathedralCloister.IRON)
	pail.tube([Vector3(-0.137, 0.22, 0), Vector3(-0.12, 0.33, 0), Vector3(0, 0.39, 0), Vector3(0.12, 0.33, 0), Vector3(0.137, 0.22, 0)], 0.006, CathedralCloister.IRON)
	part(pail.build(), Vector3.ZERO, _bucket)
	_water = cylinder(0.125, 0.004, Vector3(0, 0.2, 0), "#1d3440 r0.05 m0.3", _bucket)
	_turning = loop("loop_cathedral_cloister_windlass", Vector3(0, BEAM, 0), -8.0)
	_crank = handle("", Vector3(0.4, 0.75, 0.75), Vector3(0.88, BEAM - 0.15, 0), _wind)
	_drink = handle("", Vector3(0.36, 0.5, 0.36), Vector3.ZERO, _use_bucket, _bucket)
	_drink.position.y = 0.18
	handle("Listen at the well", Vector3(1.15, 0.5, 1.15), Vector3(0, 0.55, 0), _listen)
	_show()


func _process(_delta: float) -> void:
	if CathedralCloister.near(self, 4.0) and not _busy:
		_ask()


func _ask() -> void:
	_crank.prompt = "Wind the bucket up" if _out > 0.5 else "Let the bucket down"
	var can := Hands.carried(self)
	_drink.prompt = "Fill the watering can" if can != null and can.id == CathedralCloisterCan.ID else "Drink from the bucket"
	CathedralCloister.allow(_drink, _out < 0.1 and full)


func _wind(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	CathedralCloister.allow(_crank, false)
	CathedralCloister.allow(_drink, false)
	var down := _out < 0.5
	if down and full: # It goes back where it came from.
		full = false
		_show()
	_turning.pitch_scale = 1.25 if down else 0.9
	_turning.play()
	var way := create_tween()
	way.tween_method(func(t: float) -> void:
		_out = t
		_show(), _out, 1.0 if down else 0.0, 2.6 if down else 4.2).set_trans(Tween.TRANS_SINE)
	await way.finished
	_turning.stop()
	if down:
		sound("cathedral_cloister_splash", Vector3(0, 0.2, 0), -3.0)
		full = true
		await get_tree().create_timer(1.1, false).timeout
	else:
		sound("cathedral_cloister_drips", Vector3(0, 0.9, 0), -8.0)
		Captions.say(self, "It comes up brim full and very cold.")
	_busy = false
	CathedralCloister.allow(_crank, true)
	_show()
	_ask()


func _use_bucket(player: Player) -> void:
	var can := Hands.carried(self)
	if can != null and can.id == CathedralCloisterCan.ID:
		can.data["water"] = 1.0
		full = false
		sound("greenhouse_pour", Vector3(0, TOP, 0), -5.0, 0.85)
		Captions.say(self, "The can is full. That will do three beds.")
		Hands.of(player).describe()
	else:
		sound("slurp", Vector3(0, TOP, 0), -14.0)
		Captions.say(self, ["Cold enough to hear.", "It tastes of stone, and a little of bells."][_asked % 2])
		_asked += 1
	_show()
	_ask()


func _listen(_player: Player) -> void:
	sound("cathedral_cloister_drips", Vector3(0, 0.1, 0), -4.0, 0.7)
	Captions.say(self, ["A drop, a long way down. Then another, later than you expect.", "The well stands 260 feet above the street. It has not been told.", "Something down there hums on one note. It may be the crypt."][_asked % 3])
	_asked += 1


func _show() -> void:
	var y := TOP - minf(_out * DEEP, 1.02)
	_bucket.position = Vector3(0, y, 0)
	_bucket.visible = _out < 0.35
	_water.visible = full
	var end := y + 0.38 if _bucket.visible else 0.05
	_rope.scale = Vector3(1, BEAM - 0.05 - end, 1)
	_rope.position = Vector3(0, (BEAM - 0.05 + end) / 2.0, 0)
	_drum.rotation.x = _out * TAU * 7.0


func capture() -> Dictionary:
	return {"full": full, "down": _out > 0.5}


func restore(state: Dictionary) -> void:
	full = bool(state.get("full", false))
	_out = 1.0 if bool(state.get("down", false)) else 0.0
	_show()
	_ask()
