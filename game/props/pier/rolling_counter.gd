class_name PierRollingCounter
extends PierRollingGame
## Redemption: where tickets turn into prizes. A machine on the counter shows how
## many the player has and chews up what is spent. Small things are restocked.
## There is one of each big thing, and once bought its place stays empty. If it
## gets lost, the counter keeps it for its owner.

const CASE_Y := 0.965
const CASE_Z := -0.2
const LOW := 1.2
const HIGH := 1.74
const SHELF_Z := -1.46
const HINT := "[A] [D]  Look along the shelves     [Click] or [Space]  %s     [Esc]  Leave"
## Where each prize stands, how it is turned, and where its card is from it.
const PLACES: Dictionary[String, Array] = {
	"hat": [Vector3(-2.1, CASE_Y, CASE_Z), 0.2], "fish": [Vector3(-1.72, CASE_Y, CASE_Z), 0.3], "frog": [Vector3(-1.38, CASE_Y, CASE_Z), 0.5],
	"whistle": [Vector3(-1.04, CASE_Y, CASE_Z), 0.0], "kazoo": [Vector3(-0.7, CASE_Y, CASE_Z), 1.0], "nose": [Vector3(-0.36, CASE_Y, CASE_Z), 0.0],
	"stars": [Vector3(-2.05, LOW, SHELF_Z), 0.0], "pinwheel": [Vector3(-1.6, LOW, SHELF_Z), 0.0], "yoyo": [Vector3(-1.15, LOW, SHELF_Z), 0.7], "gull": [Vector3(-0.6, LOW, SHELF_Z), 0.35],
	"globe": [Vector3(-2.0, HIGH, SHELF_Z), 0.0], "airship": [Vector3(-1.35, HIGH, SHELF_Z), 1.15], "music_box": [Vector3(-0.65, HIGH, SHELF_Z), 0.25],
	"bear": [Vector3(0.72, 1.12, -1.32), 0.0],
}
const CHEW := 1.7 # Seconds.
const NECK := 1.0 # The farthest the bear's head turns, in radians.

var picked := 0
## The big things that were bought. Their places stay empty.
var gone: Array[String] = []

var _shown: Dictionary[String, PierRollingPrize] = {}
var _tags: MultiMeshInstance3D
var _reels: PierRollingReels
var _strip: MeshInstance3D
var _machine: Node3D
var _bell_lamp: OmniLight3D
var _chewing := 0.0
var _chewed := 0
var _buying := ""


func _ready() -> void:
	remember()
	_tags = cards(PLACES.size(), Vector2(0.085, 0.085))
	for kind: String in PLACES:
		_set_out(kind)
	_make_machine()
	open_desk("Look over the prizes", Vector3(4.6, 1.0, 0.7), Vector3(0, 1.25, -0.1))
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	# The bear is only ever looking somewhere else than he was.
	var now_and_then := Timer.new()
	now_and_then.wait_time = 1.3
	now_and_then.autostart = true
	now_and_then.timeout.connect(_look_round)
	add_child(now_and_then)
	set_process(false)
	FloorManager.when_complete(_find_pier)


func capture() -> Dictionary:
	return {"gone": gone}


func restore(state: Dictionary) -> void:
	gone.assign(state.get("gone", []))
	for kind: String in PLACES:
		_set_out(kind)


func _find_pier() -> void:
	var pier := Pier.of(self)
	if pier != null:
		pier.changed.connect(_count)
		_reels.turn_to(pier.tickets(), true)


func _count() -> void:
	if _chewing <= 0.0:
		_reels.turn_to(mini(Pier.of(self).tickets(), 9999))


func kinds() -> Array[String]:
	var made: Array[String] = []
	made.assign(PLACES.keys())
	return made


## Puts a prize in its place, or clears it, and turns its card.
func _set_out(kind: String) -> void:
	var is_gone := kind in gone
	if is_gone and _shown.has(kind):
		_shown[kind].queue_free()
		_shown.erase(kind)
	elif not is_gone and not _shown.has(kind):
		var prize := PierRollingPrize.new(kind)
		_shown[kind] = prize
		add_child(prize)
		prize.position = PLACES[kind][0]
		prize.rotation.y = PLACES[kind][1]
		if kind == "pinwheel":
			prize.set_process.call_deferred(false)
	var at: Vector3 = PLACES[kind][0]
	var in_case := at.z > -1.0
	var tag := at + (Vector3(0, 0.035, 0.115) if in_case else Vector3(0, -0.052, 0.178) if kind != "bear" else Vector3(0, -0.09, 0.42))
	var small := Basis(Vector3.RIGHT, -0.45 if in_case else 0.0) * Basis.from_scale(Vector3.ONE * (0.55 if in_case else 0.85 if kind != "bear" else 1.5))
	set_card(_tags, kinds().find(kind), "YOURS" if is_gone else str(PierRollingPrize.PRIZES[kind].price), Transform3D(small, tag))


