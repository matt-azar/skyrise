class_name CasinoSlotsGiant
extends Prop
## The Comet: a slot machine three metres tall with a skill stop. The player pulls the great
## lever and then stops each reel, and a reel stops at whatever is on the line just then, so
## this is a game of timing and not of luck. Each reel turns faster than the last.
##
## Three comets take the meter, which every coin played in the hall adds to.
## The cabinet is boxes in tools/floors/casino_slots.py, which has the same measures.

enum Phase { READY, PULLING, TURNING, STOPPED }

const BET := 5
const FACE := 0.462
const REEL_AT := Vector3(0, 1.62, FACE)
const APART := 0.49
const LEVER := Vector3(1.21, 1.25, 0.1)
const SPEEDS := [8.5, 11.0, 13.5] # Symbols a second.
const PATIENCE := 14.0 # Seconds before a reel stops by itself.
const DIGITS := 5

var phase := Phase.READY
var stops: Array[int] = [3, 8, 13]
var stopped := 0 # Reels stopped in this pull.

var _data: Dictionary
var _reels: CasinoSlotsReels
var _station: PropStation
var _lever: Node3D
var _buttons: Array[MeshInstance3D] = []
var _bulbs: Array[CasinoBulbs] = []
var _whir: AudioStreamPlayer3D
var _bell: AudioStreamPlayer3D
var _voice: Voice
var _clock := 0.0
var _settling: Array[float] = [9.0, 9.0, 9.0] # Seconds since each reel stopped.
var _shown := 0.0 # What the meter shows, on its way to the real amount.
var _ringing := 0.0


func _ready() -> void:
	_data = CasinoSlots.read("comet")
	_make_glass()
	_make_lever()
	for reel: int in 3:
		_buttons.append(cylinder(0.055, 0.03, Vector3((reel - 1) * APART, 1.232, 0.56), "#5a2018 r0.4"))
	_whir = loop("loop_casino_slots_reels", REEL_AT, -5.0, 20.0)
	_bell = loop("loop_casino_slots_bell", Vector3(0, 3.0, 0.4), 0.0, 60.0)
	_station = station("Play the Comet", "", Vector3(2.0, 1.9, 0.1), Vector3(0, 1.4, 0.5), Vector3(0.05, 1.72, 2.62), Vector3(0.05, 1.68, 0.4))
	_station.field_of_view = 66.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_leave)
	remember()
	set_process(false)
	_show()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	_shown = CasinoSlots.meter(self)
	_show()
	var casino := Casino.of(self)
	if casino == null:
		return
	casino.restored.connect(func() -> void:
		_shown = CasinoSlots.meter(self)
		_show())
	casino.news.connect(_hear)


func _hear(what: StringName, about: Dictionary) -> void:
	if what == &"slots_pull":
		_feed(int(about.get("coins", 1)))
	elif what == &"won" and about.get("id", "") != "slots": # The other tables send a little of what they pay.
		_feed(clampi(int(about.get("by", 0)) / 10, 1, 25))
	elif what == &"comet":
		_ring(20.0, false)


func _feed(chips: int) -> void:
	CasinoSlots.set_meter(self, CasinoSlots.meter(self) + chips)
	set_process(true)


func pull() -> void:
	if phase != Phase.READY:
		return
	Casino.stake(self)
	phase = Phase.PULLING
	_clock = 0.0
	stopped = 0
	_ringing = minf(_ringing, 0.01)
	sound("casino_slots_lever", LEVER, 2.0, 0.72)
	_station.say_hint("Here they come")
	set_process(true)


## Stops the next reel at whatever is nearest the line.
func stop_reel() -> void:
	if phase != Phase.TURNING:
		return
	var reel := stopped
	stops[reel] = posmod(roundi(_reels.spots[reel]), CasinoSlots.STOPS)
	_settling[reel] = 0.0
	_reels.smear[reel] = 0.0
	stopped += 1
	sound("casino_slots_stop", REEL_AT + Vector3((reel - 1) * APART, 0, 0), 3.0, 0.72 - reel * 0.04)
	_clock = 0.0
	_show_buttons()
	if stopped == 3:
		phase = Phase.STOPPED
		_whir.stop()
	else:
		_turn_hint()


