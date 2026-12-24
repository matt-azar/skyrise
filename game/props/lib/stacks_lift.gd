class_name LibStacksLift
extends Prop
## The stacks' end of the book lift. The desk's `slip` news hangs a slip here and
## rings. Put the book in, pull the rope, and `sent` is told as it arrives.

const TRIP := 3.2
const SHELF := 0.86
const DEEP := 0.8 ## How far the car sinks before it is out of sight.

var slips: Array[String] = [] ## Books asked for, first come first served.
var inside: LibVolume

var _car: Node3D
var _put: Interactable
var _rope: Interactable
var _ropes: Node3D
var _card: Node3D
var _lines: Label3D
var _read: Interactable
var _bell: Node3D
var _rumble: AudioStreamPlayer3D
var _busy := false


func _ready() -> void:
	remember()
	_car = pivot(Vector3(0, SHELF, 0))
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(0.7, 0.02, 0.44), 0.0, "lib_oak_loose"), Vector3(0, 0.0, 0)],
		[Ironwork.box(Vector3(0.7, 0.02, 0.44), 0.0, "lib_oak_loose"), Vector3(0, 0.76, 0)],
		[Ironwork.box(Vector3(0.7, 0.76, 0.012), 0.0, "lib_oak_dark_loose"), Vector3(0, 0.38, -0.214)],
	]
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(0.014, 0.76, 0.44), 0.0, "lib_oak_loose"), Vector3(side * 0.343, 0.38, 0)])
	part(Ironwork.join(pieces), Vector3.ZERO, _car)
	_put = handle("", Vector3(0.6, 0.62, 0.46), Vector3(-0.05, 0.32, 0.07), _use_car, _car)
	_ropes = pivot(Vector3(0.36, 0, 0.225))
	for x: float in [0.0, 0.03]:
		part(Ironwork.rod(Vector3(x, 0.86, 0), Vector3(x, 1.72, 0), 0.006, "#b79a68 r0.95", 5), Vector3.ZERO, _ropes)
	rounded(Vector3(0.022, 0.12, 0.022), 0.01, Vector3(0.0, 1.3, 0), "#7a2a22 r0.8", _ropes)
	_rope = handle("Pull the rope", Vector3(0.12, 0.7, 0.1), Vector3(0.36, 1.3, 0.27), func(_player: Player) -> void: send())
	_bell = pivot(Vector3(-0.55, 1.97, 0.3))
	lathe([Vector2(0.034, -0.05), Vector2(0.026, -0.03), Vector2(0.02, -0.01), Vector2(0.008, 0), Vector2(0, 0.001)], Vector3.ZERO, "lib_brass_loose", _bell)
	ball(0.007, Vector3(0, -0.05, 0), "lib_iron_loose", _bell)
	handle("Ring the bell", Vector3(0.12, 0.16, 0.2), Vector3(-0.55, 1.95, 0.26), func(_player: Player) -> void: _ring(1))
	_card = pivot(Vector3(0.57, 1.33, 0.225))
	box(Vector3(0.115, 0.16, 0.002), Vector3(0, -0.08, 0), "#d9c9a0 r0.95", _card)
	_lines = words("", 0.0095, Vector3(0, -0.008, 0.002), Color("26241f"), "typed", _card)
	_lines.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_lines.width = 0.103 / _lines.pixel_size
	_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.visibility_range_end = 4.0
	_read = handle("Read the slip", Vector3(0.14, 0.2, 0.06), Vector3(0, -0.08, 0.02), func(_player: Player) -> void: Captions.say(self, where(slips[0]), 5.0), _card)
	_rumble = loop("loop_lib_stacks_lift", Vector3(0, 1.6, 0), -5.0, 18.0)
	_show()
	FloorManager.when_complete(_listen)
	set_process(false)


func _listen() -> void:
	var library := Lanthorn.of(self)
	if library != null:
		library.news.connect(_on_news)


func capture() -> Variant:
	return {"slips": slips, "inside": inside.book_id if inside != null else ""}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	slips.clear()
	for id: Variant in saved.get("slips", []) as Array:
		slips.append(String(id))
	var left := String(saved.get("inside", ""))
	if inside != null:
		inside.queue_free()
		inside = null
	if not left.is_empty() and not LibBooks.entry(left, self).is_empty():
		_lay(LibVolume.make(left, self))
	_show()


func _on_news(what: StringName, about: Dictionary) -> void:
	var id := String(about.get("id", ""))
	if what == &"sent" and id in slips: # Somebody else was quicker.
		slips.erase(id)
		_show()
	elif what == &"slip" and not id in slips and not LibBooks.entry(id, self).is_empty():
		slips.append(id)
		_show()
		_ring(2)


