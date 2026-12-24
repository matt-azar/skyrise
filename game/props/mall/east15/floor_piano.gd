extends Prop
## A piano to walk on. Low notes are to the left of someone coming in. It can
## light up a tune to follow, and play back whatever was walked last.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const WHITE := 0.32
const LONG := 1.4
const BLACK := Vector2(0.19, 0.8)
const WHITES: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24]
const BLACKS: Array[int] = [1, 3, 6, 8, 10, 13, 15, 18, 20, 22]
const TINTS: Array[String] = ["#d8443c", "#f0b040", "#5aa860", "#1f8a86", "#3a5fb0", "#6a3a8a", "#d86c9c"]
## Notes counted from the lowest key. All of these are in the public domain.
const TUNES: Array[Array] = [
	["Twinkle, Twinkle", [0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 2, 0]],
	["Mary Had a Little Lamb", [4, 2, 0, 2, 4, 4, 4, 2, 2, 2, 4, 7, 7, 4, 2, 0, 2, 4, 4, 4, 4, 2, 2, 4, 2, 0]],
	["Ode to Joy", [4, 4, 5, 7, 7, 5, 4, 2, 0, 0, 2, 4, 4, 2, 2, 4, 4, 5, 7, 7, 5, 4, 2, 0, 0, 2, 4, 2, 0, 0]],
	["For Elise", [16, 15, 16, 15, 16, 11, 14, 12, 9, 0, 4, 9, 11, 4, 8, 11, 12]],
]
const KEPT := 80 # Notes remembered for playing back.
const RESTING := 0.32 # Seconds before a repeated note plays under a still foot.

var tune := -1
var step := 0

var _whites: MultiMesh
var _blacks: MultiMesh
var _lamps: MultiMesh
var _down := -1
var _glow: Dictionary[int, float] = {} # Brightness of each key's light.
var _since := 0.0
var _taken := 0.0 # Seconds spent on this tune.
var _walked: Array[Vector2] = [] # Seconds and key.
var _clock := 0.0
var _replay := -1.0
var _replay_at := 0
var _screen: Label3D
var _small: Label3D
var _awake := false


func _ready() -> void:
	Kit.gather(self)
	_whites = _keys(WHITES, Vector3(WHITE - 0.012, 0.024, LONG))
	_blacks = _keys(BLACKS, Vector3(BLACK.x, 0.034, BLACK.y))
	_lamps = _keys(WHITES + BLACKS, Vector3(0.12, 0.012, 0.05), true)
	_screen = words("STEP ON IT", 0.17, Vector3(0, 0.98, -0.995), Color("ffd9a0"), "round")
	_small = words("", 0.075, Vector3(0, 0.8, -0.995), Color("9ff0ea"), "bold")
	var pads := Kit.new()
	for i: int in 3:
		pads.rod(0.055, 0.03, Kit.turned(-0.9 + i * 0.9, 0.55, -0.985, Vector3(90, 0, 0)), ["#58e0d8", "#ff8fc0", "#f0b040"][i])
	part(pads.mesh(0.4, 0.0, 1.2), Vector3.ZERO)
	for i: int in 3:
		words(["FOLLOW A TUNE", "PLAY IT BACK", "STOP"][i], 0.06, Vector3(-0.9 + i * 0.9, 0.42, -0.995), Color("f4e3cc"), "bold")
	handle("Follow a tune", Vector3(0.5, 0.34, 0.1), Vector3(-0.9, 0.5, -0.97), func(_player: Player) -> void: _follow(posmod(tune + 1, TUNES.size())))
	handle("Play back what you walked", Vector3(0.5, 0.34, 0.1), Vector3(0, 0.5, -0.97), func(_player: Player) -> void: _play_back())
	handle("Stop", Vector3(0.5, 0.34, 0.1), Vector3(0.9, 0.5, -0.97), func(_player: Player) -> void: _stop())
	_say()
	_paint()


## Where the middle of a key is, from its number.
static func place_of(key: int) -> Vector3:
	if key in WHITES:
		return Vector3((WHITES.find(key) - 7) * WHITE, 0.03, 0.35)
	return Vector3((WHITES.find(key - 1) - 6.5) * WHITE, 0.04, -LONG / 2.0 + BLACK.y / 2.0)


static func key_at(at: Vector3) -> int:
	if absf(at.x) >= WHITE * 7.5 or absf(at.z) > LONG / 2.0 or absf(at.y) > 0.4:
		return -1
	if at.z < -LONG / 2.0 + BLACK.y:
		for key: int in BLACKS:
			if absf(at.x - place_of(key).x) < BLACK.x / 2.0:
				return key
	return WHITES[clampi(floori(at.x / WHITE + 7.5), 0, 14)]