func _process(delta: float) -> void:
	var busy := false
	if phase != Phase.READY:
		busy = true
		_clock += delta
	if phase == Phase.PULLING:
		_set_lever(smoothstep(0.0, 1.0, _clock / 0.4 if _clock < 0.45 else 1.0 - (_clock - 0.45) / 0.5))
		if _clock > 0.4 and not _whir.playing:
			_whir.play()
		if _clock > 0.4:
			_spin(delta, clampf((_clock - 0.4) / 0.5, 0.0, 1.0))
		if _clock > 0.95:
			phase = Phase.TURNING
			_clock = 0.0
			_set_lever(0.0)
			_show_buttons()
			_turn_hint()
	elif phase == Phase.TURNING:
		_spin(delta, 1.0)
		if _clock > PATIENCE:
			stop_reel()
	for reel: int in 3:
		if _settling[reel] < 0.6:
			_settling[reel] += delta
			_reels.spots[reel] = float(stops[reel]) + 0.12 * exp(-9.0 * _settling[reel]) * sin(_settling[reel] * 34.0)
			busy = true
	if phase == Phase.STOPPED and _settling[2] > 0.5:
		_settle()
	var meter := float(CasinoSlots.meter(self))
	if not is_equal_approx(_shown, meter):
		_shown = move_toward(_shown, meter, maxf(absf(meter - _shown) * 3.0, 4.0) * delta)
		_show_meter()
		busy = true
	if _ringing > 0.0:
		_ringing -= delta
		busy = true
		if _ringing <= 0.0:
			_bell.stop()
			for row: CasinoBulbs in _bulbs:
				row.chase(3.0)
	_reels.refresh()
	if not busy:
		set_process(false)


func _spin(delta: float, share: float) -> void:
	for reel: int in range(stopped, 3):
		var speed: float = SPEEDS[reel] * share
		_reels.spots[reel] = fposmod(_reels.spots[reel] + speed * delta, CasinoSlots.STOPS)
		_reels.smear[reel] = speed * 0.007 # Sharp enough to aim by.


func _settle() -> void:
	phase = Phase.READY
	var line := CasinoSlots.line_at(_data, stops)
	var won := CasinoSlots.pay(_data, line)
	var jackpot := line == [0, 0, 0]
	if jackpot:
		won = CasinoSlots.meter(self)
		CasinoSlots.set_meter(self, CasinoSlots.METER_AGAIN)
	else:
		CasinoSlots.set_meter(self, CasinoSlots.meter(self) + BET)
	Casino.pay(self, won - BET)
	CasinoSlots.catch_coins(self, won)
	fact("casino_slots_giant")
	if jackpot:
		_ring(9.0, true)
		sound("casino_slots_payout", Vector3(0, 0.5, 0.6), 4.0, 0.8)
		Captions.say(self, "Three comets. The meter is yours: %d chips." % won, 7.0)
		var casino := Casino.of(self)
		if casino != null:
			casino.tell(&"slots_jackpot", {"name": _data.name, "chips": won})
		Casino.win(self, "slots", won - BET)
		if _voice == null:
			_voice = Voice.add_to(self, Vector3(0, 2.6, 0.4), 0.0)
		get_tree().create_timer(2.0, false).timeout.connect(_voice.speak.bind("casino_slots/jackpot_comet"))
	elif won > 0:
		sound("casino_slots_payout" if won > 20 else "casino_slots_clink", Vector3(0, 0.5, 0.6), 0.0, 0.85)
		var comets := line.count(0)
		Captions.say(self, "Pays %d.%s" % [won, "  One comet short." if comets == 2 else ""], 3.0)
	_show_buttons()
	_ready_hint()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		if phase == Phase.READY:
			pull()
		else:
			stop_reel()


func _begin() -> void:
	Casino.stake(self)
	_ready_hint()


## Leaving with the reels turning costs nothing.
func _leave() -> void:
	if phase != Phase.READY:
		phase = Phase.READY
		_whir.stop()
		_set_lever(0.0)
		_show()


func _ready_hint() -> void:
	if _station.in_use():
		_station.say_hint("Chips %d      [Space]  Pull for %d, then stop each reel yourself" % [Casino.chips(self), BET])


