class_name CathedralCloisterThurible
extends Prop
## The thurible on its hook, with charcoal, a taper and three kinds of incense. Lit and filled, it can
## be swung with the mouse, or carried about the church on its chain. A good swing is wide and even.

const HOOK := Vector3(0.17, 1.875, 0.05)
const CHAIN := 0.62
const EYE := Vector3(0, 1.62, 0.55)
const HAND := Vector3(0, 1.93, 1.32) # Over the middle of the room, in front of the eyes
const NEEDED := 8
const WIDE := 0.42 # A swing this wide counts, in radians.
const TOO_WIDE := 1.75
const INCENSE := {
	"sund": ["Sund", "#c9b07a", "Sund: peat, pine and salt. Somebody’s kitchen, a long way off."],
	"rose": ["Rose", "#a86a5e", "Rose: sweeter than the roses, and more certain of itself."],
	"plain": ["Plain", "#b8a88a", "Plain: it smells exactly like a church."],
}
const COAL := 1
const LIT := 2
const FILLED := 3

var stage := 0 # Empty, coals, lit, filled
var scent := ""
var swings := 0

var _censer: Node3D
var _lid: Node3D
var _glow: MeshInstance3D
var _smoke: CPUParticles3D
var _station: PropStation
var _carry: Interactable
var _tilt := Vector2.ZERO # Of the chain, across and along the view, in radians.
var _speed := Vector2.ZERO
var _hand := Vector2.ZERO
var _reach := Vector2.ZERO # Where the player's hand is going.
var _hand_speed := Vector2.ZERO
var _widest := 0.0
var _away := false


func _ready() -> void:
	remember()
	_censer = pivot(HOOK)
	_lid = shape(_censer)
	_glow = _censer.get_node(^"Glow") as MeshInstance3D
	_smoke = CathedralCloister.smoke()
	_smoke.position = Vector3(0, -CHAIN + 0.03, 0)
	_censer.add_child(_smoke)
	handle("Put charcoal in the thurible", Vector3(0.2, 0.22, 0.2), Vector3(-0.42, 0.96, -0.04), _coal)
	# A box of long matches, and the jars
	var made := BowlingAssembly.new()
	made.box(Vector3(0.14, 0.025, 0.05), Vector3(-0.2, 0.885, 0.1), "#24386e r0.7")
	made.box(Vector3(0.142, 0.012, 0.03), Vector3(-0.2, 0.885, 0.1), "#c79a45 r0.6")
	var x := 0.0
	for id: String in INCENSE:
		var at := Vector3(-0.17 + x * 0.115, 0.872, -0.08)
		made.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.042, 0.02), Vector2(0.036, 0.055), Vector2(0.04, 0.062), Vector2(0.034, 0.062), Vector2(0.03, 0.045), Vector2(0, 0.045)], at, "#4d6a86 r0.25")
		made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0, 0.012)], at + Vector3(0, 0.045, 0), String(INCENSE[id][1]) + " r1")
		handle("Spoon in %s incense" % String(INCENSE[id][0]) if id != "plain" else "Spoon in plain incense", Vector3(0.11, 0.14, 0.14), at + Vector3(0, 0.05, 0), _spoon.bind(id))
		var tag := words(String(INCENSE[id][0]), 0.018, at + Vector3(0, 0.03, 0.044), Color("e8dcbd"), "hand")
		tag.visibility_range_end = 3.0
		x += 1.0
	made.lathe([Vector2(0, 0), Vector2(0.013, 0.002), Vector2(0.015, 0.008), Vector2(0, 0.005)], Vector3(0.0, 0.872, 0.09), CathedralCloister.SILVER)
	made.tube([Vector3(0.012, 0.878, 0.09), Vector3(0.09, 0.882, 0.11)], 0.0025, CathedralCloister.SILVER)
	part(made.build(), Vector3.ZERO)
	handle("Light the charcoal", Vector3(0.18, 0.09, 0.09), Vector3(-0.2, 0.9, 0.12), _light)
	_station = station("Swing the thurible", "Move the mouse from side to side, or A and D     Esc  Hang it up", Vector3(0.26, 0.5, 0.26), HOOK + Vector3(0, -0.55, 0), EYE, Vector3(0, 1.42, 2.0))
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_carry = handle("Carry the thurible", Vector3(0.2, 0.2, 0.2), HOOK + Vector3(0, 0.0, 0), _take)
	_show()


