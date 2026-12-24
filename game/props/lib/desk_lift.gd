class_name LibDeskLift
extends LibDeskProp
## The desk's end of the book lift. A call slip goes in, the rope is pulled, and the lift
## goes down to the stacks. Whoever is there loads it: the player, which the stacks tell as
## `sent`, or somebody who is heard and never seen.
##
## In Lanthorn.memory.lift: "slip" the book asked for by a slip lying in the lift, "asked"
## those sent down and not answered yet, "book" the one that came up and has not been taken,
## and "refused" a slip that came back.

const FLOOR := 0.075
const DOWN := 0.75
const SOMEBODY := 60.0 ## Seconds until somebody else sends a book up.
const HEARD: Array[Array] = [[14.0, "lib_desk_steps", -4.0], [31.0, "lib_desk_hum", -8.0], [47.0, "lib_desk_steps", -2.0]]
const STACKS := Vector3(-14, 1, -6) # From the elevator, on the lower storey.
const HALF := 0.3

enum {UP, TRAVELING, BELOW}

var is_open := false
var is_at := UP

var _doors: Array[Node3D] = []
var _cab: Node3D
var _thing: Held # In the cab.
var _wheel: Node3D
var _rope: Node3D
var _waited := 0.0
var _heard := 0
var _door: Interactable


func _ready() -> void:
	const GOLD := "#b8924a r0.35 m0.55"
	const DARK := "#7a5c28 r0.45 m0.5"
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(side * 0.3005, 0.075, 0.285))
		var middle := -side * HALF / 2.0
		var pieces: Array[Array] = [[Ironwork.box(Vector3(HALF - 0.002, 0.655, 0.012), 0.003, GOLD), Vector3(middle, 0.33, 0)], [Ironwork.box(Vector3(HALF - 0.06, 0.59, 0.006), 0.002, DARK), Vector3(middle, 0.33, 0.006)],
				[Ironwork.box(Vector3(HALF - 0.085, 0.565, 0.008), 0.003, GOLD), Vector3(middle, 0.33, 0.007)], [Shapes.sphere(Vector3.ONE * 0.028, Blocks.material(GOLD), 12), Vector3(-side * (HALF - 0.03), 0.33, 0.024)]]
		var sun := Vector3(-side * (HALF - 0.045), 0.1, 0.0115) # Half of a rising sun on each door.
		for ray: int in 7:
			var angle := PI / 2.0 - side * (0.06 + ray * 0.24)
			var way := Vector3(cos(angle), sin(angle), 0)
			pieces.append([Ironwork.rod(sun + way * 0.06, sun + way * minf(0.2 / maxf(absf(way.x), 0.01), 0.44 / maxf(way.y, 0.01)), 0.0032, DARK, 5), Vector3.ZERO])
		part(Ironwork.join(pieces), Vector3.ZERO, hinge)
		_doors.append(hinge)
	_cab = pivot(Vector3(0, FLOOR, 0))
	part(Ironwork.join([[Ironwork.box(Vector3(0.59, 0.014, 0.46), 0.003, "#6b4a2c r0.6"), Vector3(0, -0.008, 0)], [Ironwork.box(Vector3(0.56, 0.003, 0.43), 0.0, "#22355c r0.95"), Vector3.ZERO], [Ironwork.box(Vector3(0.59, 0.012, 0.46), 0.0, "#4a3220 r0.7"), Vector3(0, 0.6, 0)],
			[Ironwork.rod(Vector3(-0.28, 0, -0.2), Vector3(-0.28, 0.6, -0.2), 0.006, GOLD, 6), Vector3.ZERO], [Ironwork.rod(Vector3(0.28, 0, -0.2), Vector3(0.28, 0.6, -0.2), 0.006, GOLD, 6), Vector3.ZERO],
			[Shapes.sphere(Vector3(0.05, 0.04, 0.05), Blocks.material("#ffd9a0 g2.2"), 12), Vector3(0, 0.575, 0.05)]]), Vector3.ZERO, _cab)
	_wheel = pivot(Vector3(0.45, 1.06, 0.1))
	part(Ironwork.join([[Ironwork.spun([Vector2(0, -0.012), Vector2(0.05, -0.012), Vector2(0.044, -0.005), Vector2(0.044, 0.005), Vector2(0.05, 0.012), Vector2(0, 0.012)] as Array[Vector2], GOLD, 20), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)],
			[Ironwork.box(Vector3(0.012, 0.07, 0.027), 0.0, DARK), Vector3.ZERO]]), Vector3.ZERO, _wheel)
	part(Ironwork.join([[Ironwork.rod(Vector3(0.36, 1.0, 0.1), Vector3(0.45, 1.06, 0.1), 0.009, GOLD), Vector3.ZERO], [Ironwork.spun([Vector2(0.012, 0), Vector2(0.03, 0), Vector2(0.03, 0.008), Vector2(0.012, 0.012)] as Array[Vector2], GOLD, 14), Vector3(0.406, 0, 0.1)],
			[Ironwork.spun([Vector2(0.012, 0), Vector2(0.03, 0), Vector2(0.03, 0.008), Vector2(0.012, 0.012)] as Array[Vector2], GOLD, 14), Vector3(0.494, 0, 0.1)]]), Vector3.ZERO)
	_rope = pivot(Vector3.ZERO)
	part(Ironwork.join([[Ironwork.rod(Vector3(0.406, 0, 0.1), Vector3(0.406, 1.06, 0.1), 0.007, "#b39a6a r0.95", 7), Vector3.ZERO], [Ironwork.rod(Vector3(0.494, 0, 0.1), Vector3(0.494, 1.06, 0.1), 0.007, "#b39a6a r0.95", 7), Vector3.ZERO],
			[Ironwork.box(Vector3(0.024, 0.09, 0.024), 0.008, "#22355c r0.8"), Vector3(0.494, 0.62, 0.1)]]), Vector3.ZERO, _rope)
	words("BOOK LIFT", 0.062, Vector3(0, 0.842, 0.2885), Color("e0bd70"), "serif_bold").shaded = true
	words("TO THE STACKS", 0.05, Vector3(0, 0.54, -0.303), Color("d9b566"), "serif_bold").rotation.y = PI
	_door = live(_door_prompt, Vector3(0.62, 0.68, 0.06), Vector3(0, 0.4, 0.3), _use_doors)
	live(_inside_prompt, Vector3(0.52, 0.56, 0.06), Vector3(0, 0.38, 0.27), _use_inside)
	live(func() -> String: return "Close the lift" if is_open else "", Vector3(0.05, 0.6, 0.3), Vector3(-0.33, 0.4, 0.42), func(_player: Player) -> void: show_open(false))
	live(func() -> String: return "Pull the rope" if is_at == UP else "", Vector3(0.18, 1.0, 0.14), Vector3(0.45, 0.55, 0.1), func(_player: Player) -> void: pull())
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)
	FloorManager.when_complete(_start)


