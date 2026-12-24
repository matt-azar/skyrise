class_name Office80TubeStation
extends Prop
## One wall station of the Aerotube network. Its origin is on the ground at the
## wall. Stations find each other by group, so any number can be placed.
##
## A capsule is handed to the station it is going to at once, and waits there
## out of sight until its travelling time is up. What the player sees and hears
## on the way is only a picture of it.

const GROUP := &"office80_tube_station"
const RUNS := &"office80_tube_run"
const BRASS := Office80Capsule.BRASS
const GLASS := "#54402c r0.07 a0.45"
const DARK := "#2a2620 r0.8"
const PIPE := 0.054
const DEEP := 0.095
const MOUTH := Vector3(-0.17, 1.49, 0.19)
const BASKET := Vector3(0.165, 1.044, 0.135)
const KEY_SIZE := 0.044
const RACK_ROOM := 4
## Meters a second, and seconds lost to valves.
const SPEED := 6.0
const VALVES := 2.6
## Nobody answers a slip while the player stands over the basket.
const SHY := 3.0

## "A" to "F", or "" for the one with the worn label.
@export var letter := "A"
## Which storey it is on. A change of storey takes a little longer.
@export var storey := 0
## Height of the pipe's open end, where runs connect.
@export var rise := 2.7

## Where its next capsule goes.
var to := ""
var rack := RACK_ROOM
## Arrived and not yet opened, oldest first.
var basket: Array[Office80Capsule] = []

## Makes the network faster, for tests.
static var haste := 1.0

var _jobs: Array[Dictionary] = [] # left, what ("arrive", "away", "answer"), capsule, from
var _given: Dictionary = {}
var _hold: Node3D
var _flap: Node3D
var _hammer: Node3D
var _keys: Dictionary[String, Node3D] = {}
var _caps: Dictionary[String, MeshInstance3D] = {}
var _racked: Array[MeshInstance3D] = []
var _bulb: MeshInstance3D
var _glow: OmniLight3D
var _prompts: Dictionary[Interactable, Callable] = {}
var _pad: PropStation
var _page: SubViewport
var _typed := ""
var _suggestion := -1
var _player: Player
var _postmaster := false


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	if to.is_empty():
		to = "E" if id() != "E" else "A"
	_hold = Node3D.new()
	_hold.visible = false
	add_child(_hold)
	_build_pipes()
	_build_mouth()
	_build_plate()
	_build_keys()
	_build_basket()
	_build_rack()
	_build_pad()
	_show_lamp()
	_choose(to, false)
	if get_tree().get_first_node_in_group(GROUP) == self:
		_postmaster = true
		var timer := Timer.new()
		timer.one_shot = true
		add_child(timer)
		timer.timeout.connect(func() -> void:
			send_unasked()
			timer.start(randf_range(480.0, 1000.0)))
		timer.start(randf_range(240.0, 540.0))


func id() -> String:
	return Office80Tubes.WORN if letter.is_empty() else letter


## Where the pipe leaves the station.
func top() -> Vector3:
	return to_global(Vector3(0, rise, DEEP))


static func find(tree: SceneTree, wanted: String) -> Office80TubeStation:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as Office80TubeStation).id() == wanted:
			return node as Office80TubeStation
	return null


## Seconds a capsule takes to another station. An unbuilt one is far away.
func seconds_to(other: Office80TubeStation) -> float:
	if other == null:
		return 8.0
	var way := (other.top() - top()).abs()
	return clampf(VALVES + (way.x + way.y + way.z) / SPEED + (2.0 if other.storey != storey else 0.0), 3.0, 12.0)


# Sending

