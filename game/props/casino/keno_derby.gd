class_name CasinoKenoDerby
extends Prop
## The mechanical derby: seven painted horses on slots round a turf table, under glass.
##
## The order of finish is drawn from the horses' weights as the gate opens (CasinoKenoRace),
## and each horse then gallops its own way to the moment it was given. Lena calls what is
## there to be seen. The odds on the cloth don't know how a horse feels today, but the stable
## notes on the rail do, and a poor day can be oiled away.
##
## The origin is on the ground under the middle, and the player bets from the front, at +Z.

signal finished(order: Array[int])

const GROUP := &"casino_keno_derby"
const NAMES: Array[String] = ["Paper Moon", "Hob's Fuse", "Sunday Hat", "Tall Story", "Mister Tuesday", "Second Helping", "Slow Waltz"]
const CLASS: Array[float] = [0.45, -0.25, 0.9, 0.0, 0.2, -0.55, -0.9]
const STAYS: Array[float] = [-0.1, -0.35, 0.05, 0.25, -0.15, 0.1, 0.35] # Better over two laps, or worse.
const STYLE: Array[float] = [0.05, 0.16, 0.0, -0.08, 0.06, -0.02, -0.15] # Goes out fast, or comes late.
const PATIENCE := "Patience"
const TURF := 0.8
const HALF := 1.12 # Half of each straight.
const INNER := 0.29
const LANE := 0.076
const LINE := 0.62 # The finish line, on the near straight.
const CLOTH := Vector3(0, 0.846, 1.2)
const LAP := 15.0 # Seconds for the winner, for one lap.
const STRIDE := 0.24 # Seconds lost for each stride behind.
const CHIP := 5
const COMING := 5 # Photographs taken before the gray horse is there.

const RACE_VIEW: Array[Vector3] = [Vector3(0, 2.0, 1.5), Vector3(0, 0.8, 0.0)]
const LINE_VIEW: Array[Vector3] = [Vector3(0.75, 1.42, 1.3), Vector3(0.5, 0.82, 0.5)]

enum Phase { BETS, CALL, RACE, AFTER }

var phase := Phase.BETS
var race := 1
var laps := 1
var feeling: Array[int] = []
var remarks: Array[int] = []
var form: Array[Array] = [] # Each horse's last finishes, newest first.
var looks: Array[Dictionary] = []
var prices: Array[Array] = []
var bets: Dictionary[String, int] = {} # "horse:kind"
var photos := 0
var photo: Dictionary = {}
var is_gray_here := false
var oiled := -1
## Turns of the crank a second while somebody holds it; below 0 when the motor drives.
var hand_speed := -1.0
## For tests: the weights to run the next race by.
var rigged: Array[float] = []

