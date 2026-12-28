class_name FreightShelf
extends Prop
## One bay of the lost and found's steel shelving, full of things from one theme.
## All of it is drawn as one mesh. Whatever the player points at can be taken
## down, and its tag read. A thing that is away leaves a gap, and goes back when
## the player brings it, or by itself once nobody is looking for it.

const GROUP := &"freight_bays"
const WIDE := 2.3
const LEVELS: Array[Vector2] = [Vector2(0.1, 0.56), Vector2(0.72, 0.44), Vector2(1.21, 0.42), Vector2(1.68, 0.4), Vector2(2.13, 0.46)] # Height and headroom.
const FRONT := 0.2
const SEEN := 34.0
const HIGH := 2.6 # The shelves, which have a closed back and top.

@export var theme := "unsorted"
@export var fill := 0.8
## Bays with the same number hold the same things. Every bay has its own unless told.
@export var number := 0

var things: Array[Dictionary] = [] # kind, tint, at, yaw, half (width), key, away

var _drawn: MeshInstance3D
var _handle: Interactable
var _aimed := -1
var _built := false
var _close := false # Drawn in full, as the player is near.
var _asked := 0 # How often the drawing has changed, so that an old one isn't put up late.
var _tasks: Array[int] = []
var _plain: ArrayMesh # Kept while the bay is drawn in full, for when the player goes.
var _waits := false # For another thread to finish the drawing.

static var _shared: Dictionary[int, ArrayMesh] = {}
static var _shared_close: Dictionary[int, WeakRef] = {}


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)
	_stock()
	FreightMesh.make_ready()
	_drawn = MeshInstance3D.new()
	_drawn.name = "Things"
	_drawn.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_drawn.visibility_range_end = SEEN
	_drawn.lod_bias = 0.3 # So many small things can be plainer than one alone.
	_drawn.custom_aabb = AABB(Vector3(-1.2, 0, -0.3), Vector3(2.4, 2.9, 0.6))
	add_child(_drawn)
	_handle = Interactable.new()
	_handle.name = "Handle"
	_handle.prompt = ""
	_handle.position = Vector3(0, 1.3, 0.2)
	add_child(_handle)
	Blocks.add_shape(_handle, "Shape", Vector3(WIDE, 2.6, 0.2), Vector3.ZERO)
	_handle.used.connect(_on_used)


## Draws the things. FreightFloor asks for it as the player gets near.
func build() -> void:
	if _built:
		return
	_built = true
	_draw()


func is_built() -> bool:
	return _built


## Draws the things in full, or plainer again once the player has gone.
func come_close(close: bool) -> void:
	if _close != close:
		_close = close
		if _built:
			_draw()


func is_close() -> bool:
	return _close


func show_things(now: bool) -> void:
	if _drawn.visible != now:
		_drawn.visible = now


func shows_things() -> bool:
	return _drawn.visible


func is_waiting() -> bool:
	return _waits