## Sends a capsule off. It must not be in anybody's hands any more.
func send(capsule: Office80Capsule, where: String, delay := 0.0) -> void:
	var other := find(get_tree(), where)
	var seconds := seconds_to(other)
	if not capsule.is_reply:
		capsule.from = id()
	if other != null:
		other._expect(capsule, "arrive", delay + seconds)
	else:
		_expect(capsule, "away", delay + seconds * 2.0 + randf_range(4.0, 7.0), where)
	var end := other.top() if other != null else top() + Vector3(0, 4, 0)
	get_tree().call_group(RUNS, &"capsule_sent", id(), where, top(), end, seconds / haste, delay / haste)
	_rumble(end, seconds / haste, delay / haste)


func _expect(capsule: Office80Capsule, what: String, seconds: float, where := "") -> void:
	if capsule.get_parent() != null:
		capsule.get_parent().remove_child(capsule)
	_hold.add_child(capsule)
	_jobs.append({"left": seconds, "what": what, "capsule": capsule, "where": where})


func _process(delta: float) -> void:
	if not _jobs.is_empty():
		for job: Dictionary in _jobs.duplicate():
			job.left -= delta * haste
			if job.left <= 0.0:
				_jobs.erase(job)
				_do(job)
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	elif _player.target != null and _prompts.has(_player.target):
		_player.target.prompt = _prompts[_player.target].call()


func _do(job: Dictionary) -> void:
	var capsule: Office80Capsule = job.capsule
	match String(job.what):
		"arrive":
			_land(capsule)
		"away": # Nobody has built that station, but somebody answers.
			var reply := _answer(capsule, job.where)
			capsule.free()
			_land(reply)
		"answer":
			if not capsule in basket:
				return # The player took it back.
			if _watched():
				job.left = 1.5
				_jobs.append(job)
				return
			basket.erase(capsule)
			_settle()
			sound("office80_tube_open", BASKET, -6.0)
			var home := capsule.from
			var reply := _answer(capsule, id())
			capsule.get_parent().remove_child(capsule)
			capsule.free()
			_launch(reply, home, 0.9)


func _watched() -> bool:
	return _player != null and _player.global_position.distance_to(global_position) < SHY


## What `who` sends back for a capsule.
func _answer(capsule: Office80Capsule, who: String) -> Office80Capsule:
	var thing := capsule.contents
	var from := who
	var held: Held
	if thing != null and not thing.data.has("request"):
		held = capsule.take_out()
		if who == Office80Tubes.WORN:
			held = Office80Tubes.change(held)
	else:
		var request: String = thing.data.request if thing != null else ""
		var reply := Office80Tubes.answer(request, who, _given)
		from = reply.from
		held = Office80Tubes.contents(reply)
	var back := Office80Capsule.make(held, from)
	back.is_reply = true
	return back


## Sends the player, or the station nearest them, something they never asked for.
func send_unasked() -> void:
	var near := self as Office80TubeStation
	if _player != null:
		for node: Node3D in get_tree().get_nodes_in_group(GROUP):
			if node.global_position.distance_to(_player.global_position) < near.global_position.distance_to(_player.global_position):
				near = node as Office80TubeStation
	var fresh: Array = (Office80Tubes.data().unasked as Array).filter(func(reply: Dictionary) -> bool:
		return not _given.has(reply.id) and reply.from != near.id())
	if fresh.is_empty() or near.basket.size() > 2:
		return
	var reply: Dictionary = fresh.pick_random()
	var capsule := Office80Capsule.make(Office80Tubes.contents(Office80Tubes.use_reply(reply, reply.get("request", ""), _given)), reply.from)
	capsule.is_reply = true
	var sender := find(get_tree(), reply.from)
	if sender != null:
		sender.send(capsule, near.id())
	else:
		near._expect(capsule, "arrive", 4.0)


# Seen and heard

