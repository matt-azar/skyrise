extends Prop
## Parts of a chair on a gray table, and an outline of one to put them in. Any
## part goes in any place, and stays there. A small light has an opinion.

const GRAY := "#8f9295 r0.95"
const LINE := "#f2f3f3 r0.9 g0.35"
const PART := "chair_part"
const LEG := Vector3(0.06, 0.42, 0.06)
const SEAT := Vector3(0.48, 0.06, 0.46)
const BACK := Vector3(0.46, 0.5, 0.06)
## Kind, title, size, place on the table and turn there.
const PARTS: Array[Array] = [
	["leg", "Leg", LEG, Vector3(-0.38, 0.5, -0.14), 90.0], ["leg", "Leg", LEG, Vector3(-0.38, 0.5, -0.04), 90.0],
	["leg", "Leg", LEG, Vector3(-0.38, 0.5, 0.06), 90.0], ["leg", "Leg", LEG, Vector3(-0.38, 0.5, 0.16), 90.0],
	["seat", "Flat part", SEAT, Vector3(0.18, 0.5, 0.05), 0.0], ["back", "Other flat part", BACK, Vector3(0.18, 0.56, -0.02), 0.0],
	["spare", "Spare part", Vector3(0.2, 0.2, 0.2), Vector3(-0.17, 0.5, 0.2), 0.0],
]
const SLOTS: Array[Array] = [
	["leg", LEG, Vector3(-0.2, 0, -0.19)], ["leg", LEG, Vector3(0.2, 0, -0.19)], ["leg", LEG, Vector3(-0.2, 0, 0.19)], ["leg", LEG, Vector3(0.2, 0, 0.19)],
	["seat", SEAT, Vector3(0, 0.42, 0)], ["back", BACK, Vector3(0, 0.48, -0.19)],
]
const TRAY := -1
const AWAY := -2 # In the player's hands, or wherever it was put down.
const SITE := Vector3(1.45, 0, 0.1)

## Which slot each part is in, or TRAY or AWAY.
var places: Array[int] = []
var agreed := false

var _bodies: Array[Node3D] = []
var _takers: Array[Interactable] = []
var _slots: Array[Interactable] = []
var _outlines: Array[MeshInstance3D] = []
var _site: Node3D
var _solid: StaticBody3D
var _seat: Seat
var _bulb: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _reset: Interactable


func _ready() -> void:
	remember()
	_site = pivot(SITE)
	_site.rotation.y = -0.3
	_draw_floor()
	for i: int in PARTS.size():
		places.append(TRAY)
		var body := pivot(Vector3.ZERO)
		_bodies.append(body)
		_mesh(body, PARTS[i][2])
		_takers.append(handle("Take the " + String(PARTS[i][1]).to_lower(), (PARTS[i][2] as Vector3).max(Vector3.ONE * 0.08), Vector3.UP * (PARTS[i][2] as Vector3).y / 2.0, _take.bind(i), body))
	for i: int in SLOTS.size():
		var size: Vector3 = SLOTS[i][1]
		_outlines.append(part(_edges(size), SLOTS[i][2], _site))
		_slots.append(handle("Put it here", (size + Vector3.ONE * 0.01).max(Vector3.ONE * 0.13), (SLOTS[i][2] as Vector3) + Vector3.UP * size.y / 2.0, _put.bind(i), _site))
	_solid = StaticBody3D.new()
	_solid.collision_layer = 0
	_site.add_child(_solid)
	Blocks.add_shape(_solid, "Shape", Vector3(0.48, 0.48, 0.46), Vector3(0, 0.24, 0))
	Blocks.add_shape(_solid, "Back", Vector3(0.46, 0.5, 0.06), Vector3(0, 0.73, -0.19))
	_seat = Seat.new()
	_seat.name = "Seat"
	_seat.position = Vector3(0, 0.48, 0.02)
	_seat.size = Vector3(0.5, 1.0, 0.5)
	_site.add_child(_seat)
	_make_judge()
	_reset = handle("Put all the parts back", Vector3(0.9, 0.36, 0.62), Vector3(0, 0.2, 0), func(_player: Player) -> void: _put_back())
	_arrange()


func _make_judge() -> void:
	var post := pivot(Vector3(2.12, 0, -0.32))
	post.rotation.y = -0.45
	box(Vector3(0.12, 1.1, 0.12), Vector3(0, 0.55, 0), GRAY, post)
	_bulb = ball(0.05, Vector3(0, 1.15, 0), GRAY, post)
	_light = lamp(Vector3(0, 1.2, 0.12), Color.WHITE, 0.45, 2.2, post)
	box(Vector3(0.26, 0.17, 0.002), Vector3(0, 0.93, 0.066), "#ece6d6 r0.9", post)
	_label = words("", 0.043, Vector3(0, 0.93, 0.068), Color("26304a"), "hand", post)
	_label.line_spacing = -14.0
	_label.shaded = true


## The plan of a chair, as painted on the floor by somebody who measured one.
func _draw_floor() -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.7, 0.002, 0.012), Vector3(0, 0.002, side * 0.35), LINE, _site)
		box(Vector3(0.012, 0.002, 0.7), Vector3(side * 0.35, 0.002, 0), LINE, _site)
	var title := words("CHAIR", 0.11, Vector3(0, 0.003, 0.45), Color("f2f3f3"), "sign", _site)
	title.rotation.x = -PI / 2.0


