class_name RomeStreetShoeRack
extends Prop
## The cobbler's worn shoes on their shelves, and the rail where mended ones hang.
## It knows where every pair is. The bench asks it.
##
## One pair is always back, worn out, as soon as nobody is looking.

const GROUP := &"rome_street_shoes"
const SHELVES: Array[float] = [0.62, 1.16]
const SPACING := 0.62
const OLD_SOLE := "#3b2b20 r0.95"

enum At {SHELF, BENCH, RAIL, HAND}

## From this prop's origin to the middle of the rail, and the way it faces.
@export var rail := Vector3(0, 1.6, -5)
@export var rail_yaw := 180.0

## For each pair: where it is, what leather it was given, how neat the work is from 0 to 1.
var pairs: Array[Dictionary] = []
var mended := 0
var crowd := 0 # How often the crowd's pair has come back.

var _spots: Array[Node3D] = []
var _hooks: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _hang: Interactable
var _out := false # The crowd is walking about in them.
var _tickets: Array[Label3D] = []


static func of(from: Node) -> RomeStreetShoeRack:
	return from.get_tree().get_first_node_in_group(GROUP) as RomeStreetShoeRack


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var hanger := pivot(rail)
	hanger.rotation.y = deg_to_rad(rail_yaw)
	for i: int in RomeStreetShoe.PAIRS.size():
		pairs.append({"at": At.SHELF, "leather": 0, "neat": 0.0})
		var x := (i % 3 - 1) * SPACING
		var spot := pivot(Vector3(x, SHELVES[1 - i / 3], 0.04))
		spot.rotation.y = PI + 0.25 * (i % 3 - 1)
		_spots.append(spot)
		_uses.append(handle("", Vector3(0.36, 0.34, 0.36), Vector3(x, SHELVES[1 - i / 3] + 0.15, 0.06), _touch.bind(i)))
		var tag := box(Vector3(0.12, 0.075, 0.003), Vector3(x, SHELVES[1 - i / 3] - 0.055, 0.2), "#d8c8a0 r0.9")
		var name_ := RomeStreet.paint(words(String(RomeStreetShoe.PAIRS[i].name).replace(" ", "\n").replace("best\nshoes", "best"), 0.02, Vector3(0, 0, 0.002), Color("2a2018"), "hand", tag))
		name_.line_spacing = -14.0
		_tickets.append(name_)
		_hooks.append(pivot(Vector3((i - 2.5) * 0.34, 0, 0.09), hanger))
	_hang = handle("Hang them up", Vector3(2.2, 0.7, 0.3), Vector3(0, -0.1, 0.12), func(player: Player) -> void: hang(player), hanger)
	_show()


func ticket(which: int) -> String:
	return RomeStreetShoe.CROWD_TICKETS[crowd % RomeStreetShoe.CROWD_TICKETS.size()] if which == RomeStreetShoe.CROWD else String(RomeStreetShoe.PAIRS[which].ticket)


## The first pair that still wants mending, or -1.
func next() -> int:
	for i: int in pairs.size():
		if pairs[i].at == At.SHELF:
			return i
	return -1


func move(which: int, to: At) -> void:
	pairs[which].at = to
	_show()


## The pair as something to carry. `done` for a mended one.
func carry(which: int, done: bool, player: Player) -> void:
	var item := Held.new(&"rome_shoes:%d" % which, "The " + String(RomeStreetShoe.PAIRS[which].name), Vector3(0.24, 0.2, 0.28))
	item.data = {"pair": which, "done": done}
	item.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0)), Vector3(0.2, -0.36, -0.55))
	item.add_child(RomeStreetShoe.pair(which, _sole(which) if done else OLD_SOLE, not done))
	item.tree_exited.connect(_lost.bind(item.get_instance_id(), which), CONNECT_DEFERRED)
	move(which, At.HAND)
	Hands.of(player).take(item)


## Hangs up what the player carries. Returns false if it isn't mended.
func hang(player: Player) -> bool:
	var item := Hands.of(player).item
	if item == null or not String(item.id).begins_with("rome_shoes"):
		Captions.say(self, "Mended shoes hang here until their owners remember them.")
		return false
	if not bool(item.data.done):
		Captions.say(self, "Not until they have soles.")
		return false
	var which := int(item.data.pair)
	Hands.of(player).discard()
	mended += 1
	move(which, At.RAIL)
	sound("rome_street_tap", rail, -12.0, 0.8)
	Rome.play(self, "1.1")
	if which == RomeStreetShoe.CROWD:
		_come_back()
	elif next() < 0:
		_reopen()
	return true