## Builds the bowl, its lid and its chains, hanging from a node. Returns the lid.
static func shape(under: Node3D) -> Node3D:
	const SILVER_ := "#a9adb4 r0.28 m0.95"
	var made := BowlingAssembly.new()
	var foot := -CHAIN - 0.07
	made.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.03, 0.01), Vector2(0.014, 0.018), Vector2(0.018, 0.026), Vector2(0.05, 0.045), Vector2(0.062, 0.075), Vector2(0.064, 0.086), Vector2(0.056, 0.086), Vector2(0.048, 0.06), Vector2(0, 0.045)], Vector3(0, foot, 0), SILVER_)
	for i: int in 3:
		var a := i * TAU / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		made.tube([out * 0.064 + Vector3(0, foot + 0.08, 0), out * 0.05 + Vector3(0, -CHAIN * 0.5, 0), out * 0.016 + Vector3(0, -0.03, 0)], 0.0022, SILVER_, 5)
		made.ball(Vector3.ONE * 0.012, out * 0.064 + Vector3(0, foot + 0.082, 0), SILVER_)
	made.lathe([Vector2(0, 0), Vector2(0.024, 0.002), Vector2(0.02, 0.01), Vector2(0, 0.016)], Vector3(0, -0.035, 0), SILVER_)
	var ring_: Array[Vector3] = []
	for i: int in 13:
		ring_.append(Vector3(cos(i * TAU / 12.0) * 0.014, sin(i * TAU / 12.0) * 0.014 - 0.012, 0))
	made.tube(ring_, 0.0022, SILVER_, 5)
	var body := MeshInstance3D.new()
	body.mesh = made.build()
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	under.add_child(body)
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, foot + 0.086, 0)
	under.add_child(lid)
	var top := BowlingAssembly.new()
	top.lathe([Vector2(0.062, 0), Vector2(0.064, 0.006), Vector2(0.055, 0.02), Vector2(0.034, 0.04), Vector2(0.036, 0.046), Vector2(0.026, 0.066), Vector2(0.01, 0.085), Vector2(0.012, 0.094), Vector2(0, 0.102)], Vector3.ZERO, SILVER_)
	for i: int in 6: # The holes the smoke leaves by
		var a := i * TAU / 6.0
		top.ball(Vector3(0.012, 0.018, 0.012), Vector3(cos(a) * 0.043, 0.031, sin(a) * 0.043), "#17130f r1")
	var cover := MeshInstance3D.new()
	cover.mesh = top.build()
	cover.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	lid.add_child(cover)
	var coals := MeshInstance3D.new()
	coals.name = "Glow"
	var heap := BowlingAssembly.new()
	for i: int in 4:
		heap.cylinder(0.016, 0.012, Vector3(cos(i * 1.7) * 0.02, foot + 0.062 + 0.004 * (i % 2), sin(i * 1.7) * 0.02), "#ffffff r1", Vector3(8 * i, 0, 5))
	coals.mesh = heap.build()
	coals.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	under.add_child(coals)
	return lid


func _coal(_player: Player) -> void:
	if _gone():
		return
	if stage >= COAL:
		Captions.say(self, "Three coals is plenty.")
		return
	stage = COAL
	sound("cathedral_cloister_pebble_box", HOOK + Vector3(0, -0.6, 0), -14.0, 1.4)
	Captions.say(self, "Three coals, side by side.")
	_show()


func _light(_player: Player) -> void:
	if _gone():
		return
	if stage < COAL:
		Captions.say(self, "There is nothing in it to light. The charcoal is in the tin.")
	elif stage >= LIT:
		Captions.say(self, "It is lit. Blow on it if you doubt it.")
	else:
		stage = LIT
		sound("hotel_match", HOOK + Vector3(0, -0.5, 0.1), -6.0)
		Captions.say(self, "It catches at one edge, and the red walks across.")
		_show()


func _spoon(_player: Player, id: String) -> void:
	if _gone():
		return
	if stage < LIT:
		Captions.say(self, "It smells of very little cold. Light the coals first.")
		return
	stage = FILLED
	scent = id
	sound("cathedral_cloister_sizzle", HOOK + Vector3(0, -0.6, 0), -8.0)
	Captions.say(self, String(INCENSE[id][2]))
	_show()


func _gone() -> bool:
	if _away:
		if Hands.has(self, "cathedral_thurible"):
			Captions.say(self, "It is in your hand. Hang it up first.")
		else: # Left lying about, and brought back, as things are here.
			_away = false
			_show()
	return _away


func _show() -> void:
	_censer.visible = not _away
	_glow.visible = stage >= COAL
	_glow.material_override = Blocks.material("#ff5a1e g2.4" if stage >= LIT else "#1b1a1a r1")
	_lid.position.y = -CHAIN + 0.016 + (0.12 if stage in [COAL, LIT] else 0.0)
	_smoke.emitting = stage >= FILLED and not _away
	_smoke.visible = _smoke.emitting
	CathedralCloister.allow(_station, stage >= FILLED and not _away)
	CathedralCloister.allow(_carry, stage >= FILLED or _away)
	_carry.prompt = "Hang up the thurible" if _away else "Carry the thurible"


func _begin() -> void:
	_censer.position = HAND
	_hand = Vector2.ZERO
	_reach = Vector2.ZERO
	_hand_speed = Vector2.ZERO
	_tilt = Vector2(0.12, 0)
	_speed = Vector2.ZERO
	_widest = 0.0


