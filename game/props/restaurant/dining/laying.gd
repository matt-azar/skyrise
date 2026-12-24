class_name RestDiningLaying
extends Prop
## An unlaid table, a tray and Monsieur Anselme's ruler. Each piece is picked up from the
## tray, slid into place with the mouse and measured to the millimeter. Marks on the
## cloth show where everything belongs.

const TOP := 0.76
const TRAY := 0.744
const MIDDLE := Vector2(0, 0.36) # Of the plate, on the cloth.
const EDGE := 0.585 # How far from the table's middle a thing may stand.
const SMOOTH := 16.0
const SPEED := 0.12 # Meters a second, with the keys.
const SILVER := "#c9c8c2 r0.22 m0.95"
const GLASS := "#dcebe4 r0.05 a0.34"
## Each piece: its name, its place on the tray, where it belongs from the plate, and the
## half size of the space to point at.
const PIECES: Dictionary[String, Array] = {
	"plate": ["Plate", Vector2(0.9, 0.2), Vector2(0, 0), Vector2(0.15, 0.15)],
	"fork": ["Dinner fork", Vector2(0.7, 0.15), Vector2(-0.172, 0.01), Vector2(0.016, 0.1)],
	"fish_fork": ["Fish fork", Vector2(0.663, 0.15), Vector2(-0.202, 0.015), Vector2(0.016, 0.1)],
	"knife": ["Knife", Vector2(1.0, -0.12), Vector2(0.172, 0.01), Vector2(0.016, 0.1)],
	"spoon": ["Soup spoon", Vector2(1.04, -0.12), Vector2(0.205, 0.015), Vector2(0.017, 0.1)],
	"bread": ["Bread plate", Vector2(0.735, -0.11), Vector2(-0.235, -0.13), Vector2(0.079, 0.079)],
	"water": ["Water glass", Vector2(0.92, -0.17), Vector2(0.13, -0.17), Vector2(0.036, 0.036)],
	"wine": ["Wine glass", Vector2(0.84, -0.2), Vector2(0.205, -0.13), Vector2(0.03, 0.03)],
}

## Where each laid piece stands, from the table's middle.
var laid: Dictionary[String, Vector2] = {}
var napkin := ""
var place: RestPlace

var _station: PropStation
var _nodes: Dictionary[String, Node3D] = {}
var _in_hand := ""
var _at := "" # What is pointed at.
var _goal := Vector2.ZERO
var _spot := Vector2.ZERO
var _slide: Node3D
var _number: Label3D
var _tag: Label3D
var _marks: Dictionary[String, Node3D] = {}
var _napkin: MeshInstance3D
var _napkin_handle: Interactable
var _clear: Interactable


func _ready() -> void:
	remember()
	for id: String in PIECES:
		_nodes[id] = _build(id)
		_marks[id] = _build_mark(id)
	await FloorManager.breathe(self)
	_build_ruler()
	_station = station("Lay the table", "", Vector3(1.05, 0.12, 1.05), Vector3(0, 0.73, 0), Vector3(0.27, 1.56, 0.92), Vector3(0.27, TOP, 0.17))
	_station.wants_mouse = true
	_station.field_of_view = 58.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	place = RestPlace.add_to(self, "Place", Vector3(MIDDLE.x, TOP + 0.008, MIDDLE.y))
	_napkin = part(null, Vector3(-0.32, TOP, 0.35))
	_napkin_handle = handle("Set the napkin here", Vector3(0.12, 0.14, 0.12), Vector3(-0.32, TOP + 0.07, 0.35), _use_napkin)
	_clear = handle("Clear the table", Vector3(0.44, 0.1, 0.6), Vector3(0.86, 0.79, 0.04), func(_player: Player) -> void:
		clear())
	_tag = words("", 0.02, Vector3.ZERO, Color("fff0cc"), "serif_bold")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.outline_size = 12
	_tag.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	_tag.hide()
	var rules := Document.new()
	rules.text = "restaurant_dining/rules"
	rules.position = Vector3(-0.32, TOP + 0.003, -0.2)
	rules.rotation.y = 0.3
	add_child(rules)
	set_process(false)
	Blocks.light_from_probes(self)
	_show()


# --- Building


