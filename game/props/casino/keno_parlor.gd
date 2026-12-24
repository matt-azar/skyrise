class_name CasinoKenoParlor
extends Prop
## The keno game: the counter, the board of eighty numbers, and the blower whose tubes take
## twenty of eighty numbered balls. The balls that come up are the balls that were in it.
##
## Tickets handed in wait here, at most four for one game. Chips change hands when the
## twentieth ball is up. A game starts when somebody asks, and now and then by itself while
## the player is about. The origin is on the ground at the wall, and the front faces +Z.

signal drawn(number: int)
signal finished(numbers: Array[int])

const GROUP := &"casino_keno_parlor"
const BALLS := 80
const DRAWN := 20
const MOST_TICKETS := 4
const BEAT := 1.15 # Seconds from one ball to the next.
const GOOSE := Vector3(3.9, 1.57, 0.47) # The middle of the glass.
const GLASS := 0.42
const BALL := 0.0285
const NECK := 0.55 # Above the middle of the glass.
const LEAN := 0.66 # Radians, how far each tube leans.
const RISE := 1.5 # Metres a second.
const BOARD := Vector3(-0.9, 2.5, 0.07)
const BOARD_SIZE := Vector2(5.0, 1.9)
const IDLE := 75.0 # Seconds between games nobody asked for.
const NEAR := 13.0

var game := 411
var tickets: Array[Dictionary] = [] # marks, price
var called: Array[int] = []
var history: Array[Array] = []
var best := 0
## For tests: these numbers come up first.
var rigged: Array[int] = []

var _playing := false
var _ending := 0.0
var _clock := 0.0
var _next := 0.0
var _speed := 1.0
var _order: Array[int] = []
var _at := PackedVector3Array()
var _going := PackedVector3Array()
var _rest := PackedVector3Array()
var _turns: Array[Basis] = []
var _up: Dictionary[int, float] = {} # Balls in the tubes: how far they have come.
var _balls: MultiMesh
var _board: ShaderMaterial
var _lit := PackedFloat32Array()
var _mine := PackedFloat32Array()
var _number: Label3D
var _notes: Label3D
var _blower: AudioStreamPlayer3D
var _caller: CasinoKenoCaller
var _idle: Timer
var _pays: HotelChipStack
var _hand: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_make_board()
	_make_goose()
	_caller = CasinoKenoCaller.new()
	_caller.position = Vector3(2.4, 3.42, 0.15)
	add_child(_caller)
	_blower = loop("loop_casino_keno_blower", GOOSE, -12.0, 12.0)
	_hand = handle("Hand in your ticket", Vector3(0.5, 0.22, 0.4), Vector3(0, 1.15, 2.2), _take_ticket)
	handle("Start the game", Vector3(0.16, 0.16, 0.16), Vector3(0.5, 1.08, 2.32), func(_player: Player) -> void:
		sound("button", Vector3(0.5, 1.06, 2.32), -6.0)
		call_game())
	handle("Read the last games", Vector3(0.24, 0.12, 0.28), Vector3(-0.52, 1.07, 2.22), func(_player: Player) -> void: _read_history())
	_pays = HotelChipStack.new()
	_pays.position = Vector3(0.1, 1.025, 2.1)
	add_child(_pays)
	_idle = Timer.new()
	_idle.wait_time = IDLE
	_idle.timeout.connect(func() -> void:
		if CasinoKenoKit.is_near(self, NEAR) and get_tree().get_first_node_in_group(&"player").station == null:
			call_game())
	add_child(_idle)
	_idle.start()
	remember()
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino != null:
		casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"comet":
				_board.set_shader_parameter(&"chase", 1.0)
				get_tree().create_timer(40.0, false).timeout.connect(func() -> void: _board.set_shader_parameter(&"chase", 0.0)))


func capture() -> Dictionary:
	return {"game": game, "tickets": tickets, "called": called if not _playing else [], "history": history, "best": best}


func restore(state: Dictionary) -> void:
	game = int(state.get("game", game))
	best = int(state.get("best", 0))
	tickets.clear()
	for ticket: Dictionary in state.get("tickets", []):
		tickets.append({"marks": (ticket.marks as Array).map(func(number: Variant) -> int: return int(number)), "price": int(ticket.price)})
	history.clear()
	for past: Array in state.get("history", []):
		history.append(past.map(func(number: Variant) -> int: return int(number)))
	called.clear()
	_up.clear()
	for number: Variant in state.get("called", []):
		called.append(int(number))
		_up[int(number) - 1] = 9.0
	for i: int in BALLS:
		_at[i] = _in_tube(i)[0] if _up.has(i) else _rest[i]
	_place_balls()
	_show()