## What is going on, kept with the library.
func state() -> Dictionary:
	var library := Lanthorn.of(self)
	return library.memory.get_or_add("lift", {}) if library != null else {}


func asked() -> Array:
	return state().get_or_add("asked", [])


## Puts back what was in the lift.
func _start() -> void:
	var library := Lanthorn.of(self)
	if library == null:
		return
	if not library.news.is_connected(_hear):
		library.news.connect(_hear)
	if _thing != null:
		return
	var book := String(state().get("book", ""))
	if not book.is_empty() and not LibVolume.is_out(book, self) and not LibBooks.entry(book, self).is_empty():
		_load(LibVolume.make(book, self))
	elif not book.is_empty(): # The player went off with it.
		state()["book"] = ""
	for id: String in [String(state().get("slip", "")), String(state().get("refused", ""))]:
		if _thing == null and not id.is_empty():
			_load(LibDeskSlip.make(LibBooks.entry(id, self), id == String(state().get("refused", ""))))
	if not asked().is_empty() and _thing == null:
		is_at = BELOW
		_cab.position.y = FLOOR - DOWN
	look_again()


func _load(thing: Held) -> void:
	_thing = thing
	if thing.get_parent() != null:
		thing.get_parent().remove_child(thing)
	_cab.add_child(thing)
	thing.transform = Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.0, 0.004, 0.06))
	Blocks.light_from_probes(thing)


func _door_prompt() -> String:
	if is_at != UP:
		return "The lift is below"
	return "" if is_open else "Open the lift"


func _use_doors(_player: Player) -> void:
	if is_at == UP:
		show_open(true)
	else:
		Captions.say(self, "The shaft is dark. The rope is still moving a little.", 3.0)


func _inside_prompt() -> String:
	if not is_open or is_at != UP:
		return ""
	if _thing != null:
		return ("Take %s" if _thing is LibVolume else "Take out the %s") % (_thing.title if _thing is LibVolume else _thing.title.to_lower())
	var held := Hands.carried(self)
	if held != null and String(held.id).begins_with("call_slip:"):
		return "Put the slip in the lift"
	return "Put %s in the lift" % held.title if held is LibVolume else ""


func _use_inside(player: Player) -> void:
	if _thing != null:
		var thing := _thing
		_thing = null
		var came := thing is LibVolume and String(state().get("book", "")) == (thing as LibVolume).book_id
		for key: String in ["book", "slip", "refused"]:
			state()[key] = ""
		Hands.of(player).take(thing)
		sound("lib_desk_book_up" if thing is LibVolume else "page", Vector3(0, 0.2, 0.1), -7.0)
		if came:
			Lanthorn.stamp(self, "slip")
		return
	var held := Hands.of(player).give()
	if held == null:
		return
	_load(held)
	sound("lib_desk_book_down" if held is LibVolume else "page", Vector3(0, 0.1, 0.1), -8.0)
	if held is not LibVolume:
		state()["slip"] = String(held.data.get("book", ""))
		if bool(state().get("told", false)):
			return
		state()["told"] = true
		Captions.say(self, "Now the rope.", 2.0)


