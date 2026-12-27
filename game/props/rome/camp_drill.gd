class_name RomeCampDrill
extends Prop
## Scene 4.2. Eight hollow men, "like horses hot at hand". The standard behind them
## gives an order by moving, and the player passes it along the line in time.

const MEN := 8
const ORDERS := 12
const SLOWEST := 2.0 # Seconds to answer.
const FASTEST := 0.95
const POSES: Array[String] = ["up", "ground", "left", "right"]
const KEYS: Array[StringName] = [&"forward", &"back", &"left", &"right"]
const READY := "[W] [A] [S] [D]  Pass on what the standard does      [Esc]  Dismiss"

var best := 0
## Not running, or the orders kept so far.
var running := false
var kept := 0
## The order the standard is giving, or -1.
var order := -1

var _station: PropStation
var _men: Array[RomeCampMan] = []
var _standard: Node3D
var _voice: Voice
var _given := 0
var _left := 0.0
var _between := 0.0
var _tween: Tween
var _round := 0


func _ready() -> void:
	var kit := RomeCampKit.new()
	for i: int in MEN:
		var man := RomeCampMan.new()
		man.position = Vector3((i - (MEN - 1) / 2.0) * 0.82, 0, 0.05 * sin(i * 2.4))
		man.rotation.y = 0.05 * sin(i * 5.1)
		add_child(man)
		man.set_up(kit)
		_men.append(man)
	_standard = pivot(Vector3(0, 0, -0.72))
	tube([Vector3(0, 0.1, 0), Vector3(0, 3.0, 0)], 0.022, RomeCampKit.WOOD, _standard)
	tube([Vector3(-0.46, 2.9, 0.02), Vector3(0.46, 2.9, 0.02)], 0.018, RomeCampKit.WOOD, _standard)
	ball(0.05, Vector3(0, 3.04, 0), "#b8923f r0.35 m0.9", _standard)
	RomeCampKit.cloth(_standard, "vexillum", Vector3(0, 2.89, 0.045))
	words("HOLLOW\nMEN", 0.13, Vector3(0, 2.54, 0.075), Color("c49a48"), "serif_bold", _standard)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 2.6))
	_voice.earshot = 12.0
	_station = station("Drill the guard", READY, Vector3(0.6, 0.5, 0.6), Vector3(0, 0.75, 3.2), Vector3(0, 1.78, 4.35), Vector3(0, 1.62, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_dismiss)
	set_process(false)
	loop("loop_rome_camp_night", Vector3(0, 2.0, 3.0), -15.0, 20.0)
	remember()


func _begin() -> void:
	_round += 1
	var mine := _round
	running = false
	kept = 0
	order = -1
	_given = 0
	for man: RomeCampMan in _men:
		man.nod(false)
		man.take("up", 0.3)
	_voice.speak("rome_camp_guard/stand")
	await get_tree().create_timer(1.9, false).timeout
	for i: int in 3: # "Speak the word along."
		if mine != _round:
			return
		_voice.speak("rome_camp_guard/stand_%d" % (i + 1))
		for j: int in range(i * 3, mini(i * 3 + 3, MEN)):
			_men[j].take("rest")
		sound("rome_camp_arms", Vector3(i * 2.0 - 2.0, 1, 0), -6.0)
		await get_tree().create_timer(0.55, false).timeout
	await get_tree().create_timer(0.5, false).timeout
	if mine != _round:
		return
	running = true
	_between = 0.3
	set_process(true)


func _process(delta: float) -> void:
	if order < 0:
		_between -= delta
		if _between <= 0.0:
			if _given >= ORDERS:
				_finish()
			else:
				_signal(randi() % 4)
	else:
		_left -= delta
		if _left <= 0.0:
			_answer(-1)


func _signal(which: int) -> void:
	order = which
	_given += 1
	_left = lerpf(SLOWEST, FASTEST, float(_given - 1) / (ORDERS - 1))
	var to: Transform3D = [Transform3D(Basis.IDENTITY, Vector3(0, 0.42, -0.72)), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.25, -0.72)),
			Transform3D(Basis(Vector3.BACK, 0.55), Vector3(-0.3, 0, -0.72)), Transform3D(Basis(Vector3.BACK, -0.55), Vector3(0.3, 0, -0.72))][which]
	_move_standard(to)
	sound("rome_camp_drum" if which != 1 else "rome_camp_drum_low", Vector3(0, 0.7, 3.2), -4.0)


func _move_standard(to: Transform3D) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_standard, ^"transform", to, 0.22)


func _on_pressed(event: InputEvent) -> void:
	if not running:
		if _round > 0 and _given >= ORDERS and RomeCampKit.fire(event) and _between < -900.0:
			_begin()
		return
	if event.is_echo() or order < 0:
		return
	for i: int in KEYS.size():
		if event.is_action_pressed(KEYS[i]):
			_answer(i)
			return


## The line does what it was told. -1 is nothing at all.
func _answer(which: int) -> void:
	var right := which == order
	order = -1
	if right:
		kept += 1
	_station.say_hint("%d of %d orders kept" % [kept, _given] + ("" if right else "      Too late" if which < 0 else "      Wrong way"))
	_between = lerpf(0.75, 0.4, float(_given) / ORDERS)
	_move_standard(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.72)))
	if right:
		for i: int in MEN:
			_men[i].take(POSES[which], 0.16 + i * 0.025)
		sound("rome_camp_arms", Vector3(0, 1, 0), -2.0, randf_range(0.92, 1.06))
	else:
		for man: RomeCampMan in _men: # Everybody has his own idea.
			man.take(POSES.pick_random(), randf_range(0.2, 0.5))
		var standing := _men.filter(func(man: RomeCampMan) -> bool: return not man.fallen)
		if not standing.is_empty():
			(standing.pick_random() as RomeCampMan).nod(true)
		sound("rome_camp_crest", Vector3(0, 1.5, 0), -4.0, randf_range(0.9, 1.1))


func _finish() -> void:
	running = false
	set_process(false)
	_between = -1000.0
	best = maxi(best, kept)
	var mine := _round
	for i: int in 3:
		for man: RomeCampMan in _men:
			man.take("strike" if i % 2 == 0 else "up", 0.14)
		sound("rome_camp_shields", Vector3(0, 1, 0), 0.0, 0.95 + i * 0.04)
		await get_tree().create_timer(0.42, false).timeout
	for man: RomeCampMan in _men:
		man.take("rest", 0.4)
	if mine != _round:
		return
	_voice.speak("rome_camp_guard/gallant" if kept * 4 >= ORDERS * 3 else "rome_camp_guard/crests")
	_station.say_hint("%d of %d orders kept      Best: %d      [Space]  Again      [Esc]  Dismiss" % [kept, ORDERS, best])
	Rome.play(self, "4.2")


func _dismiss() -> void:
	_round += 1
	running = false
	order = -1
	set_process(false)
	_station.hint = READY
	_move_standard(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.72)))
	for man: RomeCampMan in _men:
		man.take("rest", 0.5)


func capture() -> Dictionary:
	return {"best": best, "fallen": _men.map(func(man: RomeCampMan) -> bool: return man.fallen)}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	var fallen: Array = state.get("fallen", [])
	for i: int in mini(fallen.size(), MEN):
		_men[i].nod(bool(fallen[i]))