func _keys(which: Array[int], size: Vector3, lamps := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var kit := Kit.new()
	if lamps:
		kit.box(size, Transform3D.IDENTITY, "#ffffff")
	else:
		kit.soft(size, 0.01, Transform3D.IDENTITY, "#ffffff")
	many.mesh = kit.mesh(0.4, 0.0, 1.0) if lamps else kit.mesh(0.22)
	many.instance_count = which.size()
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	return many


func _process(delta: float) -> void:
	var near := Kit.near(self, 7.0)
	if not near and _replay < 0.0 and _glow.is_empty():
		if _awake:
			_awake = false
			_down = -1
		return
	_awake = true
	_clock += delta
	var player := Kit.player(self)
	var key := key_at(to_local(player.global_position)) if near else -1
	if tune >= 0:
		_taken += delta
	_since += delta
	if key != _down:
		_down = key
		if key >= 0:
			_press(key)
	elif key >= 0 and tune >= 0 and _since > RESTING and step > 0 and _wanted() == key and TUNES[tune][1][step - 1] == key:
		_press(key) # Standing still plays a note that comes twice.
	if _replay >= 0.0:
		_replay += delta
		while _replay_at < _walked.size() and _walked[_replay_at].x <= _replay:
			_strike(int(_walked[_replay_at].y))
			_replay_at += 1
		if _replay_at >= _walked.size():
			_replay = -1.0
			_say()
	for lit: int in _glow.keys():
		_glow[lit] = _glow[lit] - delta * 1.8
		if _glow[lit] <= 0.0:
			_glow.erase(lit)
	_paint()


func _wanted() -> int:
	return TUNES[tune][1][step] if tune >= 0 else -1


func _press(key: int) -> void:
	_since = 0.0
	if _replay >= 0.0: # Two players cannot share a piano this size.
		_replay = -1.0
	if _walked.is_empty() or _clock - _walked[0].x > 60.0 or _walked.size() >= KEPT:
		_walked.clear()
	_walked.append(Vector2(_clock, key))
	_strike(key)
	if key == _wanted():
		step += 1
		if step >= (TUNES[tune][1] as Array).size():
			_finished()
		_say()


func _strike(key: int) -> void:
	_glow[key] = 1.0
	sound("mall_toys_key", place_of(key), -3.0, pow(2.0, key / 12.0))


func _follow(which: int) -> void:
	_replay = -1.0
	tune = which
	step = 0
	_taken = 0.0
	sound("switch", Vector3(0, 0.6, -0.9), -8.0)
	_say()


func _play_back() -> void:
	sound("switch", Vector3(0, 0.6, -0.9), -8.0)
	if _walked.is_empty():
		Captions.say(self, "It has nothing to play back. Walk on it first.")
		return
	tune = -1
	var start := _walked[0].x
	for i: int in _walked.size():
		_walked[i].x = _walked[i].x - start + 0.5
	_clock = _walked[-1].x
	_replay = 0.0
	_replay_at = 0
	_say()


func _stop() -> void:
	sound("switch", Vector3(0, 0.6, -0.9), -8.0, 0.8)
	tune = -1
	step = 0
	_replay = -1.0
	_say()


func _finished() -> void:
	var title: String = TUNES[tune][0]
	var notes := (TUNES[tune][1] as Array).size()
	tune = -1
	step = 0
	for key: int in 25:
		_glow[key] = 1.0 + key * 0.06
	sound("mall_toys_prize", Vector3(0, 1.0, -0.9), -4.0)
	Facts.put("mall_toys.tune." + title.to_snake_case())
	get_tree().call_group(&"mall_toys_train", &"salute")
	Captions.say(self, "%s, in %d seconds. %s" % [title, roundi(_taken),
			"Your feet have been to lessons." if _taken < notes * 0.95 else "The train applauds." if _taken < notes * 2.0 else "Art is not a race."], 5.0)


func _say() -> void:
	if tune >= 0:
		_screen.text = TUNES[tune][0]
		_small.text = "STEP ON THE LIGHT   %d / %d" % [step, (TUNES[tune][1] as Array).size()]
	elif _replay >= 0.0:
		_screen.text = "YOUR FEET, AGAIN"
		_small.text = "%d NOTES" % _walked.size()
	else:
		_screen.text = "STEP ON IT"
		_small.text = "SHOES ARE FINE"


func _paint() -> void:
	var wanted := _wanted()
	var pulse := 0.6 + 0.4 * sin(_clock * 7.0)
	for i: int in WHITES.size():
		var lit := clampf(_glow.get(WHITES[i], 0.0), 0.0, 1.0)
		var at := place_of(WHITES[i])
		_whites.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.024 - 0.012 * float(WHITES[i] == _down), 0)))
		var tint := Color(TINTS[i % 7])
		_whites.set_instance_color(i, Color("f6f0e4").lerp(tint, maxf(lit * 0.85, pulse * 0.7 if WHITES[i] == wanted else 0.0)))
		_lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.032, 0.62)))
		_lamps.set_instance_color(i, tint * (0.7 + 1.6 * lit + (2.0 * pulse if WHITES[i] == wanted else 0.0)))
	for i: int in BLACKS.size():
		var lit := clampf(_glow.get(BLACKS[i], 0.0), 0.0, 1.0)
		var at := place_of(BLACKS[i])
		_blacks.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.045 - 0.012 * float(BLACKS[i] == _down), at.z)))
		_blacks.set_instance_color(i, Color("1a1a20").lerp(Color("d86c9c"), maxf(lit * 0.85, pulse * 0.9 if BLACKS[i] == wanted else 0.0)))
		var j := WHITES.size() + i
		_lamps.set_instance_transform(j, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.06, at.z + 0.3)))
		_lamps.set_instance_color(j, Color("d86c9c") * (0.6 + 1.6 * lit + (2.0 * pulse if BLACKS[i] == wanted else 0.0)))