func show_open(now: bool) -> void:
	if is_open == now:
		return
	is_open = now
	sound("lib_desk_lift_door", Vector3(0, 0.4, 0.3), -7.0, 1.0 if now else 0.9)
	for i: int in 2:
		create_tween().tween_property(_doors[i], "rotation:y", (1.75 if i == 1 else -1.75) if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	look_again()


## Sends the lift down with what is in it.
func pull() -> void:
	if is_at != UP:
		return
	is_at = TRAVELING
	show_open(false)
	look_again()
	await pause(0.4)
	_travel(false)
	await pause(2.2)
	var thing := _thing
	_thing = null
	if thing is LibVolume:
		var id := (thing as LibVolume).book_id
		thing.queue_free()
		await get_tree().process_frame
		if not LibDeskLoans.end(self, id):
			LibDeskLoans.refresh(self)
		Captions.say(self, "%s has gone down. It will be put away." % LibBooks.entry(id, self).get("title", "The book"), 3.5)
		await _come_back()
	elif thing != null and not String(state().get("slip", "")).is_empty():
		var id := String(state().slip)
		thing.queue_free()
		state()["slip"] = ""
		if not id in asked():
			asked().append(id)
		is_at = BELOW
		_waited = 0.0
		_heard = 0
		Captions.say(self, "The slip has gone down to the stacks. Fetch the book there, or wait.", 5.0)
		Lanthorn.of(self).tell(&"slip", {"id": id})
	else:
		if thing != null:
			thing.queue_free()
			state()["refused"] = ""
		if not asked().is_empty():
			is_at = BELOW
		else:
			Captions.say(self, LibDeskWords.next_of("empty_lift", int(kept().get("empty_lift", 0))), 4.0)
			kept()["empty_lift"] = int(kept().get("empty_lift", 0)) + 1
			await _come_back()
	look_again()


func _come_back() -> void:
	_travel(true)
	await pause(2.2)
	is_at = UP
	look_again()


func _travel(up: bool) -> void:
	sound("lib_desk_rope", Vector3(0.45, 0.5, 0.1), -3.0, 1.05 if up else 0.95)
	create_tween().tween_property(_cab, "position:y", FLOOR if up else FLOOR - DOWN, 2.0).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z + (14.0 if up else -14.0), 2.0).set_trans(Tween.TRANS_SINE)
	var shake := create_tween()
	for i: int in 8:
		shake.tween_property(_rope, "position:z", 0.004 if i % 2 == 0 else -0.004, 0.25)
	shake.tween_property(_rope, "position:z", 0.0, 0.2)


## A book has been loaded below.
func _hear(what: StringName, about: Dictionary) -> void:
	if what == &"sent":
		arrive(String(about.get("id", "")))


## Counts the time until somebody else answers a slip. Not while the player is in the stacks.
func _tick() -> void:
	if _thing != null and (not is_instance_valid(_thing) or _thing.is_queued_for_deletion()): # Called back to its shelf.
		_thing = null
		state()["book"] = ""
	if asked().is_empty() or is_at == TRAVELING:
		return
	if is_at == UP:
		if _thing != null:
			return
		show_open(false) # Down again for the next one.
		_travel(false)
		is_at = BELOW
		_waited = SOMEBODY / 2.0
		_heard = HEARD.size()
	if FloorManager.is_coming(self):
		return
	var player := the_player()
	if player == null or is_in_stacks(player.global_position):
		return
	_waited += 1.0
	if _heard < HEARD.size() and _waited >= float(HEARD[_heard][0]):
		Sounds.play(self, HEARD[_heard][1], to_local(Vector3(0, global_position.y, 0) + STACKS), HEARD[_heard][2])
		_heard += 1
	if _waited >= SOMEBODY:
		Lanthorn.of(self).tell(&"sent", {"id": String(asked()[0])})


func is_in_stacks(at: Vector3) -> bool:
	return at.x < -8.0 and at.z < 1.3


## A book comes up, or the slip does, if the book is not in the building's keeping.
func arrive(id: String) -> void:
	if id.is_empty():
		return
	if _thing != null: # It waits until the lift is empty.
		if not id in asked():
			asked().append(id)
		return
	asked().erase(id)
	var is_refused := LibDeskLoans.copy_of(self, id) != null or LibBooks.entry(id, self).is_empty()
	# Loaded at once, behind the shut doors, so that nobody finds it on its shelf meanwhile.
	is_at = TRAVELING
	show_open(false)
	_cab.position.y = FLOOR - DOWN
	if is_refused:
		state()["refused"] = id
		_load(LibDeskSlip.make(LibBooks.entry(id, self), true))
	else:
		state()["book"] = id
		_load(LibVolume.make(id, self))
		LibDeskLoans.refresh(self)
	_travel(true)
	await pause(2.3)
	is_at = UP
	_waited = 0.0
	_heard = 0
	sound("lib_desk_lift_bell", Vector3(0, 0.9, 0), 2.0)
	Captions.say(self, "The lift’s bell rings at the desk." if not is_refused else "The lift’s bell rings. The slip has come back.", 3.5)
	look_again()
