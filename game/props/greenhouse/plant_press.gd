extends Prop
## A screw press and an album of pressed flowers. Flowers the player brings
## are flattened, drawn into the album and stay in it.

const FLOWER := "greenhouse_flower"
const PLATE := Vector3(-0.33, 0.985, -0.03)
const OPEN := 0.085
const PRESS_SECONDS := 2.4
const ALBUM := Vector3(0.27, 0.819, 0.036)
const TILT := deg_to_rad(24)

## Pressed long ago, by several hands: kind, form and what is written below.
const OLD: Array[Dictionary] = [
	{"kind": "maidenhair", "form": "frond", "name": "Maidenhair fern", "note": "From the crack in the front step.\nIt was there before the step."},
	{"kind": "foxglove", "form": "spire", "name": "Foxglove", "note": "Mother's garden. She would not\nsay who planted it."},
	{"kind": "poppy", "form": "cup", "name": "Field poppy", "note": "Picked on the way here.\nI still have not left."},
	{"kind": "moonflower", "form": "trumpet", "name": "Moonflower", "note": "Opened at 9:40. Everyone came\nup to see. Nobody spoke."},
	{"kind": "ivy", "form": "vine", "name": "Ivy", "note": "She let go of this one herself."},
	{"kind": "none", "form": "empty", "name": "", "note": "This was here this morning.\nThe page was blank last night."},
]

var pages: Array[Dictionary] = []

var _turns := 0.0
var _busy := false
var _plate: Node3D
var _screw: Node3D
var _album: PressedAlbum
var _handle: Interactable
var _in_press: Node3D


func _ready() -> void:
	remember()
	pages.assign(OLD)
	_make_press()
	_album = PressedAlbum.new()
	_album.name = "Album"
	_album.pages = pages
	add_child(_album)
	_album.position = ALBUM
	_album.rotation.x = TILT
	_handle = handle("Turn the press", Vector3(0.36, 0.46, 0.34), Vector3(-0.33, 1.03, 0.0), _use_press)


func capture() -> Dictionary:
	return {"pressed": pages.slice(OLD.size()), "spread": _album.spread}


func restore(state: Dictionary) -> void:
	pages.assign(OLD)
	for page: Dictionary in state.get("pressed", []):
		pages.append(page)
	_album.open_at(int(state.get("spread", 0)))


func _process(_delta: float) -> void:
	if not _busy:
		_handle.prompt = "Press the flower" if Hands.has(self, FLOWER) else "Turn the press"


func _use_press(player: Player) -> void:
	if _busy:
		return
	_busy = true
	if not Hands.has(self, FLOWER):
		_turn(0.35, func() -> void: _busy = false)
		return
	var flower := Hands.of(player).give()
	flower.rotation = Vector3(-PI / 2.0, 0, 0)
	flower.scale = Vector3.ONE * 0.9
	flower.position = PLATE + Vector3(0, 0.012, 0.08)
	add_child(flower)
	_in_press = flower
	_handle.prompt = "Pressing"
	_turn(1.0, func() -> void: _finish(flower))


## Screws the plate down and up again. `part` is how far it goes.
func _turn(part_down: float, done: Callable) -> void:
	sound("greenhouse_press", PLATE, -8.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	tween.tween_method(_lower, 0.0, part_down, PRESS_SECONDS * 0.55 * part_down + 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if _in_press != null:
			_in_press.hide())
	tween.tween_interval(0.5 * part_down)
	tween.tween_method(_lower, part_down, 0.0, PRESS_SECONDS * 0.45 * part_down + 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(done)


func _lower(part_down: float) -> void:
	_plate.position.y = PLATE.y + OPEN * (1.0 - part_down)
	_screw.position.y = _plate.position.y
	_screw.rotation.y = part_down * TAU * 2.5


func _finish(flower: Held) -> void:
	_in_press = null
	add_flower(flower)
	flower.queue_free()
	_busy = false
	Captions.say(self, "Pressed. It is in the album now.")


## Puts a flower on the next empty page.
func add_flower(flower: Held) -> void:
	var words_in := String(flower.id).split(":")
	var visits := Garden.of(self).visits
	pages.append({
		"kind": words_in[1] if words_in.size() > 1 else "flower",
		"form": words_in[2] if words_in.size() > 2 else "",
		"name": flower.title,
		"note": "Pressed on my %s visit." % _count(visits),
		"mine": true,
	})
	sound("page", ALBUM, -10.0)
	_album.open_at(floori((pages.size() - 1) / 2.0))


static func _count(number: int) -> String:
	const FIRST: Array[String] = ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]
	if number < FIRST.size():
		return FIRST[maxi(number, 1)]
	var ending := "th" if number % 100 in [11, 12, 13] else ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][number % 10] as String
	return "%d%s" % [number, ending]


func _make_press() -> void:
	const IRON := "#22382f r0.5 m0.4"
	const BRASS := "#b8924a r0.3 m0.9"
	const STEEL := "#8d9396 r0.3 m0.8"
	_plate = pivot(PLATE + Vector3.UP * OPEN)
	rounded(Vector3(0.27, 0.022, 0.21), 0.005, Vector3(0, 0.011, 0), "#4a3120 r0.6", _plate)
	rounded(Vector3(0.2, 0.016, 0.05), 0.004, Vector3(0, 0.03, 0), IRON, _plate)
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.01), Vector2(0.02, 0.018), Vector2(0, 0.018)], Vector3(0, 0.038, 0), BRASS, _plate)
	_screw = pivot(_plate.position)
	var thread: Array[Vector2] = [Vector2(0, 0.05)]
	for i: int in 34:
		thread.append(Vector2(0.0125 if i % 2 == 0 else 0.0098, 0.05 + i * 0.0075))
	thread.append(Vector2(0, 0.05 + 33 * 0.0075))
	lathe(thread, Vector3.ZERO, STEEL, _screw)
	# A bar with a ball on each end, and a wheel under it.
	var top := 0.31
	lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.012), Vector2(0.02, 0.03), Vector2(0.01, 0.036), Vector2(0.012, 0.05), Vector2(0, 0.056)], Vector3(0, top - 0.012, 0), BRASS, _screw)
	tube([Vector3(-0.12, top + 0.006, 0), Vector3(0.12, top + 0.006, 0)], 0.0065, STEEL, _screw)
	for side: float in [-1.0, 1.0]:
		ball(0.017, Vector3(side * 0.125, top + 0.006, 0), BRASS, _screw)
