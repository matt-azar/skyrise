class_name CasinoSlotsBank
extends Prop
## An island of eight one-armed bandits, four to a side, every one of which can be played.
##
## Each pull picks one of 20 stops for each reel by luck alone, except that the counter on the
## glass is a promise: when it runs out, that pull is the jackpot. The still ones are parts of a
## few meshes for the whole island, and only the machine in use turns its drums.
##
## The cabinets are boxes in tools/floors/casino_slots.py, which has the same measures.

const PITCH := 0.78
const FRONT := 0.446
const LEVER := Vector3(0.325, 1.12, 0.22)
const TRAY := Vector3(0, 0.742, 0.49)
const REELS := 5 # Drums for each machine: three reels and two digits.
const TURN := [1.05, 1.55, 2.05] # When each reel stops, in seconds.
const COINS := 40
## Where each part of the glass is on its picture of 1024 dots a side. See slots_art.py.
const GLASS: Dictionary[String, Rect2] = {
	"marquee": Rect2(0, 0, 1024, 288), "top": Rect2(0, 288, 640, 384), "pays": Rect2(0, 672, 640, 320),
	"round": Rect2(640, 288, 384, 384), "coins": Rect2(640, 672, 384, 96)}

@export var theme := "mule"
@export var first_number := 1 ## The number of the first machine, which also sets where the counters begin.
@export var seat_kept := -1 ## The machine that somebody else is playing, if any.

var stops: Array = [] # Three for each machine.
var left: Array[int] = [] # Pulls until each machine must pay its jackpot.
var coins := 1
var playing := -1 # The machine the player is at.
var turning := false
var ringing := 0.0
## For tests: the stops of the next pull.
var next_stops: Array[int] = []

var _data: Dictionary
var _reels: CasinoSlotsReels
var _levers: MultiMeshInstance3D
var _coin: MultiMeshInstance3D
var _bulbs: Array[CasinoBulbs] = []
var _lamp: MeshInstance3D
var _bead: MeshInstance3D
var _stations: Array[PropStation] = []
var _whir: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _voice: Voice
var _clock := 0.0
var _from: Array[float] = []
var _far: Array[float] = []
var _to: Array[int] = []
var _stopped := 0
var _falling := -1.0 # Seconds since the first coin fell, or below 0.
var _rests: Array[Transform3D] = []
var _coins_at := 0
var _owed := 0
var _chip: HotelChipStack
var _chip_handle: Interactable


func _ready() -> void:
	_data = CasinoSlots.read(theme)
	_deal_counters()
	_make_glass()
	_make_moving()
	for machine: int in 8:
		_make_station(machine)
	if seat_kept >= 0:
		_keep_seat()
	remember()
	set_process(false)
	_show_all()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino == null:
		return
	casino.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"comet":
			for row: CasinoBulbs in _bulbs:
				row.chase(12.0)
			get_tree().create_timer(40.0, false).timeout.connect(_calm)
		elif what == &"slots_pull" and seat_kept >= 0 and not about.get("kept", false):
			_owed = mini(_owed + 1, 3)
			get_tree().create_timer(2.5, false).timeout.connect(_other_player))


## Where a machine stands: 0 to 3 along the front, 4 to 7 behind them.
static func place_of(machine: int) -> Transform3D:
	var along := Transform3D(Basis.IDENTITY, Vector3((machine % 4 - 1.5) * PITCH, 0, 0))
	return along if machine < 4 else Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * along


func station_of(machine: int) -> PropStation:
	return _stations[machine]


# --- Playing

func pull() -> void:
	if playing < 0 or turning:
		return
	Casino.stake(self)
	coins = clampi(coins, 1, mini(3, Casino.chips(self)))
	turning = true
	_clock = 0.0
	_stopped = 0
	_clear_coins()
	ringing = 0.0
	_quiet_bell()
	_to = _choose(playing)
	_from.clear()
	_far.clear()
	for reel: int in 3:
		var now: int = stops[playing][reel]
		_from.append(float(now))
		_far.append(float(posmod(_to[reel] - now, CasinoSlots.STOPS) + CasinoSlots.STOPS * (1 + reel)))
	var at := place_of(playing)
	sound("casino_slots_coin", at * Vector3(0.2, 1.1, FRONT), -12.0, randf_range(0.95, 1.05))
	sound("casino_slots_lever", at * LEVER, -5.0, randf_range(0.97, 1.03))
	_whir.position = at * Vector3(0, 1.2, 0.3)
	_whir.play()
	_station_hint()
	set_process(true)