func _begin() -> void:
	desk.field_of_view = 50.0
	set_process(true)
	_choose(picked, true)


func _stop() -> void:
	_buying = ""


func _on_pressed(event: InputEvent) -> void:
	if not _buying.is_empty():
		return
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"back") or wheel(event) < 0:
		_choose(picked + 1)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"forward") or wheel(event) > 0:
		_choose(picked - 1)
	elif is_press(event):
		buy(kinds()[picked])


func _choose(index: int, at_once := false) -> void:
	picked = posmod(index, PLACES.size())
	var kind := kinds()[picked]
	var about := PierRollingPrize.PRIZES[kind]
	var at: Vector3 = PLACES[kind][0]
	if kind == "bear":
		look_from(at + Vector3(0.05, 0.42, 1.55), at + Vector3(0, 0.34, 0), 4.0, at_once)
	elif at.z > -1.0:
		look_from(at + Vector3(0.05, 0.38, 0.5), at + Vector3(0, 0.03, 0), 5.0, at_once)
	else:
		look_from(at + Vector3(0.06, 0.2, 0.85), at + Vector3(0, 0.07, 0), 5.0, at_once)
	if not at_once:
		sound("pier_rolling_tick", at, -16.0, randf_range(0.95, 1.05))
	var price: int = about.price
	var have := Pier.of(self).tickets() if Pier.of(self) != null else 0
	if kind in gone:
		Captions.say(self, "%s. Already yours." % about.title, 9.0)
		desk.say_hint(HINT % "Take it again")
	else:
		Captions.say(self, "%s, %d tickets.  %s" % [about.title, price, about.words], 9.0)
		desk.say_hint(HINT % ("Buy" if have >= price else "Needs %d more" % (price - have)))


## Buys the prize if there are enough tickets, and puts it in the player's hands.
func buy(kind: String) -> bool:
	var pier := Pier.of(self)
	var price: int = PierRollingPrize.PRIZES[kind].price
	if kind in gone:
		if _is_about(kind):
			Captions.say(self, "You already have it.", 2.0)
			return false
		_hand_over(kind)
		return true
	if pier == null or not pier.spend(price):
		var short := price - (pier.tickets() if pier != null else 0)
		Captions.say(self, "%d more ticket%s, then it is yours." % [short, "" if short == 1 else "s"], 3.0)
		sound("pier_rolling_clank", _machine.position, -12.0, 0.8)
		return false
	_buying = kind
	_chewing = CHEW
	_chewed = price
	_reels.turn_to(mini(pier.tickets(), 9999))
	sound("pier_rolling_chew", _machine.position, -4.0)
	look_from(Vector3(1.55, 1.42, 0.62), Vector3(1.75, 1.1, -0.2), 5.0)
	set_process(true)
	if not PierRollingPrize.PRIZES[kind].has("small"):
		gone.append(kind)
	return true


func _process(delta: float) -> void:
	if _chewing > 0.0:
		_chewing -= delta
		var share := 1.0 - _chewing / CHEW
		_strip.visible = share < 0.85
		_strip.position.z = lerpf(0.3, 0.05, share / 0.85)
		_machine.rotation.z = sin(_chewing * 71.0) * 0.012 * float(share < 0.85)
		_machine.position.y = 0.95 + absf(sin(_chewing * 53.0)) * 0.004 * float(share < 0.85)
		if _chewing <= 0.0:
			_machine.rotation.z = 0.0
			_machine.position.y = 0.95
			_strip.hide()
			_finish_sale()
	move_camera(delta)
	if not desk.in_use() and _chewing <= 0.0:
		set_process(false)


func _finish_sale() -> void:
	var kind := _buying
	_count()
	_buying = ""
	if kind.is_empty(): # The player walked off while it chewed. A big prize waits here, and a small one costs nothing.
		if not PierRollingPrize.PRIZES[_last_kind()].has("small"):
			_set_out(_last_kind())
		else:
			Pier.of(self).award(_chewed)
		return
	sound("pier_rolling_chime", _machine.position, -6.0)
	if kind == "bear":
		say_bear()
	_set_out(kind)
	_hand_over(kind)


## What the camera last rested on, which is what was being bought.
func _last_kind() -> String:
	return kinds()[picked]