## Flap, gulp and away up the glass. The capsule itself is already on its list.
func _launch(capsule: Office80Capsule, where: String, wait := 0.0) -> void:
	var ghost := capsule.likeness()
	send(capsule, where, wait + 0.75)
	add_child(ghost)
	ghost.visible = false
	var tween := create_tween()
	tween.tween_interval(wait + 0.01)
	tween.tween_callback(func() -> void: ghost.show())
	tween.tween_property(_flap, ^"rotation:x", -1.5, 0.12)
	tween.parallel().tween_method(_follow.bind(ghost, [MOUTH + Vector3(0, 0.02, 0.24), MOUTH + Vector3(0, 0, 0.02)]), 0.0, 1.0, 0.3)
	tween.tween_callback(func() -> void:
		ghost.hide()
		sound("office80_tube_send", MOUTH, -1.0, randf_range(0.96, 1.05)))
	tween.tween_property(_flap, ^"rotation:x", 0.0, 0.1).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_callback(func() -> void:
		sound("office80_tube_flap", MOUTH, -6.0)
		ghost.show())
	tween.tween_method(_follow.bind(ghost, _leg(-1.0)), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(ghost.queue_free)


## Down the glass, out of the bell mouth and into the basket.
func _land(capsule: Office80Capsule) -> void:
	if capsule.get_parent() == null:
		_hold.add_child(capsule)
	basket.append(capsule)
	var ghost := capsule.likeness()
	add_child(ghost)
	var leg := _leg(1.0)
	leg.reverse()
	leg.append(Vector3(leg[-1].x, 1.2, DEEP))
	sound("office80_tube_arrive", Vector3(0, 2.0, DEEP), 0.0, randf_range(0.95, 1.05))
	ghost.hide()
	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.tween_callback(ghost.show)
	tween.tween_method(_follow.bind(ghost, leg), 0.0, 1.0, 0.42)
	tween.tween_callback(func() -> void:
		sound("office80_tube_thud", BASKET, 0.0, randf_range(0.94, 1.06))
		ghost.queue_free()
		_settle())
	tween.tween_interval(0.35)
	tween.tween_callback(func() -> void:
		sound("office80_tube_bell", Vector3(-0.262, 1.73, 0.07), -5.0))
	tween.tween_property(_hammer, ^"rotation:z", 0.35, 0.04)
	tween.tween_property(_hammer, ^"rotation:z", 0.0, 0.12)
	if not capsule.is_reply and (id() == Office80Tubes.WORN or capsule.contents != null and capsule.contents.data.has("request")):
		_expect_answer(capsule, randf_range(5.0, 9.0))


func _expect_answer(capsule: Office80Capsule, seconds: float) -> void:
	_jobs.append({"left": seconds, "what": "answer", "capsule": capsule, "where": ""})


## Lays the arrived capsules out in the basket, with a hop for the newest.
func _settle() -> void:
	for i: int in basket.size():
		var capsule := basket[i]
		var seen := i >= basket.size() - 3
		var home: Node3D = self if seen else _hold
		if capsule.get_parent() != home:
			capsule.get_parent().remove_child(capsule)
			home.add_child(capsule)
			if seen:
				_hop(capsule)
		if seen:
			var row := i - maxi(0, basket.size() - 3)
			capsule.position = BASKET + [Vector3(0, -0.043, 0.03), Vector3(0.004, -0.043, -0.052), Vector3(-0.004, 0.018, -0.012)][row]
			capsule.rotation.y = [0.05, -0.04, 0.09][row]
	_show_lamp()


func _hop(capsule: Office80Capsule) -> void:
	var tween := create_tween()
	tween.tween_property(capsule.look, ^"position:y", Office80Capsule.RADIUS + 0.035, 0.09).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(capsule.look, ^"rotation:x", 0.5, 0.09)
	tween.tween_property(capsule.look, ^"position:y", Office80Capsule.RADIUS, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _show_lamp() -> void:
	var lit := not basket.is_empty()
	_bulb.material_override = Blocks.material("#ffb23a g2.2" if lit else "#7a4a18 r0.15")
	_glow.visible = lit


## The sound of it going, moving through the building.
func _rumble(end: Vector3, seconds: float, delay: float) -> void:
	var speaker := loop("loop_office80_tube_run", to_local(top()), -40.0, 26.0)
	var start := top()
	var corner := Vector3(end.x, start.y, start.z)
	var turn := Vector3(end.x, start.y, end.z)
	var tween := create_tween()
	tween.tween_interval(delay + 0.01)
	tween.tween_callback(speaker.play)
	tween.tween_property(speaker, ^"volume_db", -9.0, 0.3)
	var spans: Array[float] = [start.distance_to(corner), corner.distance_to(turn), turn.distance_to(end)]
	var whole := maxf(spans[0] + spans[1] + spans[2], 0.1)
	for i: int in 3:
		tween.tween_property(speaker, ^"global_position", [corner, turn, end][i], maxf(seconds - 0.6, 0.1) * spans[i] / whole)
	tween.tween_property(speaker, ^"volume_db", -40.0, 0.4)
	tween.tween_callback(speaker.queue_free)


func _leg(side: float) -> Array[Vector3]:
	var x := 0.17 * side
	var path := Office80Weld.rounded(PackedVector3Array([Vector3(x, 1.63, DEEP), Vector3(x, 1.80, DEEP),
			Vector3(0, 1.97, DEEP), Vector3(0, 2.14, DEEP)]), 0.12, 5)
	var points: Array[Vector3] = []
	points.assign(Array(path))
	points.append(Vector3(0, rise, DEEP))
	return points


func _follow(part: float, ghost: Node3D, path: Array) -> void:
	var length := 0.0
	for i: int in path.size() - 1:
		length += (path[i] as Vector3).distance_to(path[i + 1])
	var left := part * length
	for i: int in path.size() - 1:
		var from: Vector3 = path[i]
		var span := from.distance_to(path[i + 1])
		if left <= span or i == path.size() - 2:
			ghost.transform = Office80Weld.along((path[i + 1] as Vector3) - from, from.lerp(path[i + 1], left / span))
			return
		left -= span


# Using it

func _usable(size: Vector3, at: Vector3, prompt: Callable, action: Callable) -> Interactable:
	var made := handle(prompt.call(), size, at, action)
	_prompts[made] = prompt
	return made


func _use_mouth(player: Player) -> void:
	var held := Hands.of(player).item
	var capsule := held as Office80Capsule
	if capsule == null and Office80Capsule.fits(held):
		_from_rack()
		capsule = Office80Capsule.make(Hands.of(player).give(), id())
	elif capsule != null:
		Hands.of(player).give()
	else:
		_peek(player, held)
		return
	capsule.is_reply = false
	Facts.put("office80.tube_sent", true, ["office80"])
	_launch(capsule, to)


func _peek(player: Player, held: Held) -> void:
	sound("office80_tube_flap", MOUTH, -10.0, 1.1)
	var tween := create_tween()
	tween.tween_property(_flap, ^"rotation:x", -1.1, 0.15)
	tween.tween_interval(0.9)
	tween.tween_property(_flap, ^"rotation:x", 0.0, 0.12)
	Captions.say(player, "Too big for a capsule." if held != null else
			["Warm air, going in.", "Far off, something rattles past.", "It is breathing in. That is only the pump."].pick_random())


func _mouth_prompt() -> String:
	var held := Hands.carried(self)
	if held is Office80Capsule:
		return "Send the %scapsule to %s" % ["empty " if (held as Office80Capsule).contents == null else "", Office80Tubes.title(to)]
	if Office80Capsule.fits(held):
		return "Send %s to %s" % [held.title.to_lower(), Office80Tubes.title(to)]
	return "Open the flap"


func _from_rack() -> void:
	rack = maxi(rack - 1, 1) # There is always one left.
	_show_rack()


func _use_rack(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item is Office80Capsule:
		var back := hands.give() as Office80Capsule
		rack = mini(rack + 1, RACK_ROOM)
		sound("office80_tube_key", Vector3(0, 0.8, 0.1), -6.0, 0.7)
		if back.contents != null:
			hands.take(back.take_out())
		back.queue_free()
		_show_rack()
	elif hands.item == null or Office80Capsule.fits(hands.item):
		if rack == 1:
			Captions.say(player, "There is always one left.")
		_from_rack()
		sound("office80_tube_open", Vector3(0, 0.8, 0.1), -8.0)
		hands.take(Office80Capsule.make(hands.give(), id()))
	else:
		Captions.say(player, "Too big for a capsule.")


func _rack_prompt() -> String:
	var held := Hands.carried(self)
	if held is Office80Capsule:
		return "Put the capsule back" if (held as Office80Capsule).contents == null else "Unpack the capsule"
	return "Take a capsule" if not Office80Capsule.fits(held) else "Put %s in a capsule" % held.title.to_lower()


func _use_basket(player: Player) -> void:
	if basket.is_empty() or basket[-1].get_parent() == _hold:
		Captions.say(player, "Nothing yet.")
		return
	var capsule: Office80Capsule = basket.pop_back()
	remove_child(capsule)
	_settle()
	sound("office80_tube_open", BASKET, -3.0)
	var thing := capsule.take_out()
	if thing != null:
		Hands.of(player).take(thing)
	else:
		Captions.say(player, "Empty.")
	capsule.queue_free()
	rack = mini(rack + 1, RACK_ROOM)
	_show_rack()


func _basket_prompt() -> String:
	return "Look in the basket" if basket.is_empty() else "Open the capsule from " + Office80Tubes.title(basket[-1].from)


func _choose(where: String, by_hand := true) -> void:
	if by_hand:
		sound("office80_tube_key", _keys[where].position, -5.0)
		var tween := create_tween()
		tween.tween_property(_keys[where], ^"position:z", 0.087, 0.05)
		tween.tween_property(_keys[where], ^"position:z", 0.094, 0.1)
		if where == id():
			Captions.say(self, "That is this station.")
			return
	to = where
	for key: String in _caps:
		_caps[key].material_override = Blocks.material("#ffc860 r0.4 g0.9" if key == to else "#e6dcc2 r0.4")
	_draw_slip()


# The pad of slips

func _pad_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event is InputEventJoypadButton and event.is_pressed():
		if event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
			_suggest(1 if event.is_action_pressed(&"right") else -1)
		elif event.is_action_pressed(&"interact"):
			_tear()
		return
	if key == null or not key.pressed or (key.echo and _typed.is_empty()):
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_tear()
		KEY_BACKSPACE:
			_typed = _typed.left(-1)
			_draw_slip()
		KEY_TAB:
			_suggest(-1 if key.shift_pressed else 1)
		_:
			if key.unicode >= 32 and key.unicode != 127 and _typed.length() < 48:
				_typed += char(key.unicode)
				sound("office80_tube_pencil", Vector3(-0.155, 1.02, 0.15), -14.0, randf_range(0.8, 1.25))
				_draw_slip()


func _suggest(step: int) -> void:
	var ideas: Array = Office80Tubes.data().suggestions
	_suggestion = posmod(_suggestion + step, ideas.size())
	_typed = ideas[_suggestion]
	sound("office80_tube_pencil", Vector3(-0.155, 1.02, 0.15), -10.0, 0.8)
	_draw_slip()


## Finishes the slip and leaves it in the player's hand, ready for the flap.
func _tear() -> void:
	var player := _pad.player
	var request := _typed.strip_edges()
	if player == null or request.is_empty():
		return
	sound("office80_tube_tear", Vector3(-0.155, 1.02, 0.15), -5.0)
	_typed = ""
	_draw_slip()
	_pad.leave()
	Hands.of(player).take(Office80Tubes.slip(request, to, id()))


func _draw_slip() -> void:
	if _page == null:
		return
	for old: Node in _page.get_children():
		old.queue_free()
	var using := _pad.in_use()
	_page.add_child(DocumentPage.new(Office80Tubes.slip_sheet(_typed + ("|" if using else ""), to, id()), 0))
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE


# Building it

func _build_pipes() -> void:
	var weld := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		var path := PackedVector3Array(_leg(side))
		path.remove_at(path.size() - 1)
		weld.tube(path, PIPE, GLASS, 20)
	weld.tube(PackedVector3Array([Vector3(0, 2.13, DEEP), Vector3(0, rise, DEEP)]), PIPE, GLASS, 20)
	var high := 2.42
	while high < rise + 0.01:
		var at := Vector3(0, minf(high, rise - 0.012), DEEP)
		weld.lathe([Vector2(PIPE, -0.014), Vector2(0.0605, -0.014), Vector2(0.0625, -0.010), Vector2(0.0625, 0.010), Vector2(0.0605, 0.014), Vector2(PIPE, 0.014)] as Array[Vector2],
				at, BRASS, Vector3.ZERO, 28)
		weld.box(Vector3(0.03, 0.02, DEEP - PIPE), at + Vector3(0, 0, -(DEEP + PIPE) / 2.0), BRASS)
		high += maxf(rise - 0.012 - 2.42, 0.25)
	part(weld.done(), Vector3.ZERO)


func _build_mouth() -> void:
	_flap = pivot(MOUTH + Vector3(0, 0.054, 0.0))
	var weld := Office80Weld.new()
	weld.lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.0575, 0.002), Vector2(0.0575, 0.005), Vector2(0.054, 0.007), Vector2(0.044, 0.007), Vector2(0.042, 0.0055), Vector2(0, 0.0055)] as Array[Vector2],
			Vector3(0, -0.054, 0), BRASS, Vector3(90, 0, 0), 32)
	weld.tube(PackedVector3Array([Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0)]), 0.006, BRASS)
	weld.tube(Office80Weld.rounded(PackedVector3Array([Vector3(-0.018, -0.094, 0.004), Vector3(-0.018, -0.094, 0.02), Vector3(0.018, -0.094, 0.02), Vector3(0.018, -0.094, 0.004)]), 0.008, 3), 0.0032, BRASS)
	part(weld.done(), Vector3.ZERO, _flap)
	_near(words("SEND", 0.015, Vector3(0, -0.045, 0.0062), Color("3a2c1a"), "sign", _flap))
	_usable(Vector3(0.15, 0.17, 0.09), MOUTH + Vector3(0, 0, 0.01), _mouth_prompt, _use_mouth)