var _late: Array[float] = []
var _wobble: Array[Array] = []
var _at: Array[float] = []
var _horses: Array[CasinoKenoHorse] = []
var _clock := 0.0
var _long := LAP # Seconds the winner takes.
var _done: Array[int] = []
var _leader := -1
var _places: Array[int] = []
var _said_at := 0.0
var _turned := false
var _pick := Vector2i(2, 0)
var _station: PropStation
var _layout: CasinoKenoLayout
var _cloth: MeshInstance3D
var _stacks: Dictionary[String, HotelChipStack] = {}
var _tote: Label3D
var _notes: CasinoKenoReading
var _print: MeshInstance3D
var _tray: Interactable
var _caller: CasinoKenoCaller
var _hooves: AudioStreamPlayer3D
var _flash: MeshInstance3D
var _wait := 0.0
var _crank: Node3D
var _cups: Array[Interactable] = []
var _view := Transform3D.IDENTITY
var _eye := Vector3(0, 1.92, 1.95)
var _focus := Vector3(0, 0.83, 0.42)
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in NAMES.size():
		looks.append(CasinoKenoHorse.usual(i))
		form.append([])
		_at.append(0.0)
	_make_track()
	for i: int in NAMES.size():
		_add_horse(i)
	_layout = CasinoKenoLayout.new()
	_layout.names = NAMES
	_layout.looks = looks
	_cloth = CasinoKenoKit.canvas(self, _layout, CasinoKenoLayout.PIXELS, CasinoKenoLayout.SIZE, 0.16)
	_cloth.rotation.x = -PI / 2.0
	_cloth.position = CLOTH
	_station = station("Bet on the derby", "", Vector3(2.3, 0.22, 0.34), Vector3(0, 0.96, 1.32), _eye, _focus)
	_station.field_of_view = 66.0
	_view = _station.view.transform
	_station.began.connect(_sit)
	_station.finished.connect(_stand)
	_station.pressed.connect(_on_pressed)
	_notes = CasinoKenoReading.create("notes", _write_notes)
	_notes.position = Vector3(-1.48, 0.852, 1.2)
	_roll_form()
	add_child(_notes)
	_tray = handle("Take the photograph", Vector3(0.26, 0.14, 0.24), Vector3(1.5, 0.9, 1.2), _take_photo)
	_tray.enabled = false
	_caller = CasinoKenoCaller.new()
	_caller.position = Vector3(0, 0.6, 1.0)
	add_child(_caller)
	_hooves = loop("loop_casino_keno_hooves", Vector3(0, TURF, 0), -6.0, 12.0)
	handle("Ring for the race", Vector3(0.14, 0.2, 0.16), Vector3(1.24, 0.96, 1.3), func(_player: Player) -> void: start_race())
	_make_crank()
	for i: int in NAMES.size():
		_cups.append(handle("Oil slot %d, %s" % [i + 1, NAMES[i]], Vector3(0.24, 0.14, 0.12), Vector3(-1.05 + i * 0.35, 1.02, -0.98), func(player: Player) -> void: _oil(i, player)))
	_new_race()
	remember()
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino != null:
		casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"comet":
				sound("casino_keno_post", Vector3(0, 1.0, 0), -8.0))


static func find(near: Node) -> CasinoKenoDerby:
	return near.get_tree().get_first_node_in_group(GROUP) as CasinoKenoDerby if near.is_inside_tree() else null


func capture() -> Dictionary:
	return {"race": race, "laps": laps, "feeling": feeling, "remarks": remarks, "form": form, "looks": looks, "photos": photos, "photo": photo, "gray": is_gray_here, "oiled": oiled}


func restore(state: Dictionary) -> void:
	race = int(state.get("race", race))
	laps = int(state.get("laps", laps))
	photos = int(state.get("photos", 0))
	photo = (state.get("photo", {}) as Dictionary).duplicate(true)
	oiled = int(state.get("oiled", -1))
	for i: int in NAMES.size():
		if state.has("feeling"):
			feeling[i] = int(state.feeling[i])
			remarks[i] = int(state.remarks[i])
			form[i] = (state.form[i] as Array).map(func(place: Variant) -> int: return int(place))
	var kept: Array = state.get("looks", [])
	if bool(state.get("gray", false)):
		_bring_gray()
	for i: int in kept.size():
		if i < looks.size():
			dress(i, {"coat": int(kept[i].coat), "silks": int(kept[i].silks), "cap": int(kept[i].cap)})
	_price()
	_show_photo()
	_notes.refresh()


# --- The horses and the book

func weights(with_today: bool) -> Array[float]:
	var made: Array[float] = []
	for i: int in NAMES.size():
		made.append(exp(CLASS[i] + STAYS[i] * (1.0 if laps == 2 else -1.0) + (feeling[i] * CasinoKenoRace.TODAY if with_today else 0.0)))
	return made


func _roll_form() -> void:
	feeling.clear()
	remarks.clear()
	for i: int in NAMES.size():
		feeling.append(CasinoKenoRace.feeling())
		remarks.append(randi() % 5)
		while form[i].size() < 5: # Races run before anybody came.
			form[i].append(0)
	if form[0][0] == 0:
		for past: int in 5:
			var order := CasinoKenoRace.order(CasinoKenoRace.run(weights(false)))
			for place: int in order.size():
				form[order[place]][past] = place + 1


func _new_race() -> void:
	laps = 1 + int(race % 3 == 0)
	oiled = -1
	bets.clear()
	_layout.result = []
	_price()