func is_drawing() -> bool:
	return _playing


## Also true for the moments after, while the result is read out.
func is_busy() -> bool:
	return _playing or _ending > 0.0


## Where to look from to see the board and the blower.
func watch_view() -> Transform3D:
	var eye := Vector3(0.45, 1.95, 5.7)
	return global_transform * Transform3D(Basis.looking_at(Vector3(0.45, 2.12, 0) - eye), eye)


## Takes a ticket for the next game. False if there is no room or not enough chips.
func hand_in(ticket: Dictionary) -> bool:
	if is_drawing():
		Captions.say(self, "This game has started. Hand it in for the next one.", 3.0)
		return false
	if tickets.size() >= MOST_TICKETS:
		Captions.say(self, "Four tickets are in already. Start the game.", 3.0)
		return false
	var staked: int = tickets.reduce(func(sum: int, other: Dictionary) -> int: return sum + int(other.price), 0)
	if staked + int(ticket.price) > Casino.chips(self):
		Captions.say(self, "That is more than your chips can cover.", 3.0)
		return false
	if tickets.is_empty():
		called.clear() # The board is wiped for the new game.
	tickets.append({"marks": (ticket.marks as Array).duplicate(), "price": int(ticket.price)})
	sound("casino_keno_stamp", Vector3(0, 1.05, 2.2), -3.0)
	Captions.say(self, "Stamped for game %d. %s in." % [game + 1, "One ticket" if tickets.size() == 1 else CasinoKenoKit.in_words(tickets.size()).capitalize() + " tickets"], 3.0)
	_show()
	return true


func call_game() -> void:
	if _playing:
		return
	_playing = true
	_ending = 0.0
	_clock = 0.0
	_speed = 1.0
	_next = 2.6
	game += 1
	called.clear()
	_order.assign(range(1, BALLS + 1))
	_order.shuffle()
	for i: int in range(rigged.size() - 1, -1, -1):
		_order.erase(rigged[i])
		_order.push_front(rigged[i])
	rigged.clear()
	_up.clear()
	for i: int in BALLS:
		_going[i] = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	_pays.show_amount(0)
	_blower.play()
	_caller.say(["closing"], true)
	_idle.start()
	_show()
	set_process(true)


## The balls come up faster for the rest of this game.
func hurry() -> void:
	if _playing:
		_speed = 3.0
		_caller.hush()


func _process(delta: float) -> void:
	if _ending > 0.0:
		_ending -= delta
		if _ending <= 0.0:
			set_process(false)
			return
	if _playing:
		_clock += delta * _speed
		if _clock >= _next and called.size() < DRAWN:
			_next += BEAT
			_up[_order[called.size()] - 1] = 0.0
			called.append(_order[called.size()])
			sound("casino_keno_ball", GOOSE + Vector3(0, NECK, 0), -8.0, randf_range(0.93, 1.07))
			_show()
			if _speed < 2.0:
				_caller.say(CasinoKenoCaller.number(called[-1]), true, "%s." % called[-1])
			drawn.emit(called[-1])
		elif called.size() == DRAWN and _clock >= _next + 0.5:
			_settle()
	_move_balls(minf(delta, 0.033))


func _settle() -> void:
	_playing = false
	_ending = 4.5
	_blower.stop()
	history.push_front(called.duplicate())
	history.resize(mini(history.size(), 6))
	var change := 0
	var most := 0
	var paid := 0
	var says: Array[String] = []
	for ticket: Dictionary in tickets:
		var marks: Array = ticket.marks
		var caught := marks.filter(func(number: int) -> bool: return called.has(number)).size()
		var pays := CasinoKenoPaper.pays(marks.size(), caught, int(ticket.price))
		most = maxi(most, caught)
		paid += pays
		change += pays - int(ticket.price)
		says.append("%d of %d%s" % [caught, marks.size(), " pays %d" % pays if pays > 0 else ""])
	if not tickets.is_empty():
		Casino.pay(self, change)
		best = maxi(best, most)
		_pays.show_amount(mini(paid, 900))
		if paid > 0:
			sound("hotel_chips", _pays.position, -4.0)
		var line := "c%d" % clampi(most, 4, 6) if most >= 4 else "over_pay" if paid > 0 else "over_none"
		_caller.say([line], true, "%s: %s.  %+d" % [Voice.text_of(CasinoKenoCaller.FILE + line).trim_suffix("."), "; ".join(says), change])
		if most >= 4:
			Casino.win(self, "keno", maxi(change, 0))
		fact("casino_keno")
	else:
		_caller.say(["over"], true)
	tickets.clear()
	_show()
	finished.emit(called)


