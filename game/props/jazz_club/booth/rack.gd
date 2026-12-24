class_name LullBoothRack
extends Prop
## Nine places for discs: eight for the player's own and one that was taken before anybody
## came. Whatever isn't in the player's hands, on a machine or lying about is here. Beside
## it hangs a frame that waits for a record with the same player in every chair.

const LEDGE := Vector3(-0.58, 0.972, -0.128)
const STEP := Vector2(0.32, 0.35)
const FRAME := Vector3(0.52, 1.32, -0.17)
const ONLY := 8 # The place of the disc with no label.

var framed := -1

var _slots: Array[Node3D] = []
var _shown: Array[int] = []
var _takes: Array[Interactable] = []
var _put: Interactable
var _hang: Interactable
var _hung: Node3D
var _card: Label3D
var _lamp_glass: MeshInstance3D
var _look := 0.0


func _ready() -> void:
	remember()
	for i: int in ONLY + 1:
		var slot := pivot(LEDGE + Vector3(i % 3 * STEP.x, i / 3 * STEP.y + LullBooth.RADIUS, 0))
		slot.rotation.x = -0.1
		_slots.append(slot)
		_shown.append(-1)
		_takes.append(handle("", Vector3(0.29, 0.29, 0.05), Vector3.ZERO, func(player: Player) -> void: take(i, player), slot))
	_put = handle("Put it in the rack", Vector3(1.0, 1.08, 0.08), Vector3(-0.26, 1.46, -0.08), _put_back)
	for i: int in 6:
		var at := Vector3((i % 3 - 1) * 0.5, 0.59 if i < 3 else 0.25, 0.222)
		var made := LullBoothDrawer.add(self, str(i + 1), at, Vector3(0.47, 0.32, 0.32), "jazz_wood_loose", ["blanks", "needles", "papers", "cables", "spools", "papers"][i],
				["Blank discs, twelve to a box.", "Needles and paste.", "Labels, printed by somebody who believed there would be a great many records.", "More cable.", "", "Letters from three record companies. All of them say yes. None of them is opened."][i])
		var tag := box(Vector3(0.15, 0.032, 0.002), Vector3(0, 0.105, 0.0145), "#e8dcbc r0.85", made.get_child(0))
		words(["BLANKS, 12 IN.", "NEEDLES, PASTE", "LABELS", "CABLE", "WIRE", "OFFERS"][i], 0.017, Vector3(0, 0, 0.0015), Color("241b18"), "typed", tag)
	_build_frame()
	_refresh()
	FloorManager.when_complete(_refresh)


func capture() -> Variant:
	return framed


func restore(state: Variant) -> void:
	framed = int(state)
	_refresh()


## The disc that belongs in a place, or an empty dictionary.
func disc_at(place: int) -> Dictionary:
	if place == ONLY:
		return LullBooth.UNLABELED
	var all := LullBooth.discs(self)
	return all[place] if place < all.size() else {}


func take(place: int, player: Player) -> void:
	var disc := disc_at(place)
	if disc.is_empty() or _shown[place] < 0:
		return
	sound("jazz_booth_sleeve", _slots[place].position, -8.0)
	Hands.of(player).take(LullBooth.held(self, disc))
	_refresh()


func _put_back(player: Player) -> void:
	var disc := LullBooth.of_held(Hands.of(player).item)
	if disc.is_empty():
		return
	if int(disc.id) > 100:
		Captions.say(self, "That one lives on the shelves.")
		return
	Hands.of(player).discard()
	sound("jazz_booth_sleeve", LEDGE, -8.0, 0.9)
	_refresh.call_deferred()


func hang(player: Player) -> void:
	if framed >= 0:
		var gone := LullBooth.find(self, framed)
		framed = -1
		_refresh()
		if not gone.is_empty():
			Hands.of(player).take(LullBooth.held(self, gone))
		return
	var disc := LullBooth.of_held(Hands.of(player).item)
	if disc.is_empty():
		Captions.say(self, "An empty frame. The card says: Reserved, for whoever fills every chair.")
	elif not LullBooth.is_all_theirs(disc):
		var left := LullBand.PARTS.size() - LullBooth.played(disc).size()
		Captions.say(self, "Not yet. %d of the chairs on it are somebody else’s." % left if left > 1 else "Not yet. One chair on it is somebody else’s.")
	else:
		framed = int(disc.id)
		Hands.of(player).discard()
		sound("jazz_booth_gold", FRAME, -8.0)
		Captions.say(self, "It fits. It was measured for you.")
		fact("jazz_booth_framed")
		_refresh.call_deferred()


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.3
	_refresh()