func _build(id: String) -> Node3D:
	var node := pivot(_on_tray(id))
	match id:
		"plate":
			lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.148, 0.01), Vector2(0.15, 0.013), Vector2(0.1, 0.006), Vector2(0, 0.005)], Vector3.ZERO, RestDish.PLATE, node)
			lathe([Vector2(0.145, 0.013), Vector2(0.127, 0.0105)], Vector3.ZERO, RestDish.RIM, node)
		"bread":
			lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.078, 0.008), Vector2(0.079, 0.01), Vector2(0.05, 0.004), Vector2(0, 0.003)], Vector3.ZERO, RestDish.PLATE, node)
			lathe([Vector2(0.076, 0.0102), Vector2(0.063, 0.0076)], Vector3.ZERO, RestDish.RIM, node)
		"water":
			lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.034, 0.002), Vector2(0.006, 0.006), Vector2(0.004, 0.08), Vector2(0.02, 0.09), Vector2(0.036, 0.12), Vector2(0.034, 0.165), Vector2(0.0325, 0.165), Vector2(0.034, 0.12), Vector2(0.018, 0.093), Vector2(0, 0.088)], Vector3.ZERO, GLASS, node)
		"wine":
			lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.03, 0.002), Vector2(0.005, 0.006), Vector2(0.004, 0.06), Vector2(0.018, 0.068), Vector2(0.029, 0.09), Vector2(0.026, 0.13), Vector2(0.0245, 0.13), Vector2(0.027, 0.09), Vector2(0.016, 0.071), Vector2(0, 0.066)], Vector3.ZERO, GLASS, node)
		_:
			var cut := part(Shapes.prism(_outline(id), 0.003, Blocks.material(SILVER)), Vector3(0, 0.0025, 0), node)
			cut.rotation.x = -PI / 2.0 # Its top points away from the guest.
	return node


## The shape of a fork, knife or spoon, its middle at 0.
func _outline(id: String) -> PackedVector2Array:
	var half: Array[Vector2] = [Vector2(0.006, -0.1), Vector2(0.0035, -0.03), Vector2(0.0035, 0.02), Vector2(0.012, 0.032), Vector2(0.0175, 0.052), Vector2(0.0155, 0.072), Vector2(0.006, 0.086)]
	if id == "knife":
		return PackedVector2Array([Vector2(-0.006, -0.1), Vector2(0.006, -0.1), Vector2(0.0045, -0.01), Vector2(0.01, 0.0), Vector2(0.0105, 0.08), Vector2(0.004, 0.105), Vector2(-0.005, 0.11), Vector2(-0.0045, -0.01)])
	if id != "spoon":
		half = [Vector2(0.006, -0.095), Vector2(0.0035, -0.025), Vector2(0.0035, 0.025), Vector2(0.012, 0.04), Vector2(0.012, 0.095), Vector2(0.008, 0.095), Vector2(0.007, 0.055), Vector2(0.0025, 0.055), Vector2(0.002, 0.095)]
	var whole := PackedVector2Array(half)
	for i: int in range(half.size() - 1, -1, -1):
		whole.append(Vector2(-half[i].x, half[i].y))
	return whole


## The mark for a piece on the cloth.
func _build_mark(id: String) -> Node3D:
	var at := MIDDLE + _belongs(id)
	var mark := pivot(Vector3(at.x, TOP + 0.0006, at.y))
	var size: Vector2 = PIECES[id][3]
	if size.x == size.y:
		lathe([Vector2(size.x, 0.0004), Vector2(size.x - 0.004, 0.0004)], Vector3.ZERO, "#7f9692 r1 a0.6", mark)
	else:
		var cut := part(Shapes.prism(_outline(id), 0.0005, Blocks.material("#7f9692 r1 a0.6")), Vector3.ZERO, mark)
		cut.rotation.x = -PI / 2.0
	return mark


func _build_ruler() -> void:
	var ruler := pivot(Vector3(MIDDLE.x, TOP + 0.002, 0.531))
	box(Vector3(0.5, 0.003, 0.026), Vector3.ZERO, "#e4d3a2 r0.5", ruler)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.0036, 0.0265), Vector3(side * 0.246, 0, 0), "#b08a45 r0.34 m0.85", ruler)
	var ticks := SurfaceTool.new()
	ticks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 47:
		var long := 0.011 if (i - 23) % 5 == 0 else 0.006
		ticks.append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.0007, 0.0004, long), "#1d1a18 r0.8")), 0, Transform3D(Basis.IDENTITY, Vector3((i - 23) * 0.01, 0.0016, -0.013 + long / 2.0)))
	ticks.set_material(Blocks.material("#1d1a18 r0.8"))
	part(ticks.commit(), Vector3.ZERO, ruler)
	var maker := words("ANSELME", 0.007, Vector3(0.0, 0.0019, 0.0075), Color("3a2c18"), "deco", ruler)
	maker.rotation.x = -PI / 2.0
	_slide = pivot(Vector3.ZERO, ruler)
	box(Vector3(0.004, 0.006, 0.034), Vector3.ZERO, "#b08a45 r0.34 m0.85", _slide)
	_number = words("", 0.016, Vector3(0, 0.004, 0.026), Color("14565c"), "serif_bold", _slide)
	_number.rotation.x = -PI / 2.0


