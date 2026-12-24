class_name DinerJukeBins
extends Prop
## The record counter: 45s in picture sleeves to flick through. Take one and try it on the portable player.

const HINT := "[A] [D]  Look through      [Space]  Take it      [Q]  Hear it on the Stardial"
const SOUND := DinerJukeRecords.SOUND
const SLEEVE := 0.178
const COLUMNS := 5
## Which records are at the front of each bin, by slot. The rest of the pile is more of the same.
const BINS: Array[Array] = [[0, 2, 3, 8], [1, 5, 9], [4, 6, 7]]
const SIGNS: Array[String] = ["JUMP", "SWAY", "NEW IN"]
const BLURBS: Array[String] = ["The Tailfins. Both sides are fast.", "Five voices and one bass. Bring a sweater.", "Dutch never plays it the same way twice.", "Lester's tenor. Eat first.",
	"Hips required.", "Ivy has bought this one three times.", "Pressed this week. Still warm.", "All guitar. No beach within a hundred miles.", "For parades, and for sweeping up.", "The stroll on one side, the hand jive on the other."]

var place := 0
var _order: Array[int] = []
var _fronts: Array[Node3D] = []
var _paint: StandardMaterial3D
var _station: PropStation
var _box: DinerJukeBox
var _title: Label3D


func _ready() -> void:
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load("res://art/textures/diner_juke/sleeves.webp")
	_paint.roughness = 0.55
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for bin: int in 3:
		var x := -0.84 + 0.42 * bin
		var pile := SurfaceTool.new()
		pile.begin(Mesh.PRIMITIVE_TRIANGLES)
		pile.set_material(_paint)
		var slots: Array = BINS[bin]
		for i: int in 11: # Two stacks side by side, leaning back
			for side: int in 2:
				_sleeve_into(pile, int(slots[(i * 2 + side + 1) % slots.size()]), Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(x + (side - 0.5) * 0.19, 0.985 - 0.004 * (i % 3), -0.1 + i * 0.0135)))
		part(pile.commit(), Vector3.ZERO)
		for slot: int in slots:
			var front := pivot(Vector3.ZERO)
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(_paint)
			_sleeve_into(tool, slot, Transform3D.IDENTITY)
			part(tool.commit(), Vector3.ZERO, front)
			_order.append(slot)
			_fronts.append(front)
	var signs := BowlingAssembly.new()
	for bin: int in 3:
		var at := Vector3(-0.84 + 0.42 * bin, 1.13, -0.162)
		signs.rounded(Vector3(0.22, 0.07, 0.006), 0.002, at, ["#c4202b r0.5", "#28406e r0.5", "#2aa39b r0.5"][bin])
		signs.text(SIGNS[bin], 0.045, at + Vector3(0, 0, 0.0035), "#f6ecd2 r0.7", "sign")
		for side: float in [-0.09, 0.09]:
			signs.box(Vector3(0.006, 0.12, 0.004), at + Vector3(side, -0.07, -0.004), "chrome")
	part(signs.build(), Vector3.ZERO)
	_title = words("", 0.02, Vector3(0, 0, 0), Color("fff3d6"), "sign")
	_title.outline_size = 14
	_title.outline_modulate = Color("231f20")
	_title.shaded = false
	_station = station("Look through the records", HINT, Vector3(1.28, 0.4, 0.5), Vector3(-0.42, 1.03, 0.05), Vector3(-0.42, 1.5, 0.7), Vector3(-0.42, 0.98, 0.0))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(_show)
	FloorManager.when_complete(func() -> void: _box = DinerJukeBox.of(self))
	_show()


func slot_now() -> int:
	return _order[place]


## A 45 to carry, in its sleeve.
func make_record(slot: int) -> Held:
	var held := Held.new(StringName("juke_record:%d" % slot), "“%s”" % DinerJukeRecords.title(slot * 2), Vector3(SLEEVE, SLEEVE, 0.02))
	held.data = {"slot": slot}
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.25, 0.2, 0.05)), Vector3(0.21, -0.33, -0.5))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paint)
	_sleeve_into(tool, slot, Transform3D(Basis.IDENTITY, Vector3(0, SLEEVE / 2.0, 0)))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	held.add_child(node)
	return held


func _show() -> void:
	var looking := _station != null and _station.in_use()
	var n := 0
	for bin: int in 3:
		var slots: Array = BINS[bin]
		for i: int in slots.size():
			var up := looking and n == place
			var x := -0.84 + 0.42 * bin + ((i % 2) - 0.5) * 0.19
			var lean := -0.22 if not up else -0.42
			var at := Vector3(x, 0.99, 0.055 + i / 2 * 0.045)
			if up:
				at += Vector3(0, 0.085, 0.04)
				_title.position = Vector3(-0.42, 0.872, 0.27)
				_title.rotation.x = -0.55
			var tween := create_tween().set_parallel()
			tween.tween_property(_fronts[n], ^"position", at, 0.14)
			tween.tween_property(_fronts[n], ^"rotation:x", lean, 0.14)
			n += 1
	_title.visible = looking
	if looking:
		var slot := slot_now()
		_title.text = "%s  /  %s\n%s" % [DinerJukeRecords.title(slot * 2), DinerJukeRecords.title(slot * 2 + 1), BLURBS[slot]]


func _on_pressed(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"back") or _wheel(event, MOUSE_BUTTON_WHEEL_DOWN):
		step = -1
	elif event.is_action_pressed(&"right") or event.is_action_pressed(&"forward") or _wheel(event, MOUSE_BUTTON_WHEEL_UP):
		step = 1
	elif event.is_action_pressed(&"fire"):
		var player := _station.player
		_station.leave()
		sound(SOUND + "flip", Vector3(0, 1.0, 0.1), -8.0)
		Hands.of(player).take(make_record(slot_now()))
		return
	elif event.is_action_pressed(&"extra") and _box != null:
		_box.select(slot_now() * 2)
	if step != 0:
		place = posmod(place + step, _order.size())
		sound(SOUND + "flip", Vector3(-0.42, 1.0, 0.1), -8.0, randf_range(0.9, 1.1))
		_show()


func _wheel(event: InputEvent, button: MouseButton) -> bool:
	return event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == button


## Front and back of one sleeve, around the middle of `where`.
func _sleeve_into(tool: SurfaceTool, slot: int, where: Transform3D) -> void:
	for face: float in [1.0, -1.0]:
		tool.set_normal(where.basis * Vector3(0, 0, face))
		var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
		for corner: Vector2 in corners:
			tool.set_uv(Vector2((slot % COLUMNS + lerpf(0.004, 0.996, corner.x)) / COLUMNS, (slot / COLUMNS + lerpf(0.004, 0.996, corner.y)) / 2.0))
			tool.add_vertex(where * Vector3((corner.x - 0.5) * SLEEVE * face, (0.5 - corner.y) * SLEEVE, 0.0012 * face))