func _choose(machine: int) -> Array[int]:
	var line: Array[int] = []
	if not next_stops.is_empty():
		line = next_stops.duplicate()
		next_stops.clear()
	elif left[machine] <= 1:
		for reel: int in 3:
			line.append((_data.strips[reel] as Array).find(0.0))
	else:
		for reel: int in 3:
			line.append(randi() % CasinoSlots.STOPS)
	return line


func _process(delta: float) -> void:
	if turning:
		_turn(delta)
	if _falling >= 0.0:
		_fall(delta)
	if ringing > 0.0:
		ringing -= delta
		_lamp.visible = fmod(ringing, 0.24) > 0.1
		if ringing <= 0.0:
			_quiet_bell()
	if not turning and _falling < 0.0 and ringing <= 0.0:
		set_process(false)


func _turn(delta: float) -> void:
	_clock += delta
	var dip := clampf(_clock / 0.22, 0.0, 1.0) if _clock < 0.3 else clampf(1.0 - (_clock - 0.3) / 0.3, 0.0, 1.0)
	_set_lever(playing, smoothstep(0.0, 1.0, dip))
	for reel: int in 3:
		var drum := playing * REELS + reel
		var last: float = TURN[reel]
		if _clock < last:
			# A short run-up, then an even speed that arrives just as the reel stops.
			var ramp := 0.25
			var gone := _clock * _clock / (2.0 * ramp) if _clock < ramp else _clock - ramp / 2.0
			_reels.spots[drum] = _from[reel] + _far[reel] * gone / (last - ramp / 2.0)
			_reels.smear[drum] = _far[reel] / last * 0.016 if _clock > 0.12 else 0.0
		else:
			var since := _clock - last
			_reels.spots[drum] = float(_to[reel]) + 0.16 * exp(-11.0 * since) * sin(since * 38.0)
			_reels.smear[drum] = 0.0
			if _stopped == reel:
				_stopped += 1
				sound("casino_slots_stop", place_of(playing) * Vector3(0, 1.2, 0.3), -4.0, 1.0 - reel * 0.06)
				if reel == 2:
					_whir.stop()
	var now := left[playing] - clampf((_clock - 0.1) / 0.3, 0.0, 1.0)
	_show_counter(playing, now if left[playing] > 0 else 0.0)
	_reels.refresh()
	if _clock > float(TURN[2]) + 0.3:
		turning = false
		_settle()


func _settle() -> void:
	var line := CasinoSlots.line_at(_data, _to)
	var won := CasinoSlots.pay(_data, line) * coins
	var jackpot := line == [0, 0, 0]
	stops[playing] = _to.duplicate()
	left[playing] = int(_data.within) if jackpot else maxi(left[playing] - 1, 1)
	_show(playing)
	Casino.pay(self, won - coins)
	CasinoSlots.catch_coins(self, won)
	var casino := Casino.of(self)
	if casino != null:
		casino.tell(&"slots_pull", {"coins": coins, "kept": playing == seat_kept})
	if won > 0:
		_drop_coins(playing, won)
	if jackpot:
		_ring(playing, 6.0)
		Captions.say(self, "Jackpot! %s pays %d chips." % [_data.name, won], 5.0)
		get_tree().create_timer(1.6, false).timeout.connect(_call_jackpot)
		if casino != null:
			casino.tell(&"slots_jackpot", {"name": _data.name, "chips": won})
		Casino.win(self, "slots", won - coins)
	elif won > 0:
		Captions.say(self, "Pays %d." % won, 2.0)
	fact("casino_slots")
	_station_hint()


func _call_jackpot() -> void:
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, 2.4, 0), -2.0)
	_voice.speak("casino_slots/jackpot_" + theme)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		pull()
	elif turning:
		return
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"forward"):
		_choose_coins(coins + 1)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"back"):
		_choose_coins(coins - 1)
	elif Captions.picked(event) in [0, 1, 2]:
		_choose_coins(Captions.picked(event) + 1)