func _price() -> void:
	var made := CasinoKenoRace.chances(weights(false))
	prices.clear()
	for kind: int in 3:
		prices.append((made[kind] as Array).map(func(chance: float) -> Vector2i: return CasinoKenoRace.odds(chance)))
	_layout.prices = prices
	CasinoKenoKit.redraw(_cloth)
	_show_bets()
	_tote.text = "RACE %d\n%s\nPLACE YOUR BETS" % [race, "ONE LAP" if laps == 1 else "TWO LAPS"]


## Today's notes, and what each horse has done lately.
func _write_notes() -> Dictionary:
	var blocks: Array = [{"title": "Stable notes", "center": true, "points": 46}, {"small": "Race %d, %s. Written at the rail this morning." % [race, "one lap" if laps == 1 else "two laps"], "center": true}, {"line": true}]
	for i: int in NAMES.size():
		blocks.append({"text": "%d  %s" % [i + 1, NAMES[i]], "points": 27})
		blocks.append({"hand": "Oiled. Runs quietly." if oiled == i else CasinoKenoRace.remark(feeling[i], remarks[i]), "points": 34})
	if is_gray_here:
		blocks.append({"text": "8  Patience", "points": 27})
		blocks.append({"hand": "Not entered. Fed anyway.", "points": 34})
	var past: Array = [{"title": "Form", "center": true, "points": 46}, {"small": "The last five races, newest first", "center": true}, {"line": true}]
	var rows: Array = [["", "Horse", "Finished", "Likes"]]
	for i: int in NAMES.size():
		rows.append([str(i + 1), NAMES[i], " ".join(form[i].slice(0, 5).map(func(place: int) -> String: return str(place))), "two laps" if STAYS[i] > 0.15 else "one lap" if STAYS[i] < -0.12 else "either"])
	past.append({"columns": rows})
	past.append({"gap": 14})
	past.append({"small": "The odds are made from form and distance. They are chalked before anybody has been down to the stable, so they never know who squeaks."})
	return {"name": "the stable notes", "style": "typed", "size": [0.24, 0.32], "pages": [blocks, past]}


func dress(horse: int, look: Dictionary) -> void:
	looks[horse] = look
	_horses[horse].dress(look)
	if horse < NAMES.size():
		CasinoKenoKit.redraw(_cloth)


func _add_horse(i: int) -> void:
	var horse := CasinoKenoHorse.new(i + 1)
	horse.look = looks[i]
	add_child(horse)
	_horses.append(horse)
	_place(i, 0.0, 0.0)


# --- Betting

func staked() -> int:
	var sum := 0
	for key: String in bets:
		sum += bets[key]
	return sum


func bet(horse: int, kind: int, by := CHIP) -> bool:
	if phase != Phase.BETS:
		return false
	if staked() + by > Casino.chips(self):
		Captions.say(self, "Every chip you have is down already.", 2.5)
		return false
	var key := "%d:%d" % [horse, kind]
	bets[key] = bets.get(key, 0) + by
	if bets[key] <= 0:
		bets.erase(key)
	sound("hotel_chips", CLOTH + CasinoKenoLayout.square(horse, kind), -12.0, randf_range(0.92, 1.1))
	_show_bets()
	return true


func _show_bets() -> void:
	for key: String in _stacks:
		if not bets.has(key):
			_stacks[key].show_amount(0)
	for key: String in bets:
		if not _stacks.has(key):
			var stack := HotelChipStack.new()
			stack.position = CLOTH + CasinoKenoLayout.square(key.get_slice(":", 0).to_int(), key.get_slice(":", 1).to_int()) + Vector3(0.03, 0.001, 0)
			add_child(stack)
			_stacks[key] = stack
		_stacks[key].show_amount(bets[key])


func _sit() -> void:
	Casino.stake(self)
	if _tween != null:
		_tween.kill()
	_station.view.transform = _view
	_choose(_pick)
	_hint()


func _stand() -> void:
	_layout.chosen = Vector2i(-1, -1)
	CasinoKenoKit.redraw(_cloth)