func _build_plate() -> void:
	var worn := letter.is_empty()
	var weld := Office80Weld.new()
	weld.cylinder(0.048, 0.004, Vector3(0, 1.4935, 0.1665), "#ddd3b8 r0.25" if not worn else "#b9ab8c r0.7", Vector3(90, 0, 0))
	if worn: # Someone took a key to it.
		for i: int in 7:
			weld.box(Vector3(0.05 - absf(i - 3) * 0.006, 0.0012, 0.0008), Vector3((i % 3 - 1) * 0.004, 1.476 + i * 0.006, 0.1688), "#6b5a3c r0.9", Vector3(0, 0, 14 + (i * 37) % 24))
	# The hammer's bell and the arrival lamp.
	weld.lathe([Vector2(0.036, 0), Vector2(0.036, 0.003), Vector2(0.031, 0.014), Vector2(0.018, 0.022), Vector2(0.004, 0.0245), Vector2(0.004, 0.029), Vector2(0, 0.030)] as Array[Vector2],
			Vector3(-0.262, 1.73, 0.052), BRASS, Vector3(90, 0, 0), 28)
	weld.lathe([Vector2(0.024, 0), Vector2(0.024, 0.004), Vector2(0.021, 0.006)] as Array[Vector2], Vector3(0.262, 1.744, 0.05), BRASS, Vector3(90, 0, 0))
	part(weld.done(), Vector3.ZERO)
	if not worn:
		_near(words(letter, 0.07, Vector3(0, 1.4955, 0.1692), Color("1f4f4c"), "serif_bold"))
	var brass_ink := Color("d8b878")
	_near(words("AEROTUBE", 0.021, Vector3(0, 1.578, 0.1612), brass_ink, "deco"))
	_near(words("" if worn else String(Office80Tubes.data().stations[letter].name).to_upper(), 0.0125, Vector3(0, 1.425, 0.1612), brass_ink, "sign"))
	_near(words("RECEIVE", 0.0125, Vector3(0.17, 1.425, 0.1612), brass_ink, "sign"))
	_hammer = pivot(Vector3(-0.21, 1.70, 0.05))
	var arm := Office80Weld.new().tube(PackedVector3Array([Vector3.ZERO, Vector3(-0.004, 0.034, 0.004), Vector3(-0.011, 0.04, 0.008)]), 0.0018, BRASS, 6)
	arm.add(Shapes.sphere(Vector3.ONE * 0.010, Blocks.material(BRASS), 12), Vector3(-0.012, 0.041, 0.008))
	part(arm.done(), Vector3.ZERO, _hammer)
	_bulb = ball(0.019, Vector3(0.262, 1.744, 0.062), "#7a4a18 r0.15")
	_glow = lamp(Vector3(0.262, 1.744, 0.12), Color("ffb23a"), 0.35, 1.3)
	handle("Ring the bell", Vector3(0.08, 0.08, 0.05), Vector3(-0.262, 1.73, 0.07), func(_by: Player) -> void:
		sound("office80_tube_bell", Vector3(-0.262, 1.73, 0.07), -9.0))
	# The list of stations, typed by the pool and stuck between the legs.
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	card.mesh = quad
	card.position = Vector3(0, 1.742, 0.0315)
	card.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	card.visibility_range_end = 9.0
	var rows: Array = []
	for other: String in Office80Tubes.LETTERS:
		if other != Office80Tubes.WORN:
			rows.append([other, Office80Tubes.data().stations[other].name])
	card.material_override = Office80Sheets.page_material(self, {"style": "typed", "size": [0.18, 0.18], "paper": "e3d9b8", "pages": [[
			{"columns": rows, "points": 70}]]})
	add_child(card)