func _finish() -> void:
	_censer.position = HOOK
	_censer.rotation = Vector3.ZERO
	_tilt = Vector2.ZERO


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var moved := (event as InputEventMouseMotion).screen_relative
		_reach = (_reach + Vector2(moved.x, moved.y) * 0.0011 * Settings.mouse_sensitivity).limit_length(0.24)


func _physics_process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_reach = _reach.move_toward(stick * 0.24, delta * 1.4)
	else:
		_reach = _reach.lerp(Vector2.ZERO, 1.0 - exp(-1.2 * delta))
	var was := _hand_speed
	_hand_speed += ((_reach - _hand) * 90.0 - _hand_speed * 15.0) * delta
	_hand += _hand_speed * delta
	var push := (_hand_speed - was) / delta
	for axis: int in 2:
		var before := _speed[axis]
		_speed[axis] += (-9.8 / 0.72 * sin(_tilt[axis]) - push[axis] / 0.72 * cos(_tilt[axis]) - _speed[axis] * 0.22) * delta
		_tilt[axis] += _speed[axis] * delta
		if axis == 0:
			_widest = maxf(_widest, absf(_tilt.x))
			if signf(before) != signf(_speed.x) and absf(before) > 0.0:
				_turned()
	if _tilt.length() > TOO_WIDE:
		_tilt = _tilt.normalized() * TOO_WIDE
		_speed *= -0.25
		sound("cathedral_cloister_clang", HAND, -6.0)
		Captions.say(self, "The lid jumps. Gently. It has a long way to go tonight.")
		swings = maxi(swings - 2, 0)
	# From the player's side: across is the prop's own -x, since they look along +z.
	_censer.position = HAND + Vector3(-_hand.x, 0, -_hand.y)
	_censer.rotation = Vector3(_tilt.y, 0, -_tilt.x)


## The far end of a swing.
func _turned() -> void:
	var wide := _widest
	_widest = 0.0
	if wide < WIDE:
		return
	swings += 1
	sound("cathedral_cloister_chink", HAND + Vector3(0, -0.4, 0), -12.0 + minf(wide, 1.0) * 5.0, randf_range(0.95, 1.06))
	if swings == 3:
		Captions.say(self, "It has found its own time. You only remind it.")
	if swings == NEEDED:
		Captions.say(self, "The smoke goes up in one long ribbon, and turns under the beams.")
		Cathedral.keep(self, "incense")


func _take(player: Player) -> void:
	if _away:
		if Hands.has(self, "cathedral_thurible"):
			Hands.of(player).discard()
		_away = false
		_show()
		return
	var held := Held.new(&"cathedral_thurible", "Thurible", Vector3(0.14, 0.2, 0.14))
	held.verb = "Swing"
	held.pose.origin = Vector3(0.24, 0.12, -0.72)
	var hung := Swinging.new()
	held.add_child(hung)
	held.on_use = func(_by: Player) -> void: hung.push()
	_away = true
	Hands.of(player).take(held)
	sound("cathedral_cloister_chink", HOOK, -10.0)
	_show()


func capture() -> Dictionary:
	return {"stage": stage, "scent": scent, "swings": swings}


func restore(state: Dictionary) -> void:
	stage = clampi(int(state.get("stage", 0)), 0, FILLED)
	scent = String(state.get("scent", ""))
	swings = int(state.get("swings", 0))
	_show()


## The thurible in the player's hand. It lags behind as they walk and turn, and smokes.
class Swinging extends Node3D:
	var _tilt := Vector2.ZERO
	var _speed := Vector2.ZERO
	var _last := Vector3.INF
	var _drift := Vector3.ZERO

	func _ready() -> void:
		CathedralCloisterThurible.shape(self)
		(get_node(^"Glow") as MeshInstance3D).material_override = Blocks.material("#ff5a1e g2.4")
		var smoke := CathedralCloister.smoke(16)
		smoke.position = Vector3(0, -CHAIN + 0.05, 0)
		add_child(smoke)
		smoke.emitting = true

	func push() -> void:
		_speed.x += 2.6 if _speed.x >= 0.0 else -2.6
		Sounds.play(self, "cathedral_cloister_chink", Vector3(0, -0.5, 0), -10.0, randf_range(0.95, 1.06))

	func _physics_process(delta: float) -> void:
		var at := global_position
		if _last == Vector3.INF or at.distance_to(_last) > 1.0:
			_last = at
		var moved := (at - _last) / delta
		_last = at
		var pull := (get_parent() as Node3D).global_basis.inverse() * ((moved - _drift) / delta).limit_length(30.0)
		_drift = moved
		_speed.x += (-13.0 * sin(_tilt.x) - pull.x * 0.9 - _speed.x * 0.9) * delta
		_speed.y += (-13.0 * sin(_tilt.y) - pull.z * 0.9 - _speed.y * 0.9) * delta
		_tilt = (_tilt + _speed * delta).limit_length(1.2)
		# It hangs straight down whichever way the player looks.
		var level := Basis(Vector3.UP, (get_parent() as Node3D).global_rotation.y)
		global_basis = level * Basis.from_euler(Vector3(-_tilt.y, 0, _tilt.x))