## Moves the camera to look from one point at another.
func _look(at: Array[Vector3], seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	var from := _station.view.transform
	var to := Transform3D(Basis.looking_at(at[1] - at[0]), at[0] - _station.position)
	_tween = create_tween()
	_tween.tween_method(func(share: float) -> void: _station.view.transform = from.interpolate_with(to, smoothstep(0.0, 1.0, share)), 0.0, 1.0, seconds)


func _on_pressed(event: InputEvent) -> void:
	if phase != Phase.BETS:
		return
	var step := Vector2i(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")), int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
	if step != Vector2i.ZERO:
		_choose(Vector2i(posmod(_pick.x + step.x, NAMES.size()), posmod(_pick.y + step.y, 3)))
		_hint()
	elif event.is_action_pressed(&"fire"):
		bet(_pick.x, _pick.y)
		_hint()
	elif Captions.picked(event) == 0:
		start_race()
	elif Captions.picked(event) == 1:
		bet(_pick.x, _pick.y, 25)
		_hint()
	elif Captions.picked(event) == 2:
		bets.clear()
		_show_bets()
		sound("hotel_chips", CLOTH, -12.0, 0.8)
		_hint()


func _choose(square: Vector2i) -> void:
	_pick = square
	_layout.chosen = square
	CasinoKenoKit.redraw(_cloth)


func _hint() -> void:
	if not _station.in_use():
		return
	_station.say_hint("%s to %s, %s    [W] [A] [S] [D] Move   [Space] Bet 5   [2] Bet 25   [3] Clear   [1] Start the race    Chips: %d" % [NAMES[_pick.x], CasinoKenoRace.KINDS[_pick.y], CasinoKenoRace.written(prices[_pick.y][_pick.x]), Casino.chips(self) - staked()])


# --- The race

func start_race() -> void:
	if phase != Phase.BETS:
		return
	phase = Phase.CALL
	if _station.in_use():
		_station.say_hint("[Esc]  Step away")
		_look(RACE_VIEW, 1.6)
	_long = LAP * laps * (1.0 if laps == 1 else 0.92)
	_late = CasinoKenoRace.run(rigged if not rigged.is_empty() else weights(true))
	rigged = []
	if is_gray_here:
		_late.append(maxf(_late.max(), 1.0) + 1.0) # Always last, and never far.
	_wobble.clear()
	for i: int in _late.size():
		_wobble.append([STYLE[i] if i < STYLE.size() else -0.05, randf_range(-0.06, 0.06), randf_range(-0.06, 0.06), randf_range(-0.05, 0.05)])
		_at[i] = 0.0
	_done.clear()
	_leader = -1
	_clock = 0.0
	_said_at = 0.0
	_turned = false
	_places = []
	_wait = 3.4
	_tote.text = "RACE %d\nTHEY'RE AT\nTHE POST" % race
	sound("casino_keno_post", Vector3(0, 1.0, 0), -4.0)
	set_process(true)


## How far round a horse is, from 0 to 1, at a moment of the race.
func progress(horse: int, time: float) -> float:
	var arrives := _long + _late[horse] * STRIDE
	var u := time / arrives
	if u >= 1.0: # Past the post they ease up.
		return 1.0 + 0.09 / laps * (1.0 - exp(-(time - arrives) * 2.0))
	var made := u
	for k: int in 4:
		made += float(_wobble[horse][k]) * sin((k + 1) * PI * u) / ((k + 1) * PI) * 1.4
	return clampf(made, 0.0, 1.0)


func _process(delta: float) -> void:
	match phase:
		Phase.CALL:
			_wait -= delta
			if _wait <= 0.0:
				phase = Phase.RACE
				sound("casino_keno_gate", Vector3(LINE, TURF, 0.6), -2.0)
				_hooves.play()
				_caller.say(["off"], true)
				_said_at = 2.4
		Phase.RACE:
			var rate := 1.0 if hand_speed < 0.0 else hand_speed
			_hooves.stream_paused = rate < 0.05
			_hooves.pitch_scale = clampf(0.8 + rate * 0.25, 0.5, 1.5)
			if hand_speed < 0.0:
				_crank.rotation.x -= delta * 5.0
			_clock += delta * rate
			_run()
		Phase.AFTER:
			_wait -= delta
			_clock += delta
			if _wait > 1.6:
				for i: int in _late.size():
					_at[i] = progress(i, _clock)
					_place(i, _at[i], 0.3)
			elif _wait > 0.0: # The chain draws them back to the gate.
				for i: int in _late.size():
					_place(i, 1.0 + (_at[i] - 1.0) * _wait / 1.6, 0.0)
			else:
				for i: int in _late.size():
					_place(i, 0.0, 0.0)
				phase = Phase.BETS
				set_process(false)
				if _station.in_use():
					Casino.stake(self)
					_look([_eye, _focus], 0.8)
					_hint()


func _run() -> void:
	for i: int in _late.size():
		_at[i] = progress(i, _clock)
		_place(i, _at[i], 1.0)
		if _at[i] >= 1.0 and not _done.has(i):
			_done.append(i)
			if _done.size() == 1:
				sound("camera_flash", Vector3(LINE, 1.0, 0.8), -6.0)
				_flash.visible = true
				get_tree().create_timer(0.12, false).timeout.connect(_flash.hide)
	var order: Array[int] = []
	order.assign(range(_late.size()))
	order.sort_custom(func(a: int, b: int) -> bool: return _at[a] > _at[b] if _at[a] < 1.0 or _at[b] < 1.0 else _late[a] < _late[b])
	if _clock >= _said_at and _done.is_empty():
		_call_race(order)
	if _done.size() == _late.size() or (_done.size() >= 4 and _clock > _long + 1.8):
		_finish()


## Says what is happening, from where the horses are.
func _call_race(order: Array[int]) -> void:
	var front := order[0]
	var share := _at[front]
	_tote.text = "RACE %d\n%d  %d  %d  %d\n%s" % [race, order[0] + 1, order[1] + 1, order[2] + 1, order[3] + 1, "LAP %d OF 2" % (1 + int(share > 0.5)) if laps == 2 else "RUNNING"]
	if _caller.is_busy():
		return
	var gap := (_at[front] - _at[order[1]]) * laps
	if share > 0.76 and not _turned:
		_turned = true
		_caller.say(["stretch"])
		if _station.in_use():
			_look(LINE_VIEW, 1.2)
		_said_at = _clock + 1.9
	elif front != _leader:
		_caller.say([_voice(front), "lead" if _leader >= 0 else "front"])
		_leader = front
		_said_at = _clock + 2.6
	elif not _places.is_empty() and share > 0.3:
		var riser := -1
		for i: int in order.size():
			if i > 0 and i < 4 and _places.find(order[i]) - i >= 2:
				riser = order[i]
				break
		if riser >= 0:
			_caller.say([_voice(riser), "moving"])
		elif gap < 0.012:
			_caller.say([_voice(front), "and", _voice(order[1]), "together"])
		elif gap > 0.05:
			_caller.say([_voice(front), "clear"])
		else:
			_caller.say([_voice(front), "still", _voice(order[1]), "second"])
		_said_at = _clock + 3.0
	else:
		_caller.say([_voice(order[-1]), "last"])
		_said_at = _clock + 2.6
	_places = order.duplicate()


static func _voice(horse: int) -> String:
	return "h%d" % (horse + 1)


func _finish() -> void:
	phase = Phase.AFTER
	_wait = 4.6
	_hooves.stop()
	var entered: Array[float] = []
	entered.assign(_late.slice(0, NAMES.size()))
	var order := CasinoKenoRace.order(entered)
	var behind: Array[float] = []
	for i: int in NAMES.size(): # In lengths of a horse, on the table.
		behind.append(_late[i] * STRIDE / (_long / laps) * _lap_length(3.0) / CasinoKenoHorse.LONG)
	photo = {"race": race, "names": NAMES, "behind": behind, "has_guest": photos >= 1 or is_gray_here, "guest": maxf(3.2 - photos * 0.8, -0.05)}
	var close: bool = behind[order[1]] < 0.2
	var change := 0
	var won := 0
	for key: String in bets:
		var horse := key.get_slice(":", 0).to_int()
		var kind := key.get_slice(":", 1).to_int()
		if order.find(horse) <= kind:
			var gain := CasinoKenoRace.winnings(bets[key], prices[kind][horse])
			change += gain
			won += gain
			if kind == CasinoKenoRace.WIN:
				Casino.win(self, "races", gain)
		else:
			change -= bets[key]
	var line := "%s wins, %s. %s is second, %s third." % [NAMES[order[0]], CasinoKenoPhoto.margin(behind[order[1]]).replace("by a nose", "in a photograph"), NAMES[order[1]], NAMES[order[2]]]
	if not bets.is_empty():
		line += "  %+d" % change
		Casino.pay(self, change)
		if won > 0:
			sound("hotel_chips", CLOTH, -4.0)
		fact("casino_races")
	var says: Array[String] = []
	if close:
		says.append("photo")
	says.append_array([_voice(order[0]), "wins"])
	_caller.say(says, true, line)
	_tote.text = "RACE %d\n1st %d   2nd %d   3rd %d\n%s" % [race, order[0] + 1, order[1] + 1, order[2] + 1, NAMES[order[0]].to_upper()]
	for place: int in order.size():
		form[order[place]].push_front(place + 1)
		form[order[place]].resize(5)
	race += 1
	for i: int in NAMES.size():
		feeling[i] = CasinoKenoRace.feeling()
		remarks[i] = randi() % 5
	var said := _tote.text
	_new_race()
	_tote.text = said
	_layout.result = order.slice(0, 3)
	CasinoKenoKit.redraw(_cloth)
	_notes.refresh()
	_show_photo()
	sound("casino_keno_print", Vector3(1.5, 0.9, 1.1), -6.0)
	finished.emit(order)


# --- The photograph, the oil and the crank

func _show_photo() -> void:
	if _print != null:
		_print.queue_free()
		_print = null
	_tray.enabled = not photo.is_empty()
	if photo.is_empty():
		return
	_print = CasinoKenoPhoto.picture(photo, self)
	_print.rotation = Vector3(-PI / 2.0, 0.06, 0)
	_print.position = Vector3(1.5, 0.858, 1.2)


func _take_photo(player: Player) -> void:
	if photo.is_empty():
		return
	var held := Held.new(&"casino_keno_photo", "Photograph, race %d" % int(photo.race), Vector3(0.18, 0.005, 0.112))
	held.pose = Transform3D(Basis.from_euler(Vector3(1.25, 0.12, 0)), Vector3(0.1, -0.09, -0.27))
	held.mass = 0.02
	held.verb = "Look closer"
	var face := CasinoKenoPhoto.picture(photo, held)
	face.rotation.x = -PI / 2.0
	var shown := photo.duplicate()
	held.on_use = func(by: Player) -> void:
		var near := held.pose.origin.x < 0.05
		held.pose.origin = Vector3(0.1, -0.09, -0.27) if near else Vector3(0.0, -0.01, -0.19)
		if near:
			return
		if not bool(shown.has_guest):
			Captions.say(by, "Seven horses, and the line down the middle.", 3.5)
		elif float(shown.guest) > 0.0:
			Captions.say(by, "There is an eighth horse in the picture. Gray, with nobody up.", 4.5)
		else:
			Captions.say(by, "The gray one has it by a nose. No bets were taken on the gray one.", 4.5)
	Hands.of(player).take(held)
	sound("page", _tray.position, -10.0)
	photos += 1
	photo = {}
	_show_photo()
	if photos >= COMING and not is_gray_here:
		_await_gray()


## The gray horse is put in the eighth slot when nobody sees it done.
func _await_gray() -> void:
	var timer := Timer.new()
	timer.wait_time = 1.0
	add_child(timer)
	timer.timeout.connect(func() -> void:
		var casino := Casino.of(self)
		if is_gray_here:
			timer.queue_free()
		elif phase == Phase.BETS and not _station.in_use() and (casino == null or not casino.is_watched(to_global(_spot(NAMES.size(), 0.0).origin))):
			_bring_gray()
			_notes.refresh()
			timer.queue_free())
	timer.start()


func _bring_gray() -> void:
	if is_gray_here:
		return
	is_gray_here = true
	looks.append(CasinoKenoHorse.GRAY.duplicate())
	_at.append(0.0)
	_add_horse(NAMES.size())


func _oil(horse: int, player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.id != &"casino_keno_oil":
		Captions.say(self, "A brass cup, for oil. There is a can on the paint bench." if feeling[horse] >= 0 else "A brass cup, and dry. There is an oil can on the paint bench.", 3.5)
		return
	if phase != Phase.BETS:
		Captions.say(self, "Not while they're running.", 2.5)
		return
	sound("plant_oil", _cups[horse].position, -6.0)
	if feeling[horse] >= 0:
		Captions.say(self, "%s was running sweetly already." % NAMES[horse], 3.0)
		return
	if oiled >= 0:
		Captions.say(self, "House rule: one drop a race. %s had it." % NAMES[oiled], 3.5)
		return
	feeling[horse] = 0
	oiled = horse
	_notes.refresh()
	Captions.say(self, "%s stops squeaking. The odds don't know." % NAMES[horse], 3.5)


func _make_crank() -> void:
	var hub := Vector3(2.24, 0.62, 0.0)
	_crank = pivot(hub)
	cylinder(0.05, 0.05, Vector3.ZERO, "pent_brass", _crank).rotation.z = PI / 2.0
	box(Vector3(0.02, 0.26, 0.035), Vector3(0.03, 0.1, 0), "pent_brass", _crank)
	cylinder(0.018, 0.11, Vector3(0.09, 0.21, 0), "#c8452f r0.4", _crank).rotation.z = PI / 2.0
	var turning := station("Turn the crank", "Hold [Space] to turn      [Esc]  Let go", Vector3(0.24, 0.6, 0.6), hub + Vector3(0.12, 0.08, 0), Vector3(2.55, 1.85, 0.75), Vector3(0.2, 0.8, 0.0))
	turning.name = "Crank"
	turning.field_of_view = 62.0
	CasinoKenoKit.face(turning, PI / 2.0)
	var beat := Timer.new()
	beat.wait_time = 0.05
	add_child(beat)
	var tooth := [0.0]
	beat.timeout.connect(func() -> void:
		var held := turning.is_held()
		hand_speed = move_toward(maxf(hand_speed, 0.0), 1.5 if held else 0.0, 0.05)
		if held and phase == Phase.BETS:
			start_race()
		_crank.rotation.x -= hand_speed * 0.05 * 5.0
		tooth[0] += hand_speed * 0.05
		if tooth[0] > 0.3:
			tooth[0] = 0.0
			sound("clock_tick", hub, -12.0, 0.7))
	turning.began.connect(func() -> void:
		hand_speed = 0.0
		beat.start())
	turning.finished.connect(func() -> void: # The motor takes over.
		hand_speed = -1.0
		beat.stop())


# --- The table

static func _lap_length(lane: float) -> float:
	return 4.0 * HALF + TAU * (INNER + lane * LANE)


## A place on a lane's slot, for a share of one lap counted from the finish line.
func _spot(lane: float, share: float) -> Transform3D:
	var r := INNER + lane * LANE
	var s := fposmod(share, 1.0) * _lap_length(lane)
	var at := Vector3.ZERO
	var yaw := 0.0
	var first := HALF - LINE
	if s < first:
		at = Vector3(LINE + s, 0, r)
	elif s < first + PI * r:
		var turn := (s - first) / r
		at = Vector3(HALF + sin(turn) * r, 0, cos(turn) * r)
		yaw = turn
	elif s < first + PI * r + 2.0 * HALF:
		at = Vector3(HALF - (s - first - PI * r), 0, -r)
		yaw = PI
	elif s < first + TAU * r + 2.0 * HALF:
		var turn := (s - first - PI * r - 2.0 * HALF) / r
		at = Vector3(-HALF - sin(turn) * r, 0, -cos(turn) * r)
		yaw = PI + turn
	else:
		at = Vector3(-HALF + (s - first - TAU * r - 2.0 * HALF), 0, r)
	return Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, TURF + 0.004, 0))


func _place(horse: int, share: float, gallop: float) -> void:
	var spot := _spot(horse, share * laps)
	if gallop > 0.0:
		var stride := share * laps * 55.0 + horse
		spot = spot * Transform3D(Basis(Vector3.BACK, sin(stride) * 0.09 * gallop), Vector3(0, absf(cos(stride)) * 0.007 * gallop, 0))
	_horses[horse].transform = spot


## A flat band that follows the course between two radii.
func _band(inner: float, outer: float, y: float, material: String) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var count := 0
	for end: int in 2:
		for i: int in 25:
			var turn := PI * i / 24.0 + PI * end
			var middle := Vector3(HALF if end == 0 else -HALF, y, 0)
			var way := Vector3(sin(turn), 0, cos(turn))
			points.append(middle + way * inner)
			points.append(middle + way * outer)
			count += 1
	var indexes := PackedInt32Array()
	for i: int in count:
		var a := i * 2
		var c := ((i + 1) % count) * 2
		indexes.append_array([a, c, a + 1, a + 1, c, c + 1])
	for point: Vector3 in points:
		normals.append(Vector3.UP)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_INDEX] = indexes
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material(material))
	return part(mesh, Vector3.ZERO)


