class_name HotelRoomDrawers
extends Prop
## Furniture with drawers that slide out. The scripts for each piece only say
## where its drawers are. Other scripts can put things in with `inside(number)`.

## Pages lying in the drawers, by number: "hotel_rooms/guide". Empty for none.
@export var papers: PackedStringArray = []

var open: Array[bool] = []

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _things: Array[Interactable] = []
var _homes: Array[Vector3] = []
var _tweens: Array[Tween] = []


## Each drawer's front: its size, and the middle of its face when shut.
func _layout() -> Array[AABB]:
	return []


## How far back the drawers go.
func _depth() -> float:
	return 0.34


func _ready() -> void:
	remember()
	add_to_group(HotelBed.GROUP)
	for face: AABB in _layout():
		_add_drawer(face.size, face.position)


## The bottom of a drawer, to put things in. It moves with the drawer.
func inside(number: int) -> Node3D:
	return _drawers[number].get_node(^"Inside") as Node3D


func in_the_night() -> void:
	slide(randi() % open.size(), true, true)


func capture() -> Variant:
	return open.duplicate()


func restore(saved: Variant) -> void:
	for i: int in mini((saved as Array).size(), open.size()):
		slide(i, bool((saved as Array)[i]), true)


func slide(number: int, now: bool, instant := false) -> void:
	open[number] = now
	_handles[number].prompt = "Close the drawer" if now else "Open the drawer"
	if _things[number] != null:
		HotelParts.allow(_things[number], now)
	var to := _homes[number] + Vector3(0, 0, _depth() * 0.72 if now else 0.0)
	if _tweens[number] != null:
		_tweens[number].kill()
	if instant:
		_drawers[number].position = to
		return
	sound("hotel_drawer", _homes[number], -10.0, 1.05 if now else 0.92)
	_tweens[number] = create_tween()
	_tweens[number].tween_property(_drawers[number], "position", to, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _add_drawer(size: Vector3, at: Vector3) -> void:
	var number := _drawers.size()
	var deep := _depth()
	var drawer := pivot(at)
	part(HotelParts.shared("drawer %s %s" % [size, deep], func() -> Array:
		var low := -size.y / 2.0
		var parts: Array = [
			HotelParts.box(size.x, size.y, 0.022, 0, low, -0.011, "hotel_walnut", 0.006),
			HotelParts.box(size.x - 0.05, 0.004, 0.004, 0, -low - 0.026, 0.001, "hotel_gold"),
			HotelParts.box(size.x - 0.05, 0.004, 0.004, 0, low + 0.022, 0.001, "hotel_gold"),
			HotelParts.box(size.x - 0.04, 0.01, deep, 0, low + 0.012, -deep / 2.0 - 0.02, "#9a7a54 r0.7"),
			HotelParts.box(size.x - 0.04, size.y * 0.7, 0.01, 0, low + 0.012, -deep - 0.015, "#9a7a54 r0.7"),
			HotelParts.box(minf(size.x * 0.3, 0.14), 0.016, 0.018, 0, -0.008, 0.014, "hotel_gold", 0.007),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(HotelParts.box(0.01, size.y * 0.7, deep, side * (size.x / 2.0 - 0.025), low + 0.012, -deep / 2.0 - 0.02, "#9a7a54 r0.7"))
		return parts), Vector3.ZERO, drawer)
	var inner := pivot(Vector3(0, -size.y / 2.0 + 0.023, -deep * 0.42), drawer)
	inner.name = "Inside"
	_homes.append(at)
	_drawers.append(drawer)
	_tweens.append(null)
	open.append(false)
	_handles.append(handle("Open the drawer", size + Vector3(0, 0, 0.03), Vector3(0, 0, 0.004), func(_player: Player) -> void:
		slide(number, not open[number]), drawer))
	var paper := papers[number] if number < papers.size() else ""
	if paper.is_empty():
		_things.append(null)
		return
	var shape: Array = Document.find(paper).get("size", [0.15, 0.2])
	var booklet := Vector3(shape[0], 0.008, shape[1])
	var plain := String(Document.find(paper).get("style", "")) != "deco"
	part(HotelParts.shared("booklet %s %s" % [booklet, plain], func() -> Array:
		if plain: # A stack of paper.
			return [HotelParts.box(booklet.x, booklet.y, booklet.z, 0, 0, 0, "#efe8d6 r0.9"), HotelParts.box(booklet.x * 0.6, 0.001, 0.006, 0, booklet.y, -booklet.z * 0.38, "hotel_gold")]
		return [HotelParts.box(booklet.x, booklet.y, booklet.z, 0, 0, 0, "#1d2a2c r0.5"),
				HotelParts.box(booklet.x * 0.8, 0.001, 0.004, 0, booklet.y, -booklet.z * 0.3, "hotel_gold"),
				HotelParts.box(booklet.x * 0.8, 0.001, 0.004, 0, booklet.y, booklet.z * 0.3, "hotel_gold"),
				HotelParts.box(booklet.x * 0.4, 0.001, booklet.x * 0.4, 0, booklet.y, 0, "hotel_gold")]), Vector3.ZERO, inner)
	var note := handle("Read " + String(Document.find(paper).get("name", "note")), booklet + Vector3(0.02, 0.03, 0.02), Vector3(0, 0.02, 0),
			func(player: Player) -> void: HotelParts.read(inner, player, paper, Vector3(0, 0.02, 0)), inner)
	HotelParts.allow(note, false)
	_things.append(note)