func _build_keys() -> void:
	for i: int in Office80Tubes.LETTERS.size():
		var key := Office80Tubes.LETTERS[i]
		var at := Vector3(-0.145 + 0.066 * ((i % 4) - (1.5 if i < 4 else 1.0)), 1.284 if i < 4 else 1.213, 0.094)
		_keys[key] = pivot(at)
		_caps[key] = rounded(Vector3(KEY_SIZE, KEY_SIZE, 0.016), 0.006, Vector3.ZERO, "#e6dcc2 r0.4", _keys[key])
		if key != Office80Tubes.WORN:
			_near(words(key, 0.031, Vector3(0, 0, 0.0085), Color("2a2620"), "sign", _keys[key]))
		else:
			box(Vector3(0.018, 0.0012, 0.0006), Vector3(0.002, 0.004, 0.0082), "#a89a78 r0.9", _keys[key]).rotation.z = 0.5
			box(Vector3(0.014, 0.0012, 0.0006), Vector3(-0.002, -0.004, 0.0082), "#a89a78 r0.9", _keys[key]).rotation.z = -0.3
		handle(Office80Tubes.title(key) if key != Office80Tubes.WORN else "The worn key", Vector3(0.064, 0.068, 0.03), at,
				func(_by: Player) -> void: _choose(key))