func _make_track() -> void:
	var outer := INNER + LANE * 7.0
	_band(INNER - 0.05, outer + 0.05, TURF + 0.002, "#a9774a r0.95")
	for i: int in 8:
		var r := INNER + LANE * i
		_band(r - 0.0035, r + 0.0035, TURF + 0.0035, "#1b120c r0.8")
	var rail := func(r: float) -> void:
		var path: Array[Vector3] = []
		var posts: Array[Transform3D] = []
		for end: int in 2:
			for i: int in 17:
				var turn := PI * i / 16.0 + PI * end
				path.append(Vector3((HALF if end == 0 else -HALF) + sin(turn) * r, TURF + 0.05, cos(turn) * r))
		path.append(path[0])
		tube(path, 0.004, "#f2ead6 r0.4")
		for i: int in path.size() - 1:
			var steps := maxi(1, roundi(path[i].distance_to(path[i + 1]) / 0.16))
			for j: int in steps:
				posts.append(Transform3D(Basis.IDENTITY, path[i].lerp(path[i + 1], float(j) / steps) - Vector3(0, 0.025, 0)))
		var post := BoxMesh.new()
		post.size = Vector3(0.006, 0.05, 0.006)
		post.material = Blocks.material("#f2ead6 r0.4")
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = post
		many.instance_count = posts.size()
		for i: int in posts.size():
			many.set_instance_transform(i, posts[i])
		var posts_shown := MultiMeshInstance3D.new()
		posts_shown.multimesh = many
		posts_shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		posts_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(posts_shown)
	rail.call(INNER - 0.06)
	rail.call(outer + 0.06)
	# The line, its post with a camera, and the board.
	box(Vector3(0.012, 0.002, outer - INNER + 0.1), Vector3(LINE, TURF + 0.0045, (outer + INNER) / 2.0), "#f4eedd r0.6")
	var post := pivot(Vector3(LINE, TURF, INNER - 0.1))
	cylinder(0.006, 0.15, Vector3(0, 0.075, 0), "#f4eedd r0.4", post)
	ball(0.018, Vector3(0, 0.155, 0), "#c8452f r0.3", post)
	_flash = ball(0.05, Vector3(LINE, TURF + 0.155, INNER - 0.1), "#fff6dc g6")
	_flash.hide()
	rounded(Vector3(1.6, 0.38, 0.04), 0.012, Vector3(0, 1.27, -0.94), "#16241f r0.6") # Over the far rim.
	for side: float in [-1.0, 1.0]:
		cylinder(0.01, 0.12, Vector3(0.6 * side, 1.03, -0.94), "pent_brass")
	_tote = words("", 0.088, Vector3(0, 1.27, -0.915), Color(1.5, 1.05, 0.5), "sign")
	_tote.line_spacing = -8.0
