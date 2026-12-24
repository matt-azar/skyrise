class_name LullFrontWrapping
extends Prop
## Brown paper and string. It makes a parcel of whatever is in the player's hands, and the
## parcel can be opened again. The origin is on the counter's top, and +Z is the customer's side.

const STEPS: Array[String] = ["[Space]  Tear off some paper", "[Space]  Fold it over", "[Space]  Tie it", "[Space]  And a bow"]
const TAGS: Array[String] = ["Paid.", "To be called for.", "Not to be called for.", "This way up, for now.", "For whoever asks."]

var step := 0
var tied := 0

var _station: PropStation
var _spot: Node3D
var _paper: MeshInstance3D
var _thing: Held
var _parcel: Node3D
var _strings: Array[Node3D] = []
var _bow: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_spot = pivot(Vector3(0, 0.004, 0.04))
	_paper = box(Vector3(0.62, 0.002, 0.46), Vector3(0, 0.002, 0.02), LullFront.KRAFT)
	_paper.hide()
	_station = station("Wrap a parcel", "", Vector3(0.95, 0.3, 0.6), Vector3(0, 0.15, 0), Vector3(0, 0.66, 0.56), Vector3(0, 0.05, 0))
	_station.pressed.connect(_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)


func _process(_delta: float) -> void:
	if not _station.in_use():
		var held := Hands.carried(self)
		_station.prompt = "Wrap the " + _short(held) if held != null else "Wrap a parcel"


static func _short(held: Held) -> String:
	return held.title.to_lower()


func _begin() -> void:
	step = 0
	_busy = false
	_thing = Hands.of(_station.player).give()
	if _thing != null:
		_thing.transform = Transform3D(Basis(Vector3.UP, 0.1), Vector3.ZERO)
		_spot.add_child(_thing)
	_station.say_hint(STEPS[0])


func _end() -> void:
	_paper.hide()
	if _parcel != null:
		_parcel.queue_free()
		_parcel = null
	if _thing != null:
		var thing := _thing
		_thing = null
		thing.show()
		var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
		if player != null:
			_spot.remove_child(thing)
			Hands.of(player).take(thing)


func _pressed(event: InputEvent) -> void:
	if _busy or not event.is_action_pressed(&"fire") or not _station.is_held():
		return
	match step:
		0:
			sound("jazz_front_paper", Vector3(0.4, 0.1, -0.1), -4.0, 1.05)
			_paper.show()
			_paper.scale = Vector3(1, 1, 0.05)
			create_tween().tween_property(_paper, "scale:z", 1.0, 0.45)
		1:
			_fold()
		2, 3:
			sound("jazz_front_string", Vector3(0, 0.1, 0), -4.0, 1.0 if step == 2 else 1.2)
			_strings[step - 2].show()
	step += 1
	if step < STEPS.size():
		_station.say_hint(STEPS[step])
	else:
		_give()


func _fold() -> void:
	sound("jazz_front_fold", Vector3.ZERO, -4.0, 1.3)
	_paper.hide()
	var inside := _thing.size if _thing != null else Vector3(0.18, 0.06, 0.14)
	var size := (inside + Vector3.ONE * 0.02).clamp(Vector3(0.12, 0.05, 0.1), Vector3(0.42, 0.3, 0.34))
	if _thing != null:
		_thing.hide()
	_parcel = pivot(Vector3.ZERO, _spot)
	_parcel.set_meta(&"size", size)
	_dress(_parcel, size)
	_parcel.scale = Vector3(1.15, 0.6, 1.15)
	create_tween().tween_property(_parcel, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)


func _dress(parcel: Node3D, size: Vector3) -> void:
	rounded(size, 0.008, Vector3(0, size.y / 2.0, 0), LullFront.KRAFT, parcel)
	for side: float in [-1.0, 1.0]: # The folded ends.
		part(Shapes.prism(PackedVector2Array([Vector2(-size.z * 0.46, 0), Vector2(size.z * 0.46, 0), Vector2(0, size.y * 0.8)]), 0.002, Blocks.material("#9a7345 r0.9")),
				Vector3(side * (size.x / 2.0 + 0.001), size.y * 0.06, 0), parcel).rotation.y = PI / 2.0
	_strings.clear()
	var twine := "#e2d6b4 r0.9"
	var ring := pivot(Vector3.ZERO, parcel)
	box(Vector3(size.x + 0.006, size.y + 0.005, 0.0035), Vector3(0, size.y / 2.0, 0), twine, ring)
	box(Vector3(0.0035, size.y + 0.005, size.z + 0.006), Vector3(size.x * 0.06, size.y / 2.0, 0), twine, ring)
	var bow := pivot(Vector3(size.x * 0.06, size.y + 0.004, 0), parcel)
	for side: float in [-1.0, 1.0]:
		var bend: Array[Vector3] = [Vector3.ZERO, Vector3(side * 0.02, 0.012, 0.01), Vector3(side * 0.045, 0.01, 0.016), Vector3(side * 0.05, 0.004, 0.002), Vector3(side * 0.025, 0.003, -0.006), Vector3.ZERO]
		tube(bend, 0.0018, twine, bow)
		tube([Vector3.ZERO, Vector3(side * 0.02, 0.002, -0.02), Vector3(side * 0.034, 0.001, -0.045)], 0.0018, twine, bow)
	ball(0.005, Vector3(0, 0.003, 0), twine, bow)
	for node: Node3D in [ring, bow]:
		node.hide()
		_strings.append(node)


func _give() -> void:
	_busy = true
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree() or not _station.in_use():
		return
	tied += 1
	var size: Vector3 = _parcel.get_meta(&"size")
	var held := Held.new(&"jazz_parcel", "Parcel", size)
	_spot.remove_child(_parcel)
	held.add_child(_parcel)
	_parcel.position = Vector3.ZERO
	_parcel = null
	var thing := _thing
	_thing = null
	if thing != null:
		_spot.remove_child(thing)
		held.add_child(thing)
		thing.hide()
		held.mass = 0.05 + thing.mass
	held.verb = "Open"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.3, 0)), Vector3(0.14, -0.26 - size.y * 0.4, -0.55))
	held.on_use = _open.bind(held, thing)
	var player := _station.player
	_station.leave()
	Hands.of(player).take(held)
	Captions.say(self, "He would write on it: “%s”" % TAGS[tied % TAGS.size()])
	fact("jazz_front_parcel")


static func _open(player: Player, held: Held, thing: Held) -> void:
	var hands := Hands.of(player)
	hands.give()
	Sounds.play(player, "jazz_front_paper", Vector3(0, 1.3, 0), -8.0, 1.3)
	if thing != null:
		held.remove_child(thing)
		thing.show()
		hands.take(thing)
	else:
		Captions.say(player, "Nothing, neatly wrapped. The string is good, though.")
	held.queue_free()


func capture() -> int:
	return tied


func restore(state: Variant) -> void:
	tied = int(state)