func _take_ticket(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item == null or hands.item.id != &"casino_keno_ticket":
		Captions.say(self, "Write a ticket first: at the slope on either side, or in one of the chairs.", 4.0)
		return
	Casino.stake(self)
	if hand_in(hands.item.data):
		hands.discard()


func _read_history() -> void:
	sound("page", Vector3(-0.5, 1.05, 2.2), -10.0)
	if history.is_empty():
		Captions.say(self, "The clipboard is ruled and dated. Nothing has been written on it today.", 4.0)
		return
	var counts: Dictionary[int, int] = {}
	for past: Array in history:
		for number: int in past:
			counts[number] = counts.get(number, 0) + 1
	var hot: Array[int] = []
	hot.assign(counts.keys())
	hot.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b])
	Captions.say(self, "Game %d: %s.\nSeen most in the last %d: %s. The balls don't know that." % [game, ", ".join(history[0].map(func(number: int) -> String: return str(number))), history.size(), ", ".join(hot.slice(0, 5).map(func(number: int) -> String: return str(number)))], 9.0)


## Everything the board tells.
func _show() -> void:
	_lit.fill(0.0)
	_mine.fill(0.0)
	for number: int in called:
		_lit[number - 1] = 1.0
	var lines: Array[String] = []
	for ticket: Dictionary in tickets:
		var caught := 0
		for number: int in ticket.marks:
			_mine[number - 1] = 1.0
			caught += int(called.has(number))
		lines.append("%d of %d" % [caught, (ticket.marks as Array).size()])
	_board.set_shader_parameter(&"lit", _lit)
	_board.set_shader_parameter(&"mine", _mine)
	_number.text = str(called[-1]) if not called.is_empty() else "--"
	_notes.text = "GAME %d\nBALL %d\n\n%s" % [game + int(not _playing and called.is_empty()), called.size(), "YOUR TICKETS\n" + "\n".join(lines) if not lines.is_empty() else "TICKETS\nAT THE\nCOUNTER"]


# --- The balls

func _move_balls(delta: float) -> void:
	var pool := GLASS - BALL - 0.004
	for i: int in BALLS:
		if _up.has(i):
			if _up[i] < 9.0:
				_up[i] += delta * RISE * (1.0 if _speed < 2.0 else 2.0)
				var spot := _in_tube(i)
				_at[i] = spot[0]
				if spot[1] > 0.5:
					_up[i] = 9.0
			continue
		if not _playing:
			_at[i] = _at[i].move_toward(_rest[i], delta * (0.35 + _at[i].distance_to(_rest[i]) * 5.0))
			continue
		var at := _at[i]
		var going := _going[i]
		var side := Vector2(at.x, at.z)
		var out := side.length()
		going.y -= 3.6 * delta
		if out < 0.14 and at.y < 0.26: # The jet of air.
			going.y += (13.0 - 24.0 * maxf(at.y, 0.0)) * delta
		if at.y < -0.1: # Down the sides and back to the middle.
			going.x -= at.x * 9.0 * delta
			going.z -= at.z * 9.0 * delta
		at += going * delta
		if at.length() > pool:
			var normal := at.normalized()
			at = normal * pool
			going = going.bounce(normal) * 0.62 + Vector3(randf_range(-0.35, 0.35), 0.1, randf_range(-0.35, 0.35))
		_at[i] = at
		_going[i] = going
		_turns[i] = Basis(Vector3(at.z, 0.2, -at.x).normalized(), going.length() * delta * 9.0) * _turns[i]
	_place_balls()


## A drawn ball's place, and whether it has come to rest.
func _in_tube(i: int) -> Array:
	var turn := called.find(i + 1)
	var side := -1.0 if turn % 2 == 0 else 1.0
	var neck := Vector3(0, NECK, 0)
	var along := Vector3(sin(LEAN) * side, cos(LEAN), 0)
	var stop := 0.05 + BALL * 2.06 * (9.5 - turn / 2)
	var start := Vector3(0, GLASS - 0.06, 0)
	var first := neck.y - start.y
	var gone: float = _up[i]
	if gone < first:
		return [start.lerp(neck, gone / first), 0.0]
	return [neck + along * minf(gone - first, stop), float(gone - first >= stop)]