# --- Laying


func _belongs(id: String) -> Vector2:
	return PIECES[id][2]


func _on_tray(id: String) -> Vector3:
	var at: Vector2 = PIECES[id][1]
	return Vector3(at.x, TRAY, at.y)


## How far a laid piece is from where it belongs, in millimeters.
func miss(id: String) -> float:
	return (laid[id] - MIDDLE - _belongs(id)).length() * 1000.0


func is_done() -> bool:
	return laid.size() == PIECES.size()


func _start() -> void:
	set_process(true)
	_spot = MIDDLE
	_station.say_hint("Click a piece, slide it, click to set it down.  Or [A] [D], [E], WASD.   [Q]  Step back")
	_point_at(_next())


func _stop() -> void:
	if not _in_hand.is_empty():
		laid.erase(_in_hand)
		_in_hand = ""
	set_process(false)
	_at = ""
	_show()


func _next() -> String:
	for id: String in PIECES:
		if not laid.has(id):
			return id
	return ""


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := _under((event as InputEventMouseMotion).position)
		if _in_hand.is_empty():
			_point_at(_nearest(at))
		else:
			_goal = at.limit_length(EDGE)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
			return
		var at := _under(button.position)
		if _in_hand.is_empty():
			_point_at(_nearest(at))
			if not _at.is_empty():
				lift(_at)
		else:
			_goal = at.limit_length(EDGE)
			_spot = _goal
			set_down()
	elif event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_echo():
		return
	elif event.is_action_pressed(&"fire") and _station.is_held():
		if not _in_hand.is_empty():
			set_down()
		elif not _at.is_empty():
			lift(_at)
	elif _in_hand.is_empty() and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		var ids := PIECES.keys()
		_point_at(ids[posmod(ids.find(_at) + (1 if event.is_action_pressed(&"right") else -1), ids.size())])