func _choose_coins(count: int) -> void:
	count = clampi(count, 1, 3)
	if count != coins:
		coins = count
		sound("casino_slots_coin", place_of(playing) * Vector3(0.2, 0.9, FRONT), -14.0, 0.9 + 0.1 * coins)
	_show_bead()
	_station_hint()


func _sit(machine: int) -> void:
	playing = machine
	Casino.stake(self)
	_show_bead()
	_station_hint()


## Leaving while the reels turn puts them back, and nobody pays anything.
func _stand_up() -> void:
	if turning:
		turning = false
		_whir.stop()
		_set_lever(playing, 0.0)
		_show(playing)
	playing = -1
	_bead.visible = false


func _station_hint() -> void:
	if playing < 0:
		return
	_stations[playing].say_hint("Chips %d      [A] [D]  Coins: %d      [Space]  Pull the lever      The jackpot comes within %d pull%s" % [
			Casino.chips(self), coins, left[playing], "" if left[playing] == 1 else "s"])


# --- The kept seat

## Somebody plays one machine along with the player, a pull for a pull, but never while it is in view.
func _other_player() -> void:
	if _owed <= 0 or playing == seat_kept:
		return
	var casino := Casino.of(self)
	var at := to_global(place_of(seat_kept) * Vector3(0, 1.2, FRONT))
	if casino == null or casino.is_watched(at):
		return
	_owed -= 1
	var near := place_of(seat_kept) * Vector3(0, 1.2, 0.3)
	sound("casino_slots_lever", near, -13.0, 0.94)
	var line := _choose(seat_kept)
	stops[seat_kept] = line
	var jackpot := CasinoSlots.line_at(_data, line) == [0, 0, 0]
	left[seat_kept] = int(_data.within) if jackpot else maxi(left[seat_kept] - 1, 1)
	_show(seat_kept)
	_show_chip(true)
	if jackpot:
		_ring(seat_kept, 4.0)


func _keep_seat() -> void:
	var at := place_of(seat_kept)
	left[seat_kept] = 14
	var plate := box(Vector3(0.17, 0.034, 0.006), at * Vector3(0, 1.672, 0.439), "#f6e0a0 g0.35")
	plate.basis = at.basis
	var label := words("RESERVED", 0.02, at * Vector3(0, 1.672, 0.4435), Color("2a1a10"), "sign")
	label.basis = at.basis
	_chip = HotelChipStack.new()
	_chip.position = at * (TRAY + Vector3(0.05, 0, 0.02))
	add_child(_chip)
	_chip_handle = handle("Take the chip", Vector3(0.3, 0.12, 0.2), at * (TRAY + Vector3(0, 0.05, 0.04)), func(_player: Player) -> void:
		Casino.pay(self, 1)
		_show_chip(false)
		sound("clink", _chip.position, -10.0)
		Captions.say(self, "One chip. It's still warm.", 3.5))
	_show_chip(true)


func _show_chip(there: bool) -> void:
	_chip.show_amount(1 if there else 0)
	_chip_handle.enabled = there
	_chip_handle.collision_layer = Interactable.LAYER if there else 0


# --- What shows

func _show_all() -> void:
	for machine: int in 8:
		_put(machine)
	_reels.refresh()


func _show(machine: int) -> void:
	_put(machine)
	_reels.refresh()


func _put(machine: int) -> void:
	for reel: int in 3:
		_reels.spots[machine * REELS + reel] = float(stops[machine][reel])
		_reels.smear[machine * REELS + reel] = 0.0
	_show_counter(machine, float(left[machine]))


## The digits roll like a car's, so a number may lie between two.
func _show_counter(machine: int, value: float) -> void:
	var ones := fposmod(value, 10.0)
	_reels.spots[machine * REELS + 4] = ones
	_reels.spots[machine * REELS + 3] = floorf(value / 10.0) + maxf(ones - 9.0, 0.0)


func _show_bead() -> void:
	_bead.visible = playing >= 0
	if playing >= 0:
		_bead.position = place_of(playing) * Vector3((coins - 2) * 0.065, 0.868, FRONT + 0.004)


func _set_lever(machine: int, down: float) -> void:
	_levers.multimesh.set_instance_transform(machine, place_of(machine) * Transform3D(Basis(Vector3.RIGHT, -0.12 + down * 1.45), LEVER))