func say_bear() -> void:
	add_voice(Vector3(1.9, 2.4, -1.9))
	say("bear_sold")


func _hand_over(kind: String) -> void:
	var player := desk.player if desk.in_use() else get_tree().get_first_node_in_group(&"player") as Player
	Captions.hush(self)
	desk.leave()
	Hands.of(player).take(PierRollingPrize.new(kind))
	Captions.say(self, "%s. It is yours." % PierRollingPrize.PRIZES[kind].title, 3.0)


## Whether the player still has it, in the hand or lying somewhere on the floor.
func _is_about(kind: String) -> bool:
	if Hands.has(self, "pier_" + kind):
		return true
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	for lying: Node in floors.floor_root.find_children("Dropped*", "RigidBody3D", true, false):
		if (lying as Hands.Dropped).item.id == StringName("pier_" + kind):
			return true
	return false


## The bear's head turns toward the player, but never while anybody looks.
func _look_round() -> void:
	if not _shown.has("bear") or desk.in_use():
		return
	var pier := Pier.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if pier == null or player == null:
		return
	var head := _shown["bear"].head
	var away := player.camera.global_position - head.global_position
	if away.length() > 16.0 or absf(away.y) > 3.0 or pier.is_watched(head.global_position + global_basis.z * 0.2 + Vector3.UP * 0.1):
		return
	var way := _shown["bear"].global_basis.inverse() * away
	head.rotation.y = clampf(atan2(way.x, way.z), -NECK, NECK)
	head.rotation.x = clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.25, 0.3)


func _make_machine() -> void:
	const CAST := "#4a5a56 r0.5 m0.4"
	const BRASS := "#a8874a r0.4 m0.7"
	_machine = pivot(Vector3(1.75, 0.95, -0.22))
	var mold := PierRollingMold.new()
	mold.box(Vector3(0.36, 0.05, 0.3), Vector3(0, 0.025, 0), CAST, Vector3.ZERO, 0.012)
	mold.box(Vector3(0.32, 0.23, 0.24), Vector3(0, 0.16, -0.01), CAST, Vector3.ZERO, 0.02)
	mold.box(Vector3(0.25, 0.085, 0.012), Vector3(0, 0.215, 0.108), "#17120f r0.6", Vector3.ZERO, 0.004)
	mold.box(Vector3(0.265, 0.008, 0.02), Vector3(0, 0.262, 0.112), BRASS, Vector3.ZERO, 0.003)
	mold.box(Vector3(0.265, 0.008, 0.02), Vector3(0, 0.168, 0.112), BRASS, Vector3.ZERO, 0.003)
	mold.box(Vector3(0.12, 0.022, 0.03), Vector3(0, 0.085, 0.115), "#17120f r0.7", Vector3.ZERO, 0.003) # The mouth.
	mold.rod(0.012, 0.11, Vector3(0.055, 0.1, 0.125), "#7a4a30 r0.8", Vector3(0, 0, 90))
	mold.rod(0.012, 0.11, Vector3(0.055, 0.07, 0.125), "#7a4a30 r0.8", Vector3(0, 0, 90))
	mold.lathe([Vector2(0.06, 0), Vector2(0.05, 0.01), Vector2(0.018, 0.03), Vector2(0.012, 0.05), Vector2(0, 0.052)], Vector3(0, 0.272, -0.01), BRASS)
	mold.rod(0.01, 0.05, Vector3(0.16, 0.14, -0.02), BRASS, Vector3(0, 0, -90))
	mold.rod(0.006, 0.09, Vector3(0.21, 0.135, -0.02), BRASS)
	mold.ball(Vector3.ONE * 0.026, Vector3(0.21, 0.235, -0.02), "#8f3d31 r0.4")
	part(mold.mesh(), Vector3.ZERO, _machine)
	_reels = PierRollingReels.add(_machine, 4, Vector3(0, 0.215, 0.116), 0.058)
	var strip := PierRollingMold.new()
	for i: int in 5:
		strip.box(Vector3(0.05, 0.0012, 0.052), Vector3(0, 0.0006 * (i % 2), 0.026 + i * 0.053), "#c98a5e r0.95", Vector3(5 if i % 2 else -5, 0, 0), 0.0004)
		strip.box(Vector3(0.03, 0.0004, 0.008), Vector3(0, 0.0018, 0.026 + i * 0.053), "#5a3024 r0.95", Vector3(5 if i % 2 else -5, 0, 0), 0.0001)
	_strip = part(strip.mesh(), Vector3(0, 0.085, 0.3), _machine)
	_strip.hide()