## Where to find a book, in a line.
func where(id: String) -> String:
	var book := LibBooks.entry(id, self)
	var case := String(book.get("case", ""))
	var place := "Look for its mark."
	if case == "stacks_low_4":
		place = "In the sliding presses, on this floor."
	elif case == "stacks_low_3":
		place = "Lower stacks, on the wall with the ladder."
	elif case.begins_with("stacks_low"):
		place = "Lower stacks, on this floor."
	elif case.begins_with("stacks_high"):
		place = "Upper stacks, up the iron stair."
	return "%s. %s. %s" % [book.get("mark", ""), book.get("title", ""), place]


func _ring(times: int) -> void:
	for i: int in times:
		sound("lib_stacks_bell", _bell.position, -5.0, 1.0 + 0.01 * i)
		var swing := create_tween().set_trans(Tween.TRANS_SINE)
		for angle: float in [0.5, -0.4, 0.28, -0.15, 0.0]:
			swing.tween_property(_bell, "rotation:z", angle, 0.09)
		await swing.finished
		await get_tree().create_timer(0.35, false).timeout


func _use_car(player: Player) -> void:
	var hands := Hands.of(player)
	if inside != null:
		var out := inside
		inside = null
		hands.take(out)
		sound("moby_library_shelve", Vector3(0, SHELF, 0), -10.0, 1.1)
	elif hands.item is LibVolume:
		_lay(hands.give() as LibVolume)
		sound("moby_library_shelve", Vector3(0, SHELF, 0), -8.0, 0.9)
	elif hands.item != null:
		Captions.say(self, "Books only. The desk is firm about it.")
	else:
		Captions.say(self, "Empty. It smells of rope and other people's reading.")
	_show()


func _lay(book: LibVolume) -> void:
	inside = book
	_car.add_child(book)
	book.transform = Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.04, 0.012, 0.02))
	Blocks.light_from_probes(book)


func _show() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	if inside != null:
		_put.prompt = "Take %s out" % inside.title
	elif held is LibVolume:
		_put.prompt = "Put %s in the lift" % held.title
	else:
		_put.prompt = "Look in the book lift"
	_card.visible = not slips.is_empty()
	_read.collision_layer = Interactable.LAYER if _card.visible else 0
	if not slips.is_empty():
		var book := LibBooks.entry(slips[0], self)
		_lines.text = "CALL SLIP\n%s\n\n%s\n%s\n\nSend up to the desk.%s" % [book.get("mark", ""), book.get("title", ""), LibBooks.author(book), "\nAnd %d more." % (slips.size() - 1) if slips.size() > 1 else ""]


## Pulls the rope: down goes whatever is in the car, on its way to the desk.
func send() -> void:
	if _busy:
		return
	_busy = true
	_put.collision_layer = 0
	_rope.enabled = false
	sound("lib_stacks_rope", Vector3(0.36, 1.3, 0.2), -7.0)
	_rumble.play()
	var down := create_tween().set_trans(Tween.TRANS_SINE)
	down.tween_property(_car, "position:y", SHELF - DEEP, TRIP)
	down.parallel().tween_property(_ropes, "position:y", -0.12, 0.4)
	down.parallel().tween_property(_ropes, "position:y", 0.0, 0.6).set_delay(0.5)
	await down.finished
	var id := ""
	if inside != null:
		id = inside.book_id
		inside.queue_free()
		inside = null
		await get_tree().process_frame
	var wanted := id in slips
	slips.erase(id)
	_rumble.stop()
	if not id.is_empty():
		var library := Lanthorn.of(self)
		if library != null:
			library.tell(&"sent", {"id": id})
		await get_tree().create_timer(0.7, false).timeout
		sound("lib_stacks_stamp", Vector3(0.2, 0.4, -2.0), -7.0)
		Captions.say(self, "Beyond the wall, a stamp comes down. Received." if wanted else "Beyond the wall, a stamp comes down twice. Nobody asked for it, but thank you.")
		await get_tree().create_timer(0.6, false).timeout
	_rumble.play()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_car, "position:y", SHELF, TRIP * 0.7)
	await back.finished
	_rumble.stop()
	sound("lib_stacks_clank", Vector3(0, SHELF, 0), -12.0, 1.5)
	_busy = false
	_rope.enabled = true
	_put.collision_layer = Interactable.LAYER
	_show()


func is_busy() -> bool:
	return _busy


func car() -> Interactable:
	return _put


func rope() -> Interactable:
	return _rope


## The prompt follows what the player carries, only while they are near.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		var timer := Timer.new()
		timer.wait_time = 0.3
		timer.autostart = true
		timer.timeout.connect(func() -> void:
			var player := get_tree().get_first_node_in_group(&"player") as Player
			if player != null and not _busy and player.global_position.distance_to(global_position) < 4.0:
				_show())
		add_child(timer)