func _place_balls() -> void:
	var data := PackedFloat32Array()
	data.resize(BALLS * 16)
	for i: int in BALLS:
		var turn := Basis.IDENTITY if _up.has(i) else _turns[i]
		var at := _at[i]
		var j := i * 16
		data[j] = turn.x.x
		data[j + 1] = turn.y.x
		data[j + 2] = turn.z.x
		data[j + 3] = at.x
		data[j + 4] = turn.x.y
		data[j + 5] = turn.y.y
		data[j + 6] = turn.z.y
		data[j + 7] = at.y
		data[j + 8] = turn.x.z
		data[j + 9] = turn.y.z
		data[j + 10] = turn.z.z
		data[j + 11] = at.z
		data[j + 12] = i + 1
	_balls.buffer = data


func _make_goose() -> void:
	part(Shapes.sphere(Vector3.ONE * GLASS * 2.0, Blocks.material("#dff4f0 r0.04 a0.09"), 32), GOOSE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		var neck := GOOSE + Vector3(0, NECK, 0)
		var along := Vector3(sin(LEAN) * side, cos(LEAN), 0)
		var pipe := part(Shapes.tube(PackedVector3Array([neck, neck + along * 0.68]), BALL + 0.006, Blocks.material("#dff4f0 r0.04 a0.16"), 12), Vector3.ZERO)
		pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tube([neck + along * 0.675, neck + along * 0.7], BALL + 0.01, "pent_brass")
	var luck := RandomNumberGenerator.new()
	luck.seed = 80
	# At rest they lie in layers in the bottom of the glass.
	var spots := PackedVector3Array()
	var y := -(GLASS - BALL - 0.004)
	while spots.size() < BALLS:
		var wide := sqrt(maxf(pow(GLASS - BALL - 0.004, 2) - y * y, 0.0))
		var ring := wide
		while ring > -0.001 and spots.size() < BALLS:
			var count := maxi(1, floori(TAU * ring / (BALL * 2.08)))
			for i: int in count:
				var turn := TAU * i / count + y * 40.0
				spots.append(Vector3(cos(turn) * ring, y + luck.randf_range(-0.003, 0.003), sin(turn) * ring))
			ring -= BALL * 2.08
		y += BALL * 1.72
	spots.resize(BALLS)
	var who: Array = range(BALLS)
	for i: int in range(BALLS - 1, 0, -1):
		var j := luck.randi_range(0, i)
		var kept: int = who[i]
		who[i] = who[j]
		who[j] = kept
	_rest.resize(BALLS)
	for i: int in BALLS:
		_rest[who[i]] = spots[i]
		_turns.append(Basis.from_euler(Vector3(luck.randf() * TAU, luck.randf() * TAU, luck.randf() * TAU)))
	_at = _rest.duplicate()
	_going.resize(BALLS)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://game/props/casino/keno_ball.gdshader") as Shader
	skin.set_shader_parameter(&"numbers", load("res://art/textures/casino_keno/balls.png"))
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = BALL
	ball_mesh.height = BALL * 2.0
	ball_mesh.radial_segments = 14
	ball_mesh.rings = 7
	ball_mesh.material = skin
	_balls = MultiMesh.new()
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.use_custom_data = true
	_balls.mesh = ball_mesh
	_balls.instance_count = BALLS
	_balls.custom_aabb = AABB(Vector3(-0.6, -0.5, -0.5), Vector3(1.2, 1.8, 1.0))
	var drawn_balls := MultiMeshInstance3D.new()
	drawn_balls.multimesh = _balls
	drawn_balls.position = GOOSE
	drawn_balls.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	drawn_balls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn_balls)
	_place_balls()


func _make_board() -> void:
	_lit.resize(BALLS)
	_mine.resize(BALLS)
	_board = ShaderMaterial.new()
	_board.shader = load("res://game/props/casino/keno_board.gdshader") as Shader
	_board.set_shader_parameter(&"face", load("res://art/textures/casino_keno/board.png"))
	var glass := QuadMesh.new()
	glass.size = BOARD_SIZE
	glass.material = _board
	part(glass, BOARD).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_number = words("--", 0.42, Vector3(2.4, 3.02, 0.075), Color(2.2, 1.25, 0.45), "sign")
	_notes = words("", 0.105, Vector3(2.4, 2.17, 0.075), Color(1.1, 0.95, 0.65), "sign")
	_notes.line_spacing = -6.0
	_show()
