class_name HotelSuitcase
extends Prop
## A guest's case with their room on its tag. It opens, and it can be carried up
## to the room. Left there and not looked at, it is taken in.

const SIZE := Vector3(0.58, 0.18, 0.38)
const BASE := 0.13

## The room it belongs to. Empty for the case with no tag.
@export var number := ""
@export var color := "#5a3420 r0.5"

var is_open := false
var taken := false

var _model: Node3D
var _lid: Node3D
var _top: Interactable
var _front: Interactable
var _held: WeakRef
var _inside: Array[Interactable] = []


func _ready() -> void:
	remember()
	_model = pivot(Vector3.ZERO)
	_lid = _build(_model, SIZE, color)
	_fill()
	HotelPaper.merge(_model)
	_top = handle("", Vector3(SIZE.x, 0.06, SIZE.z), Vector3(0, BASE + 0.05, 0), func(_player: Player) -> void: _swing(not is_open), _model)
	_front = handle("", Vector3(SIZE.x, 0.13, 0.05), Vector3(0, 0.07, SIZE.z / 2.0 + 0.03), _lift)
	_swing(false, true)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(_refresh)
	HotelPaper.every(self, 0.5, _refresh)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
	_refresh()


func lid() -> Interactable:
	return _top


func grip() -> Interactable:
	return _front


## Case walls, lining, corners, handle and tag. Returns the lid's hinge.
func _build(root: Node3D, size: Vector3, paint: String) -> Node3D:
	var base := size.y * 0.7
	var wall := 0.012
	box(Vector3(size.x, wall, size.z), Vector3(0, wall / 2.0, 0), paint, root)
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x, base, wall), Vector3(0, base / 2.0, side * (size.z - wall) / 2.0), paint, root)
		box(Vector3(wall, base, size.z), Vector3(side * (size.x - wall) / 2.0, base / 2.0, 0), paint, root)
		box(Vector3(0.04, 0.028, 0.006), Vector3(side * size.x * 0.3, base - 0.005, size.z / 2.0 + 0.003), "hotel_gold", root)
		for end: float in [-1.0, 1.0]:
			rounded(Vector3(0.05, 0.05, 0.05), 0.012, Vector3(side * (size.x / 2.0 - 0.022), 0.022, end * (size.z / 2.0 - 0.022)), "hotel_brass", root)
	box(Vector3(size.x - 0.03, 0.004, size.z - 0.03), Vector3(0, wall + 0.003, 0), "hotel_velvet_red", root)
	tube([Vector3(-0.07, base * 0.55, size.z / 2.0), Vector3(-0.06, base * 0.55, size.z / 2.0 + 0.03), Vector3(0.06, base * 0.55, size.z / 2.0 + 0.03), Vector3(0.07, base * 0.55, size.z / 2.0)], 0.009, "#2c1a10 r0.5", root)
	if not number.is_empty():
		var tag := box(Vector3(0.09, 0.05, 0.002), Vector3(0.12, base * 0.35, size.z / 2.0 + 0.012), "#e6d6a8 r0.8", root)
		tag.rotation.z = -0.12
		words(number, 0.036, Vector3(0, 0, 0.002), Color("5a1a14"), "deco", tag)
	var hinge := pivot(Vector3(0, base, -size.z / 2.0), root)
	var deep := size.y - base
	var fine := size.x / SIZE.x
	var leather := "#2c1a10 r0.5"
	for y: float in [0.004, base - 0.002]:
		_piping(Vector2(size.x, size.z), Vector3(0, y, 0), 0.0055 * fine, root)
	for y: float in [0.002, deep]:
		_piping(Vector2(size.x, size.z), Vector3(0, y, size.z / 2.0), 0.0055 * fine, hinge)
	# Straps down the front and back of both halves, each with its buckle in front.
	for side: float in [-1.0, 1.0]:
		var x := side * size.x * 0.3
		for way: float in [-1.0, 1.0]:
			box(Vector3(0.032 * fine, base, 0.005), Vector3(x, base / 2.0, way * (size.z / 2.0 + 0.0025)), leather, root)
			box(Vector3(0.032 * fine, deep, 0.005), Vector3(x, deep / 2.0, size.z / 2.0 + way * (size.z / 2.0 + 0.0025)), leather, hinge)
		var z := size.z / 2.0 + 0.007
		var high := base * 0.5
		var buckle: Array[Vector3] = [Vector3(x - 0.022, high - 0.016, z), Vector3(x + 0.022, high - 0.016, z), Vector3(x + 0.022, high + 0.016, z), Vector3(x - 0.022, high + 0.016, z), Vector3(x - 0.022, high - 0.016, z)]
		tube(buckle, 0.0035 * fine, "hotel_brass", root)
		box(Vector3(0.003, 0.03, 0.003), Vector3(x, high, z + 0.002), "hotel_brass", root)
		for hole: int in 2:
			ball(0.0028, Vector3(x, high - 0.028 - hole * 0.012, size.z / 2.0 + 0.0055), "hotel_gold", root)
	box(Vector3(size.x, wall, size.z), Vector3(0, deep - wall / 2.0, size.z / 2.0), paint, hinge)
	for side: float in [-1.0, 1.0]:
		box(Vector3(wall, deep, size.z), Vector3(side * (size.x - wall) / 2.0, deep / 2.0, size.z / 2.0), paint, hinge)
		box(Vector3(size.x, deep, wall), Vector3(0, deep / 2.0, size.z / 2.0 + side * (size.z - wall) / 2.0), paint, hinge)
		box(Vector3(0.032 * size.x / SIZE.x, 0.004, size.z + 0.01), Vector3(side * size.x * 0.3, deep + 0.001, size.z / 2.0), "#2c1a10 r0.5", hinge)
		for end: float in [-1.0, 1.0]:
			rounded(Vector3(0.05, 0.05, 0.05), 0.012, Vector3(side * (size.x / 2.0 - 0.022), deep - 0.022, size.z / 2.0 + end * (size.z / 2.0 - 0.022)), "hotel_brass", hinge)
	box(Vector3(size.x - 0.03, 0.003, size.z - 0.03), Vector3(0, deep - wall - 0.002, size.z / 2.0), "hotel_velvet_red", hinge)
	HotelPaper.merge(hinge)
	HotelPaper.merge(root)
	return hinge