func _ring(machine: int, seconds: float) -> void:
	ringing = seconds
	_lamp.position = place_of(machine) * Vector3(0, 1.79, 0.22)
	_bell.position = _lamp.position
	_bell.play()
	for row: CasinoBulbs in _bulbs:
		row.chase(12.0)
	set_process(true)


func _quiet_bell() -> void:
	_lamp.visible = false
	_bell.stop()
	_calm()


func _calm() -> void:
	for row: CasinoBulbs in _bulbs:
		row.chase(2.0)


func _drop_coins(machine: int, count: int) -> void:
	count = mini(count, COINS)
	_coins_at = machine
	_falling = 0.0
	_rests.clear()
	for i: int in count:
		var layer := i / 14
		var spot := TRAY + Vector3(randf_range(-0.13, 0.13) * (1.0 - layer * 0.2), 0.004 + layer * 0.006 + randf() * 0.003, randf_range(-0.03, 0.05))
		_rests.append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))), spot))
	if count > 6:
		sound("casino_slots_payout", place_of(machine) * TRAY, -3.0)
	set_process(true)


func _fall(delta: float) -> void:
	var before := _falling
	_falling += delta
	var shown := 0
	for i: int in _rests.size():
		var starts := i * 0.045
		if _falling < starts:
			break
		shown += 1
		var gone := minf((_falling - starts) / 0.2, 1.0)
		var rest := _rests[i]
		var here := Vector3(rest.origin.x * 0.3, 0.8, 0.432).lerp(rest.origin, gone)
		here.y = lerpf(0.8, rest.origin.y, gone * gone)
		_coin.multimesh.set_instance_transform(i, place_of(_coins_at) * Transform3D(rest.basis.rotated(Vector3.RIGHT, (1.0 - gone) * 5.0), here))
		if _rests.size() <= 6 and starts + 0.2 > before and starts + 0.2 <= _falling:
			sound("casino_slots_clink", place_of(_coins_at) * TRAY, -6.0, randf_range(0.92, 1.12))
	_coin.multimesh.visible_instance_count = shown
	if _falling > _rests.size() * 0.045 + 0.25:
		_falling = -1.0


func _clear_coins() -> void:
	_falling = -1.0
	_coin.multimesh.visible_instance_count = 0


# --- Making it

## Where the counters stand when the player first comes, with one machine in each island nearly due.
func _deal_counters() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = first_number * 7919 + 1962
	for machine: int in 8:
		left.append(luck.randi_range(14, int(_data.within)))
		stops.append([luck.randi() % 20, luck.randi() % 20, luck.randi() % 20])
	left[luck.randi() % 8] = luck.randi_range(6, 11)


func _make_glass() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(CasinoSlots.lit(theme))
	_reels = CasinoSlotsReels.new(_data)
	for machine: int in 8:
		var at := place_of(machine)
		var look := func(part: String, middle: Vector3, size: Vector2, glow: float) -> void:
			CasinoSlots.pane(tool, at * Transform3D(Basis.IDENTITY, middle), size, _share(part), Color(glow, glow, glow))
		look.call("top", Vector3(0, 1.505, FRONT), Vector2(0.45, 0.27), 1.05)
		look.call("pays", Vector3(0, 0.99, FRONT), Vector2(0.44, 0.22), 0.84)
		look.call("coins", Vector3(0, 0.842, FRONT), Vector2(0.2, 0.05), 0.8)
		for reel: int in 3:
			_reels.window(at * Transform3D(Basis.IDENTITY, Vector3((reel - 1) * 0.147, 1.228, FRONT)), Vector2(0.138, 0.196), machine * REELS + reel, reel)
		for digit: int in 2:
			# In the dark band of the top glass, between its words.
			_reels.window(at * Transform3D(Basis.IDENTITY, Vector3(0.052 + digit * 0.029, 1.4136, FRONT + 0.002)), Vector2(0.029, 0.046), machine * REELS + 3 + digit, CasinoSlotsReels.DIGITS)
	for side: int in 2:
		var turn := Transform3D(Basis(Vector3.UP, PI * side), Vector3.ZERO)
		CasinoSlots.pane(tool, turn * Transform3D(Basis.IDENTITY, Vector3(0, 2.42, 0.066)), Vector2(2.4, 0.675), _share("marquee"))
		CasinoSlots.pane(tool, turn * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(1.612, 1.23, 0)), Vector2(0.62, 0.62), _share("round"), Color(0.8, 0.8, 0.8))
		var half := Vector2(1.225, 0.362)
		var frame := pivot(Vector3(0, 2.42, 0))
		frame.rotation.y = PI * side
		var row := CasinoBulbs.along(frame, PackedVector3Array([Vector3(-half.x, half.y, 0.07), Vector3(half.x, half.y, 0.07), Vector3(half.x, -half.y, 0.07), Vector3(-half.x, -half.y, 0.07)]), 0.11, CasinoBulbs.AMBER, 2.0, 0.016, true)
		_bulbs.append(row)
	_still(tool.commit())
	_reels.finish()
	add_child(_reels)