func _process(_delta: float) -> void:
	var held := _held() >= 0
	for i: int in _slots.size():
		var filled := places.has(i)
		_slots[i].prompt = "Take it back out" if filled else "Put it here"
		# A finished chair is for sitting on. The table takes it apart again.
		_slots[i].collision_layer = Interactable.LAYER if (filled or held) and not agreed else 0
	if agreed and _solid.collision_layer == 0:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null or player.global_position.distance_to(_site.global_position) > 0.72:
			_solid.collision_layer = 1


## The part in the player's hands, or -1.
func _held() -> int:
	if get_tree().get_first_node_in_group(&"player") == null:
		return -1
	var held := Hands.carried(self)
	return String(held.id).get_slice(":", 1).to_int() if held != null and String(held.id).begins_with(PART + ":") else -1


func _take(player: Player, number: int) -> void:
	places[number] = AWAY
	var size: Vector3 = PARTS[number][2]
	var held := Held.new(StringName("%s:%d" % [PART, number]), PARTS[number][1], size)
	_mesh(held, size)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.5, 0)), Vector3(0.3, -0.42 - size.y * 0.3, -0.85))
	held.data["ours"] = true
	Hands.of(player).take(held)
	sound("white_room_attempts_place", _bodies[number].position, -10.0, 1.3)
	_arrange()


func _put(player: Player, slot: int) -> void:
	if places.has(slot):
		_take(player, places.find(slot))
		return
	var number := _held()
	if number < 0:
		return
	Hands.of(player).discard()
	places[number] = slot
	sound("white_room_attempts_place", SITE + (SLOTS[slot][2] as Vector3), -4.0, 1.0)
	var was := agreed
	_arrange()
	if agreed and not was:
		sound("white_room_attempts_agreed", SITE + Vector3.UP, -5.0)
		fact("white_room_chair_agreed")
	elif _filled() == SLOTS.size() and not agreed:
		sound("white_room_attempts_doubt", SITE + Vector3.UP, -6.0)


## Every part goes home, even one that was left lying about.
func _put_back() -> void:
	if _seat.sitter != null:
		_seat.sitter.stand()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and _held() >= 0:
		Hands.of(player).discard()
	var floors := FloorManager.containing(self)
	if floors != null:
		for node: Node in floors.floor_root.get_children():
			var dropped := node as Hands.Dropped
			if dropped != null and String(dropped.item.id).begins_with(PART + ":"):
				dropped.queue_free()
	places.fill(TRAY)
	sound("white_room_attempts_place", Vector3(0, 0.5, 0), -5.0, 0.8)
	_arrange()


func _filled() -> int:
	return places.filter(func(at: int) -> bool: return at >= 0).size()


## Shows everything where it is, and asks the light.
func _arrange() -> void:
	var right := 0
	for i: int in PARTS.size():
		var at := places[i]
		var body := _bodies[i]
		body.visible = at != AWAY
		_takers[i].collision_layer = Interactable.LAYER if at == TRAY else 0
		if at == TRAY:
			var flat := Basis(Vector3.RIGHT, PI / 2.0) if PARTS[i][0] == "leg" or PARTS[i][0] == "back" else Basis.IDENTITY
			body.transform = Transform3D(flat, PARTS[i][3])
			if PARTS[i][0] != "spare" and PARTS[i][0] != "seat":
				body.position += Vector3(0, (PARTS[i][2] as Vector3).z / 2.0, -(PARTS[i][2] as Vector3).y / 2.0)
		elif at >= 0:
			body.transform = _site.transform * Transform3D(Basis.IDENTITY, SLOTS[at][2])
			if PARTS[i][0] == SLOTS[at][0]:
				right += 1
	for i: int in SLOTS.size():
		_outlines[i].visible = not places.has(i)
	agreed = right == SLOTS.size()
	var count := _filled()
	if not agreed:
		_solid.collision_layer = 0
	_seat.collision_layer = Seat.SEAT_LAYER if agreed else 0
	var full := count == SLOTS.size()
	_label.text = "CHAIR.\nAgreed. A guest\nmay try it." if agreed \
			else "NOT A CHAIR.\nWe asked\nanother chair." if full \
			else "CHAIR?\nSix parts,\nin some order." if count == 0 else "CHAIR?\n%d of 6.\nNot yet." % count
	var glow := "#d6ffe4 r0.6 g2.2" if agreed else "#ffb45a r0.6 g1.8" if full else GRAY
	_bulb.material_override = Blocks.material(glow)
	_light.visible = full
	_light.light_color = Color("d6ffe4") if agreed else Color("ffb45a")


## Adds a part's block, standing on its underside.
func _mesh(parent: Node3D, size: Vector3) -> void:
	part(Blocks.box_mesh(size - Vector3.ONE * 0.002, GRAY), Vector3.UP * size.y / 2.0, parent)


## The twelve edges of a box that is not there yet.
func _edges(size: Vector3) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(LINE))
	for axis: int in 3:
		var long := Vector3.ONE * 0.005
		long[axis] = size[axis]
		var bar := BoxMesh.new()
		bar.size = long
		for a: float in [-0.5, 0.5]:
			for b: float in [-0.5, 0.5]:
				var at := Vector3.UP * size.y / 2.0
				at[(axis + 1) % 3] += a * size[(axis + 1) % 3]
				at[(axis + 2) % 3] += b * size[(axis + 2) % 3]
				tool.append_from(bar, 0, Transform3D(Basis.IDENTITY, at))
	return tool.commit()


func capture() -> Variant:
	return places.map(func(at: int) -> int: return at if at >= 0 else TRAY)


func restore(state: Variant) -> void:
	for i: int in mini(places.size(), (state as Array).size()):
		places[i] = int(state[i])
	_arrange()