## The point of the cloth below the mouse.
func _under(mouse: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(Vector3.UP, to_global(Vector3.UP * TOP).y).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return _spot
	var here := to_local(hit as Vector3)
	return Vector2(here.x, here.z)


func _nearest(at: Vector2) -> String:
	var best := ""
	var nearest := 1.0
	for id: String in PIECES:
		var tray: Vector2 = PIECES[id][1]
		var off := ((at - (laid.get(id, tray) as Vector2)) / ((PIECES[id][3] as Vector2) + Vector2.ONE * 0.014)).abs()
		var how := maxf(off.x, off.y)
		if how < 1.0 and how * (PIECES[id][3] as Vector2).x < nearest: # Small things win from the plate.
			nearest = how * (PIECES[id][3] as Vector2).x
			best = id
	return best


func _point_at(id: String) -> void:
	_at = id
	_label()


## Takes a piece in hand, from the tray or from the cloth.
func lift(id: String) -> void:
	var tray: Vector2 = PIECES[id][1]
	_in_hand = id
	_spot = laid.get(id, tray)
	_goal = _spot if laid.has(id) else MIDDLE + _belongs(id) + Vector2(0.03, -0.03)
	laid.erase(id)
	sound("hotel_china" if id in ["plate", "bread"] else "hotel_clink" if id in ["water", "wine"] else "hotel_silver", _nodes[id].position, -18.0, 1.15)
	_show()


## Slides the piece in hand to a place on the cloth.
func slide_to(at: Vector2) -> void:
	_goal = at.limit_length(EDGE)
	_spot = _goal


func set_down() -> void:
	var id := _in_hand
	if id.is_empty():
		return
	_in_hand = ""
	laid[id] = _spot
	var off := miss(id)
	sound("hotel_china" if id in ["plate", "bread"] else "hotel_clink" if id in ["water", "wine"] else "hotel_silver", _nodes[id].position, -12.0)
	if off < 4.0:
		sound("restaurant_dining_true", _nodes[id].position, -12.0)
	Captions.say(self, _remark(id, off))
	_show()
	_point_at(_next())
	if is_done():
		_judge()


func _remark(id: String, off: float) -> String:
	var what := "The " + String(PIECES[id][0]).to_lower()
	var across := laid[id].x - MIDDLE.x - _belongs(id).x
	if off < 1.5:
		return "%s is in exactly the right place." % what
	if off < 4.0:
		return "%s is %d mm off." % [what, roundi(off)]
	if off < 12.0:
		return "%s is %d mm too %s." % [what, roundi(off), ("far right" if across > 0.0 else "far left") if absf(across) * 1000.0 > off * 0.7 else ("near the edge" if laid[id].y - MIDDLE.y - _belongs(id).y > 0.0 else "far from the edge")]
	return "%s is %d mm off. Move it to its mark on the cloth." % [what, roundi(off)]


func score() -> float:
	var sum := 0.0
	for id: String in laid:
		sum += miss(id)
	return sum / maxf(laid.size(), 1.0)


func _judge() -> void:
	var off := score()
	await get_tree().create_timer(1.6, false).timeout
	if not is_done():
		return
	_station.leave()
	RestDiningTube.answer(self, "laid_best" if off < 4.0 else "laid_good" if off < 11.0 else "laid_poor")
	fact("restaurant_table_laid")


func clear() -> void:
	if place.is_full():
		Captions.say(self, "There is still a plate on it.")
		return
	laid.clear()
	place.restore({})
	sound("hotel_china", Vector3(0.86, TOP, 0), -8.0, 0.9)
	_show()


func _process(delta: float) -> void:
	if _in_hand.is_empty():
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_goal = (_goal + stick * SPEED * delta).limit_length(EDGE)
	_spot = _spot.lerp(_goal, 1.0 - exp(-SMOOTH * delta))
	_nodes[_in_hand].position = Vector3(_spot.x, TOP + 0.012, _spot.y)
	_slide.position.x = clampf(_spot.x - MIDDLE.x, -0.24, 0.24)
	_number.text = "%d" % roundi(absf(_spot.x - MIDDLE.x) * 1000.0)
	_label()


func _label() -> void:
	var id := _in_hand if not _in_hand.is_empty() else _at
	_tag.visible = not id.is_empty() and _station.in_use()
	if not _tag.visible:
		return
	_tag.text = String(PIECES[id][0])
	if not _in_hand.is_empty():
		_tag.text += "\n%d mm to go" % roundi((_spot - MIDDLE - _belongs(id)).length() * 1000.0)
	elif laid.has(id):
		_tag.text += "\n%d mm" % roundi(miss(id))
	_tag.position = _nodes[id].position + Vector3(0, 0.06 if not id in ["water", "wine"] else 0.2, -0.05)


# --- Afterward


func _use_napkin(player: Player) -> void:
	var hands := Hands.of(player)
	if not Hands.has(self, "napkin"):
		Captions.say(self, "Fold a napkin at the folding board first." if napkin.is_empty() else "You need another folded napkin to replace this one.")
		return
	var before := napkin
	napkin = String(hands.item.data.kind)
	hands.discard()
	if not before.is_empty():
		hands.take(RestDiningCloth.held(before))
	sound("restaurant_dining_cloth", _napkin.position, -10.0)
	_show()


func capture() -> Variant:
	var spots := {}
	for id: String in laid:
		spots[id] = [laid[id].x, laid[id].y]
	return {"laid": spots, "napkin": napkin}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	laid.clear()
	var spots: Dictionary = saved.get("laid", {})
	for id: String in spots:
		if PIECES.has(id):
			laid[id] = Vector2(float(spots[id][0]), float(spots[id][1]))
	napkin = String(saved.get("napkin", ""))
	if not RestDiningCloth.NAMES.has(napkin):
		napkin = ""
	_show()


func _show() -> void:
	if _tag == null: # Still being built.
		return
	for id: String in PIECES:
		if id != _in_hand:
			_nodes[id].position = Vector3(laid[id].x, TOP, laid[id].y) if laid.has(id) else _on_tray(id)
		_marks[id].visible = not laid.has(id)
	var done := is_done()
	_station.prompt = "Straighten the table" if done else "Lay the table"
	for node: Node in place.get_children():
		if node is Interactable:
			(node as Interactable).collision_layer = Interactable.LAYER if done else 0
	_napkin_handle.prompt = "Set the napkin here" if napkin.is_empty() else "Replace the napkin"
	_napkin.visible = done and not napkin.is_empty()
	if not napkin.is_empty():
		_napkin.mesh = RestDiningCloth.napkin(napkin)
	_napkin_handle.collision_layer = Interactable.LAYER if done else 0
	_clear.collision_layer = Interactable.LAYER if not laid.is_empty() else 0
	_label()