## A welted seam round an edge, its corners turned.
func _piping(across: Vector2, at: Vector3, thick: float, parent: Node3D) -> void:
	var w := across.x / 2.0
	var d := across.y / 2.0
	var turn := 0.022
	var path: Array[Vector3] = []
	for corner: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		var middle := Vector2(corner.x * (w - turn), corner.y * (d - turn))
		var from := atan2(corner.y, corner.x) - PI / 4.0
		for i: int in 4:
			var angle := from + i * PI / 6.0
			path.append(at + Vector3(middle.x + cos(angle) * turn, 0, middle.y + sin(angle) * turn))
	path.append(path[0])
	tube(path, thick, "#2c1a10 r0.5", parent)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_top.prompt = "Close the case" if now else "Open the case"
	_front.prompt = "Carry the case" + (" for " + number if not number.is_empty() else " with no name")
	# Open, only the lid's edge closes it, so the things inside are in reach.
	(_top.get_child(0) as CollisionShape3D).position = Vector3(0, 0.12, -SIZE.z / 2.0 - 0.03) if now else Vector3.ZERO
	((_top.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(SIZE.x, 0.3, 0.12) if now else Vector3(SIZE.x, 0.06, SIZE.z)
	for thing: Interactable in _inside:
		HotelPaper.allow(thing, now and not taken)
	var goal := -1.85 if now else 0.0
	if instant:
		_lid.rotation.x = goal
		return
	sound("hotel_case", Vector3(0, 0.15, 0), -7.0, 1.0 if now else 0.9)
	create_tween().tween_property(_lid, "rotation:x", goal, 0.5).set_trans(Tween.TRANS_SINE)


func _lift(player: Player) -> void:
	if taken:
		if Hands.has(self, _id()):
			Hands.of(player).discard()
			_held = null
			_refresh()
		return
	if is_open:
		_swing(false, true)
	var bag := Bag.new(StringName(_id()), "Suitcase for " + number if not number.is_empty() else "Suitcase with no name", SIZE)
	bag.number = number
	_build(bag, SIZE, color)
	bag.pose = Transform3D(Basis.from_euler(Vector3(1.35, 0.1, 0)), Vector3(0.3, -0.42, -0.75))
	bag.mass = 12.0
	_held = weakref(bag)
	sound("hotel_case", Vector3(0, 0.15, 0), -9.0, 0.8)
	_refresh()
	Hands.of(player).take(bag)
	_refresh()


func _id() -> String:
	return "suitcase:" + (number if not number.is_empty() else "none")


## Shows the case unless the player has it or it has been taken in upstairs.
func _refresh() -> void:
	if _front == null:
		return
	var hotel := Hotel.of(self)
	var delivered := hotel != null and (hotel.memory.get("luggage", []) as Array).has(number)
	taken = delivered or (_held != null and _held.get_ref() != null)
	_model.visible = not taken
	HotelPaper.allow(_top, not taken)
	for thing: Interactable in _inside:
		HotelPaper.allow(thing, is_open and not taken)
	_front.prompt = "Put the case back" if taken else "Carry the case" + (" for " + number if not number.is_empty() else " with no name")
	HotelPaper.allow(_front, not taken or Hands.has(self, _id()))


func _add(prompt: String, size: Vector3, at: Vector3, action: Callable) -> void:
	_inside.append(handle(prompt, size, at, action, _model))


func _fold(size: Vector3, at: Vector3, paint: String) -> void:
	rounded(size, minf(size.y * 0.45, 0.02), at, paint, _model)


func _fill() -> void:
	match number:
		"2402": # Mr. Pell's samples: six doorbells.
			box(Vector3(0.5, 0.05, 0.3), Vector3(0, 0.05, 0), "hotel_velvet_green", _model)
			for i: int in 6:
				var at := Vector3((i % 3 - 1) * 0.16, 0.076, (i / 3 - 0.5) * 0.14)
				lathe([Vector2(0.0, 0), Vector2(0.045, 0), Vector2(0.042, 0.01), Vector2(0.024, 0.014), Vector2(0.022, 0.012), Vector2(0, 0.012)], at, "hotel_brass" if i % 2 else "hotel_gold", _model)
				lathe([Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.013, 0.008), Vector2(0, 0.01)], at + Vector3(0, 0.011, 0), "hotel_china", _model)
				_add("Press the doorbell", Vector3(0.12, 0.05, 0.12), at + Vector3(0, 0.02, 0), func(_player: Player) -> void:
					sound("hotel_doorbell", at, -5.0, pow(2.0, [0, 2, 4, 5, 7, 9][i] / 12.0) * 0.9))
		"2506": # Packed for two nights.
			_fold(Vector3(0.26, 0.05, 0.3), Vector3(-0.13, 0.045, 0), "#e8e2d4 r0.9")
			_fold(Vector3(0.24, 0.04, 0.28), Vector3(-0.13, 0.085, 0), "#1f4a34 r0.7")
			_fold(Vector3(0.2, 0.06, 0.12), Vector3(0.14, 0.05, -0.08), "#c8b088 r0.9")
			var pearls: Array[Vector3] = []
			for i: int in 26:
				pearls.append(Vector3(-0.13 + cos(i * TAU / 26.0) * 0.06, 0.11, sin(i * TAU / 26.0) * 0.045))
			for at: Vector3 in pearls:
				ball(0.006, at, "#f2ead8 r0.2", _model)
			var sheet := box(Vector3(0.12, 0.002, 0.17), Vector3(0.15, 0.085, 0.05), "#efe8d6 r0.9", _model)
			sheet.rotation.y = 0.2
			_add("Read the packing list", Vector3(0.18, 0.05, 0.2), Vector3(0.15, 0.09, 0.05), func(player: Player) -> void:
				HotelPaper.show(player, _model, "hotel_hall/strand_list", Transform3D(Basis.IDENTITY, Vector3(0.15, 0.09, 0.05))))
		"2502": # Mr. Oriel's spare time.
			box(Vector3(0.5, 0.03, 0.3), Vector3(0, 0.035, 0), "hotel_velvet_green", _model)
			for i: int in 9:
				var wide := 0.02 + 0.011 * (i * 5 % 4)
				var at := Vector3(-0.17 + (i % 5) * 0.082, 0.055 + 0.003 * (i % 2), -0.08 + (i / 5) * 0.13)
				lathe([Vector2(0.005, 0), Vector2(wide, 0), Vector2(wide, 0.005), Vector2(0.005, 0.005)], at, "hotel_gold" if i % 2 else "hotel_brass", _model)
				for tooth: int in 10:
					var bar := box(Vector3(0.005, 0.005, wide * 2.0 + 0.012), at + Vector3(0, 0.0025, 0), "hotel_gold" if i % 2 else "hotel_brass", _model)
					bar.rotation.y = tooth * PI / 10.0
			_add("Listen to the clock parts", Vector3(0.46, 0.06, 0.28), Vector3(0, 0.07, 0), func(_player: Player) -> void:
				sound("loop_hotel_tick", Vector3(0, 0.1, 0), -4.0, 1.5)
				Captions.say(self, "One of the parts is ticking."))
		_: # A case in a case in a case.
			var size := SIZE
			var parent := _model
			var outer: Array[Interactable] = []
			for i: int in 3:
				size *= 0.66
				var inner := pivot(Vector3(0.0, 0.018 if i == 0 else 0.015, 0), parent)
				var hinge := _build(inner, size, ["#7a2c24 r0.5", "#28483c r0.5", "#c8a868 r0.5"][i])
				var depth := i
				var opens := handle("Open the smaller case" if i < 2 else "Open the smallest case", Vector3(size.x, size.y * 0.5, size.z), Vector3(0, size.y * 0.85, 0), func(_player: Player) -> void: pass, inner)
				opens.used.connect(func(_player: Player) -> void:
					sound("hotel_case", Vector3(0, 0.1, 0), -8.0, 1.2 + depth * 0.25)
					create_tween().tween_property(hinge, "rotation:x", -1.85, 0.4).set_trans(Tween.TRANS_SINE)
					HotelPaper.allow(opens, false)
					if outer.size() > depth + 1:
						HotelPaper.allow(outer[depth + 1], true))
				outer.append(opens)
				if i > 0:
					HotelPaper.allow(opens, false)
				parent = inner
			_inside.append(outer[0])
			var tag := box(Vector3(0.08, 0.002, 0.045), Vector3(0, 0.012, 0), "#e2cf9e r0.8", parent)
			tag.rotation.y = 0.2
			var last := parent
			var read := handle("Read the tag", Vector3(0.12, 0.04, 0.08), Vector3(0, 0.02, 0), func(player: Player) -> void:
				HotelPaper.show(player, last, "hotel_hall/case_tag", Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))), parent)
			outer.append(read)
			HotelPaper.allow(read, false)


## The case while the player has it, or where they put it down.
class Bag extends Held:
	const SETTLE := 5.0

	var number := ""
	var _lying := 0.0

	func _process(delta: float) -> void:
		if number.is_empty() or not get_parent() is Hands.Dropped:
			_lying = 0.0
			return
		_lying += delta
		if _lying < SETTLE:
			return
		_lying = SETTLE - 1.0 # Look again in a second.
		var hotel := Hotel.of(self)
		if hotel == null or hotel.place_of(global_position) != "room_" + number:
			return
		if hotel.is_watched(global_position + Vector3.UP * 0.1) or hotel.is_watched(global_position + Vector3.UP * 0.4):
			return
		(hotel.memory.get_or_add("luggage", []) as Array).append(number)
		var note := Document.new()
		note.text = "hotel_hall/thanks"
		get_parent().get_parent().add_child(note)
		note.global_position = global_position + Vector3.UP * 0.003
		hotel.tell(&"luggage", {"room": number})
		get_parent().queue_free()