## Points at the thing nearest to where the player looks.
func aim(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	_aimed = -1
	if absf(way.z) < 0.001:
		return
	var at := from + way * ((FRONT - 0.1 - from.z) / way.z)
	var best := 0.35
	for i: int in things.size():
		var thing := things[i]
		var middle: Vector3 = thing.at + Vector3.UP * minf(thing.tall * 0.5, 0.2)
		var off := maxf(absf(at.x - middle.x) - float(thing.half), 0.0) + maxf(absf(at.y - middle.y) - thing.tall * 0.5, 0.0) + absf(at.x - middle.x) * 0.02
		if off < best:
			best = off
			_aimed = i
	var held := Hands.of(player).item
	if _aimed < 0:
		_handle.prompt = ""
	elif things[_aimed].away:
		_handle.prompt = "Put back " + FreightGoods.called(held) if _belongs(held, _aimed) else ""
	else:
		_handle.prompt = "Take " + String(things[_aimed].title).to_lower()
	# Its own place is easy to miss, so anywhere on the bay will do.
	if held != null and held.id == FreightGoods.FIND and held.data.get("place", "") == String(name):
		_aimed = int(held.data.slot)
		_handle.prompt = "Put back " + FreightGoods.called(held)


func use_aimed(player: Player) -> void:
	_handle.used.emit(player)


## For tests and for the counter: a thing's data, ready for FreightGoods.find.
func describe(slot: int) -> Dictionary:
	var thing := things[slot]
	return {"is": String(FreightGoods.FIND), "kind": thing.kind, "tint": thing.tint, "place": String(name), "slot": slot,
			"tag": FreightFinds.tag(thing.key, thing.kind, thing.tint)}


## Bays with the same number are one bay seen again, so they all change.
func set_away(slot: int, away: bool) -> void:
	if number > 0:
		for node: Node in get_tree().get_nodes_in_group(GROUP):
			if (node as FreightShelf).number == number:
				(node as FreightShelf)._set_away(slot, away)
	else:
		_set_away(slot, away)


func _set_away(slot: int, away: bool) -> void:
	if things[slot].away != away:
		things[slot].away = away
		_plain = null
		if _built:
			_draw()


func _on_used(player: Player) -> void:
	aim(player)
	if _aimed < 0 or _handle.prompt.is_empty():
		return
	var hands := Hands.of(player)
	if things[_aimed].away:
		hands.discard()
		set_away(_aimed, false)
		sound("freight_shelf_put", _handle.position, -12.0, randf_range(0.9, 1.1))
		return
	var data := describe(_aimed)
	set_away(_aimed, true)
	hands.take(FreightGoods.find(data))
	sound("freight_shelf_take", _handle.position, -12.0, randf_range(0.9, 1.1))
	Captions.say(self, FreightFinds.one_line(data.tag))


func _belongs(held: Held, slot: int) -> bool:
	return held != null and held.id == FreightGoods.FIND and held.data.get("place", "") == String(name) and int(held.data.slot) == slot


## Decides what lies where, from the bay's number or name.
func _stock() -> void:
	var dice := RandomNumberGenerator.new()
	var id := str(number) if number > 0 else String(name)
	dice.seed = hash("freight" + id)
	var kinds: Array = FreightFinds.data().themes[theme]
	for level: int in LEVELS.size():
		var x := -WIDE / 2.0 + 0.06 + dice.randf() * 0.1
		var kind := String(kinds[dice.randi() % kinds.size()])
		var tries := 0
		while x < WIDE / 2.0 - 0.1 and tries < 40:
			tries += 1
			if dice.randf() < 0.55: # Runs of the same thing look like someone sorted them.
				kind = String(kinds[dice.randi() % kinds.size()])
			if dice.randf() > fill:
				x += 0.16
				continue
			var tints := FreightThings.tints(kind)
			var tint := tints[dice.randi() % tints.size()]
			var bounds := FreightThings.room(kind)
			var turned := bounds.size.z > 0.62
			if bounds.size.y > LEVELS[level].y or turned or x + bounds.size.x > WIDE / 2.0 - 0.03:
				kind = String(kinds[dice.randi() % kinds.size()])
				continue
			var yaw := dice.randf_range(-0.12, 0.12) * (1.0 if bounds.size.x < 0.45 else 0.3)
			var z := FRONT - bounds.end.z - dice.randf() * 0.05
			z = maxf(z, -0.26 - bounds.position.z)
			things.append({
				"kind": kind, "tint": tint, "at": Vector3(x - bounds.position.x, LEVELS[level].x, z), "yaw": yaw, "half": bounds.size.x / 2.0,
				"tall": bounds.size.y, "key": "%s:%d" % [id, things.size()], "away": false, "title": FreightFinds.tag("%s:%d" % [id, things.size()], kind, tint).title,
			})
			x += bounds.size.x + dice.randf_range(0.02, 0.07)


## Puts up the drawing if it is known. Otherwise another thread makes it, as one
## takes up to 15 ms, and the old one stays until then.
func _draw() -> void:
	var left: Array[Dictionary] = []
	for thing: Dictionary in things:
		if not thing.away:
			left.append(thing.duplicate())
	var shared := number > 0 and left.size() == things.size()
	_asked += 1
	_waits = false
	var known := _plain
	if shared:
		known = _shared.get(number)
	if _close:
		known = _shared_close[number].get_ref() if shared and _shared_close.has(number) else null
	if known != null:
		_drawn.mesh = known
		return
	_waits = true
	FreightThings.models()
	_tasks.append(WorkerThreadPool.add_task(_make_aside.bind(left, not _close, get_instance_id(), _asked, shared)))
	set_process(true)


## On another thread. Nothing here may wait for the main thread, which waits for
## this one when the floor is left.
static func _make_aside(left: Array[Dictionary], plain: bool, shelf: int, asked: int, shared: bool) -> void:
	var all := FreightMesh.new()
	for thing: Dictionary in left:
		var kind := String(thing.kind)
		var tint := String(thing.tint)
		all.append(FreightThings.build(kind, tint, true) if plain else FreightThings.models().build(kind, Color(tint)),
				Transform3D(Basis(Vector3.UP, thing.yaw), thing.at))
	_add_tags(all, left)
	_hand_over.bind(all.mesh(true), plain, shelf, asked, shared).call_deferred()


static func _hand_over(made: ArrayMesh, plain: bool, id: int, asked: int, shared: bool) -> void:
	var shelf := instance_from_id(id) as FreightShelf
	if shelf == null or shelf._asked != asked:
		return
	shelf._waits = false
	if not plain and shared:
		_shared_close[shelf.number] = weakref(made)
	elif plain and shared:
		_shared[shelf.number] = made
	elif plain:
		shelf._plain = made
	shelf._drawn.mesh = made


## Paper tags hang over the edge of the shelf, and cards are in their holders.
static func _add_tags(all: FreightMesh, left: Array[Dictionary]) -> void:
	for thing: Dictionary in left:
		var tag_at := Vector3((thing.at as Vector3).x + float(thing.half) * 0.3, (thing.at as Vector3).y - 0.05, 0.283)
		all.look(0.0, 0.9).box(Vector3(0.042, 0.062, 0.002), tag_at, "#d9c594", Vector3(0, 0, thing.yaw * 60.0))
	for level: Vector2 in LEVELS:
		for x: float in [-0.5, 0.62]:
			all.look(0.0, 0.9).box(Vector3(0.1, 0.05, 0.003), Vector3(x, level.x - 0.054, 0.276), "#e2d9c0")


func _process(_delta: float) -> void:
	if not _tasks.is_empty() and WorkerThreadPool.is_task_completed(_tasks[0]):
		WorkerThreadPool.wait_for_task_completion(_tasks.pop_front())
	set_process(not _tasks.is_empty())


func _exit_tree() -> void:
	for task: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()