func _share(part: String) -> Rect2:
	var dots := GLASS[part].grow(-1.0)
	return Rect2(dots.position / 1024.0, dots.size / 1024.0)


func _still(mesh: Mesh) -> void:
	var node := part(mesh, Vector3.ZERO)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _make_moving() -> void:
	var arm := SurfaceTool.new()
	arm.begin(Mesh.PRIMITIVE_TRIANGLES)
	arm.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(-0.04, 0, 0), Vector3(0.028, 0, 0)]), 0.03, null, 10)), 0, Transform3D.IDENTITY)
	arm.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0.012, 0, 0), Vector3(0.018, 0.3, 0)]), 0.011, null, 8)), 0, Transform3D.IDENTITY)
	arm.set_material(Blocks.material("chrome"))
	var knob := SurfaceTool.new()
	knob.begin(Mesh.PRIMITIVE_TRIANGLES)
	knob.append_from(Shapes.loose(Shapes.sphere(Vector3.ONE * 0.066, null, 12)), 0, Transform3D(Basis.IDENTITY, Vector3(0.018, 0.32, 0)))
	knob.set_material(Blocks.material("#15110f r0.25"))
	_levers = _many(knob.commit(arm.commit()), 8)
	for machine: int in 8:
		_set_lever(machine, 0.0)
	_coin = _many(Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0), Vector2(0.017, 0), Vector2(0.017, 0.0028), Vector2(0.0001, 0.0028)]), Blocks.material("#c9ccd2 r0.3 m0.9"), 10), COINS)
	_coin.multimesh.visible_instance_count = 0
	_lamp = ball(0.05, Vector3.ZERO, "#ffd070 g3.2")
	_lamp.visible = false
	_bead = ball(0.008, Vector3.ZERO, "#ffd070 g3")
	_bead.visible = false
	_whir = loop("loop_casino_slots_reels", Vector3.ZERO, -10.0)
	_bell = loop("loop_casino_slots_bell", Vector3.ZERO, -4.0, 40.0)


func _many(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _make_station(machine: int) -> void:
	var at := place_of(machine)
	var made := station("Play %s" % _data.name, "", Vector3(0.56, 0.84, 0.1), at * Vector3(0, 1.31, 0.46), at * Vector3(0.02, 1.34, 1.16), at * Vector3(0.02, 1.2, FRONT))
	made.name = "Machine%d" % (first_number + machine)
	made.basis = at.basis # So that it faces whoever plays it. The view stays where it was put.
	made.view.transform = Transform3D(at.basis.inverse(), Vector3.ZERO) * made.view.transform
	made.field_of_view = 66.0
	made.pressed.connect(_on_pressed)
	made.began.connect(_sit.bind(machine))
	made.finished.connect(_stand_up)
	_stations.append(made)


func capture() -> Dictionary:
	return {"stops": stops, "left": left, "coins": coins}


func restore(state: Dictionary) -> void:
	coins = clampi(int(state.get("coins", 1)), 1, 3)
	var old_stops: Array = state.get("stops", [])
	var old_left: Array = state.get("left", [])
	for machine: int in mini(old_left.size(), 8):
		left[machine] = clampi(int(old_left[machine]), 1, int(_data.within))
	for machine: int in mini(old_stops.size(), 8):
		stops[machine] = (old_stops[machine] as Array).map(func(stop: float) -> int: return posmod(int(stop), CasinoSlots.STOPS))
	_show_all()