## Puts back whatever the bench has forgotten.
func settle(on_bench: int) -> void:
	for i: int in pairs.size():
		if int(pairs[i].at) == At.BENCH and i != on_bench:
			pairs[i].at = At.SHELF
	_show()


func capture() -> Dictionary:
	return {"pairs": pairs.duplicate(true), "mended": mended, "crowd": crowd}


func restore(state: Dictionary) -> void:
	mended = int(state.get("mended", 0))
	crowd = int(state.get("crowd", 0))
	var saved: Array = state.get("pairs", [])
	for i: int in mini(saved.size(), pairs.size()):
		var at := int(saved[i].at)
		pairs[i] = {"at": At.SHELF if at == At.HAND else at, "leather": int(saved[i].leather), "neat": float(saved[i].neat)}
	_show()
	if pairs[RomeStreetShoe.CROWD].at == At.RAIL:
		_come_back()


## The crowd's shoes go out walking and come back in the state they were in.
func _come_back() -> void:
	await get_tree().create_timer(4.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		await rome.when_unseen(self, rail, func() -> void:
			_out = true
			move(RomeStreetShoe.CROWD, At.HAND))
		await rome.when_unseen(self, _spots[RomeStreetShoe.CROWD].position, _return_crowd)
	else:
		_return_crowd()


func _return_crowd() -> void:
	crowd += 1
	_out = false
	move(RomeStreetShoe.CROWD, At.SHELF)
	sound("rome_street_leather", _spots[RomeStreetShoe.CROWD].position, -12.0, 0.8)


## When every other pair is done, the morning's customers have worn theirs out again.
func _reopen() -> void:
	await get_tree().create_timer(60.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		await rome.when_unseen(self, rail, _wear_out)


func _wear_out() -> void:
	for i: int in pairs.size():
		if pairs[i].at == At.RAIL:
			pairs[i].at = At.SHELF
	_show()


## Shoes that were dropped and left, or put down on the street, find their own way home.
func _lost(item: int, which: int) -> void:
	if not is_inside_tree():
		return
	var still := instance_from_id(item) as Held
	if (still == null or still.is_queued_for_deletion()) and pairs[which].at == At.HAND and which != RomeStreetShoe.CROWD:
		move(which, At.SHELF)


func _touch(player: Player, which: int) -> void:
	var item := Hands.of(player).item
	if item != null and String(item.id).begins_with("rome_shoes") and not bool(item.data.done):
		var back := int(item.data.pair)
		Hands.of(player).discard()
		move(back, At.SHELF)
		sound("rome_street_leather", _spots[back].position, -12.0)
		if back == which:
			return
	if pairs[which].at != At.SHELF:
		return
	carry(which, false, player)
	sound("rome_street_leather", _spots[which].position, -12.0)
	Captions.say(self, "“" + ticket(which) + "”", 4.5)


func _sole(which: int) -> String:
	return RomeStreetShoe.LEATHERS[int(pairs[which].leather)][1]


func _show() -> void:
	for i: int in pairs.size():
		var here: int = pairs[i].at
		_fill(_spots[i], here == At.SHELF, i, OLD_SOLE, true)
		_fill(_hooks[i], here == At.RAIL, i, _sole(i), false)
		_uses[i].enabled = here == At.SHELF or (here == At.HAND and not (_out and i == RomeStreetShoe.CROWD))
		_uses[i].prompt = "Take the " + String(RomeStreetShoe.PAIRS[i].name) if here == At.SHELF else "Put them back"


func _fill(spot: Node3D, there: bool, which: int, sole: String, worn: bool) -> void:
	for old: Node in spot.get_children():
		old.free()
	if not there:
		return
	var shoes := RomeStreetShoe.pair(which, sole, worn)
	if not worn: # Hung by the heels, soles out, so that the work can be seen.
		shoes.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(82), PI, 0)), Vector3(0, -0.2, 0.02))
		tube([Vector3(0, 0.02, -0.03), Vector3(0.05, -0.07, 0.03), Vector3(-0.05, -0.07, 0.03), Vector3(0, 0.02, -0.03)], 0.002, "#c8b48a r0.9", spot)
	spot.add_child(shoes)
	Blocks.light_from_probes(spot)