func _refresh() -> void:
	var carried := LullBooth.of_held(Hands.carried(self)) if get_tree().get_first_node_in_group(&"player") != null else {}
	if framed >= 0 and LullBooth.find(self, framed).is_empty():
		framed = -1
	_show_framed()
	for i: int in _slots.size():
		var disc := disc_at(i)
		var wanted := -1
		if not disc.is_empty() and int(disc.id) != framed and not LullBooth.is_out(self, int(disc.id)):
			wanted = int(disc.id)
		if wanted != _shown[i]:
			_shown[i] = wanted
			var old := _slots[i].get_node_or_null(^"Disc")
			if old != null:
				old.name = "Old"
				old.queue_free()
			if wanted >= 0:
				var made := LullBooth.model(self, disc)
				made.remove_from_group(LullBooth.OUT)
				made.rotation.x = PI / 2.0
				_slots[i].add_child(made)
				Blocks.light_from_probes(made)
			_takes[i].prompt = "Take " + ("“%s”" % disc.title if wanted > 0 else "the disc with no label")
		_allow(_takes[i], wanted >= 0 and carried.is_empty())
	_allow(_put, not carried.is_empty())
	_hang.prompt = "Take down your record" if framed >= 0 else ("Hang it in the frame" if not carried.is_empty() else "Look at the empty frame")


func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


func _build_frame() -> void:
	const WIDE := 0.4
	const TALL := 0.52
	box(Vector3(WIDE, TALL, 0.01), FRAME, "#18203f r0.95")
	for side: float in [-1.0, 1.0]:
		box(Vector3(WIDE + 0.04, 0.022, 0.03), FRAME + Vector3(0, side * TALL / 2.0, 0.012), "#c77a55 r0.3 m0.9")
		box(Vector3(0.022, TALL, 0.03), FRAME + Vector3(side * (WIDE / 2.0 + 0.009), 0, 0.012), "#c77a55 r0.3 m0.9")
	box(Vector3(0.26, 0.075, 0.003), FRAME + Vector3(0, -0.205, 0.008), "#e8dcbc r0.85")
	_card = words("", 0.017, FRAME + Vector3(0, -0.205, 0.0105), Color("241b18"), "typed")
	tube([FRAME + Vector3(0, 0.27, 0.01), FRAME + Vector3(0, 0.33, 0.04), FRAME + Vector3(0, 0.34, 0.11)], 0.005, "#c77a55 r0.3 m0.9")
	cylinder(0.02, 0.24, FRAME + Vector3(0, 0.335, 0.12), "#c77a55 r0.3 m0.9").rotation.z = PI / 2.0
	_lamp_glass = cylinder(0.012, 0.2, FRAME + Vector3(0, 0.32, 0.112), "#8a6a48 r0.4")
	_lamp_glass.rotation.z = PI / 2.0
	_hang = handle("", Vector3(WIDE + 0.04, TALL + 0.04, 0.06), FRAME + Vector3(0, 0, 0.02), hang)


func _show_framed() -> void:
	if (_hung != null) == (framed >= 0) and not _card.text.is_empty():
		return
	if _hung != null:
		_hung.queue_free()
		_hung = null
	if framed >= 0:
		_hung = LullBooth.model(self, LullBooth.find(self, framed))
		_hung.position = FRAME + Vector3(0, 0.045, 0.008)
		_hung.rotation.x = PI / 2.0
		add_child(_hung)
	_card.text = "EVERY CHAIR\nONE PLAYER" if framed >= 0 else "RESERVED\nfor whoever fills every chair"
	_card.pixel_size = (0.021 if framed >= 0 else 0.0135) / 64.0
	_lamp_glass.set_surface_override_material(0, Blocks.material("#ffd9a0 r0.4 g2.4" if framed >= 0 else "#8a6a48 r0.4"))