func _turn_hint() -> void:
	_station.say_hint("[Space]  Stop the %s reel as the comet crosses the line" % ["first", "second", "last"][stopped])


func _show() -> void:
	for reel: int in 3:
		_reels.spots[reel] = float(stops[reel])
		_reels.smear[reel] = 0.0
	_show_meter()
	_reels.refresh()
	_show_buttons()


func _show_meter() -> void:
	# As in a mileage counter, a digit turns only while all the ones after it pass from 9 to 0.
	var part := fposmod(_shown, 1.0)
	var rest := floori(_shown)
	for digit: int in DIGITS:
		var now := rest % 10
		_reels.spots[3 + DIGITS - 1 - digit] = now + part
		part = part if now == 9 else 0.0
		rest /= 10


func _show_buttons() -> void:
	for reel: int in 3:
		var lit := phase == Phase.TURNING and reel == stopped
		_buttons[reel].material_override = Blocks.material("#ff7a3c g2.4" if lit else "#7a2a20 r0.4")


func _set_lever(down: float) -> void:
	_lever.rotation.x = -0.1 + clampf(down, 0.0, 1.0) * 1.3


func _ring(seconds: float, bell: bool) -> void:
	_ringing = seconds
	if bell:
		_bell.play()
	for row: CasinoBulbs in _bulbs:
		row.chase(14.0)
	set_process(true)


func _make_glass() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(CasinoSlots.lit("comet"))
	var look := func(middle: Vector3, size: Vector2, part: Rect2, glow: float) -> void:
		CasinoSlots.pane(tool, Transform3D(Basis.IDENTITY, middle), size, Rect2(part.position / 1024.0, part.size / 1024.0), Color(glow, glow, glow))
	look.call(Vector3(0, 2.52, FACE), Vector2(1.8, 0.738), Rect2(1, 1, 1022, 418), 1.1)
	look.call(Vector3(0, 0.66, FACE), Vector2(1.5, 0.366), Rect2(1, 421, 1022, 248), 0.8)
	look.call(Vector3(0, 1.03, FACE), Vector2(1.6, 0.25), Rect2(1, 671, 1022, 158), 0.95)
	var glass := part(tool.commit(), Vector3.ZERO)
	glass.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reels = CasinoSlotsReels.new(_data, 1.0)
	for reel: int in 3:
		_reels.window(Transform3D(Basis.IDENTITY, REEL_AT + Vector3((reel - 1) * APART, 0, 0)), Vector2(0.45, 0.66), reel, reel)
	for digit: int in DIGITS:
		_reels.window(Transform3D(Basis.IDENTITY, Vector3(0.03 + (digit - 2) * 0.118, 1.03, FACE + 0.004)), Vector2(0.108, 0.17), 3 + digit, CasinoSlotsReels.DIGITS)
	_reels.finish()
	add_child(_reels)
	# Bulbs up both sides and over the top, all running to the comet.
	for side: float in [-1.0, 1.0]:
		_bulbs.append(CasinoBulbs.along(self, PackedVector3Array([Vector3(side * 0.98, 0.42, FACE + 0.01), Vector3(side * 0.98, 2.94, FACE + 0.01), Vector3(side * 0.1, 2.94, FACE + 0.01)]), 0.1, CasinoBulbs.AMBER, 3.0, 0.02))
	for row: CasinoBulbs in _bulbs:
		row.visibility_range_end = 0.0


func _make_lever() -> void:
	_lever = pivot(LEVER)
	cylinder(0.09, 0.16, Vector3.ZERO, "chrome", _lever).rotation.z = PI / 2.0
	tube([Vector3(0.02, 0, 0), Vector3(0.05, 0.9, 0)], 0.028, "chrome", _lever)
	ball(0.1, Vector3(0.052, 0.96, 0), "#c8302a r0.2", _lever)
	_set_lever(0.0)


func capture() -> Dictionary:
	return {"stops": stops}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("stops", [])
	for reel: int in mini(kept.size(), 3):
		stops[reel] = posmod(int(kept[reel]), CasinoSlots.STOPS)
	_show()