func _build_basket() -> void:
	_usable(Vector3(0.31, 0.2, 0.21), BASKET + Vector3(0, 0.01, 0.0), _basket_prompt, _use_basket)


func _build_rack() -> void:
	for i: int in RACK_ROOM:
		var stand := part(Office80Capsule.shell(), Vector3([0.21, -0.21, 0.07, -0.07][i], 0.806, 0.09))
		stand.rotation.y = i * 1.3
		_racked.append(stand)
	_show_rack()
	_usable(Vector3(0.6, 0.28, 0.1), Vector3(0, 0.79, 0.12), _rack_prompt, _use_rack)


func _show_rack() -> void:
	for i: int in RACK_ROOM:
		_racked[i].visible = i >= RACK_ROOM - rack


func _build_pad() -> void:
	const SLOPE := deg_to_rad(28)
	var desk := pivot(Vector3(-0.155, 1.007, 0.125) + Vector3(0, cos(SLOPE), sin(SLOPE)) * 0.007)
	desk.rotation.x = SLOPE
	var weld := Office80Weld.new()
	weld.box(Vector3(0.152, 0.012, 0.112), Vector3(-0.045, 0.006, 0), "#ddd4bb r0.95")
	weld.box(Vector3(0.156, 0.005, 0.02), Vector3(-0.045, 0.0125, -0.05), "#6a2f26 r0.7")
	# A pencil, and the cord that keeps it here.
	weld.cylinder(0.0038, 0.12, Vector3(0.07, 0.004, 0.01), "#c79a34 r0.5", Vector3(84, 14, 0))
	weld.cylinder(0.0039, 0.008, Vector3(0.0846, 0.0105, 0.0716), "#b56a5a r0.8", Vector3(84, 14, 0))
	weld.tube(Office80Weld.rounded(PackedVector3Array([Vector3(0.085, 0.01, 0.072), Vector3(0.11, 0.004, 0.06), Vector3(0.105, 0.002, 0.0), Vector3(0.12, 0.002, -0.05), Vector3(0.115, 0.03, -0.09)]), 0.03, 4), 0.0011, "#3a2c22 r0.9", 5)
	part(weld.done(), Vector3.ZERO, desk)
	_page = SubViewport.new()
	_page.size = Vector2i(800, 587)
	_page.disable_3d = true
	add_child(_page)
	var top_slip := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.15, 0.11)
	var ink := StandardMaterial3D.new()
	ink.roughness = 0.8
	ink.albedo_texture = _page.get_texture()
	ink.emission_enabled = true
	ink.emission_energy_multiplier = 0.12
	ink.emission_texture = _page.get_texture()
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = ink
	top_slip.mesh = quad
	top_slip.position = Vector3(-0.045, 0.0152, 0.002)
	top_slip.rotation.x = -PI / 2.0
	top_slip.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	desk.add_child(top_slip)
	var middle := Vector3(-0.19, 1.02, 0.135)
	_pad = station("Write a request", "Type your request      [Tab]  Ideas      [Enter]  Tear it off", Vector3(0.2, 0.08, 0.17), middle,
			middle + Vector3(0, cos(SLOPE), sin(SLOPE)) * 0.23, middle)
	_pad.field_of_view = 50.0
	_pad.pressed.connect(_pad_input)
	_pad.began.connect(_draw_slip)
	_pad.finished.connect(_draw_slip)


func _near(label: Label3D) -> void:
	label.visibility_range_end = 9.0


# Memory

func capture() -> Dictionary:
	var waiting: Array[Dictionary] = []
	for job: Dictionary in _jobs:
		var index := basket.find(job.capsule)
		waiting.append({"left": job.left, "what": job.what, "where": job.where,
			"capsule": Office80Tubes.pack(job.capsule) if index < 0 else {}, "basket": index})
	return {"to": to, "rack": rack, "given": _given.duplicate(), "basket": basket.map(Office80Tubes.pack), "jobs": waiting}


func restore(state: Dictionary) -> void:
	_given = (state.get("given", {}) as Dictionary).duplicate()
	rack = int(state.get("rack", RACK_ROOM))
	_show_rack()
	_choose(state.get("to", to), false)
	for packed: Dictionary in state.get("basket", []):
		var capsule := Office80Tubes.unpack(packed)
		_hold.add_child(capsule)
		basket.append(capsule)
	_settle()
	for job: Dictionary in state.get("jobs", []):
		var index := int(job.basket)
		if index >= 0:
			_expect_answer(basket[index], job.left)
		elif job.what != "answer":
			_expect(Office80Tubes.unpack(job.capsule), job.what, job.left, job.where)
