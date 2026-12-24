class_name PromenadeVendor
extends Prop
## A brass machine that looks as if it sells cigarettes, and sells candy. Pull a
## knob and a pack drops. The last column is for regulars.

const PACK := Vector3(0.062, 0.096, 0.024)
const PITCH := 0.134
const PIECES := 5
const SWEETS: Array[Dictionary] = [
	{"id": "long_goodbyes", "name": "Long Goodbyes", "kind": "CHOCOLATE STICKS", "paint": "#4d1420", "ink": Color(0.95, 0.8, 0.5), "font": "script", "taste": "Dark chocolate. It takes its time."},
	{"id": "embers", "name": "Embers", "kind": "CINNAMON DROPS", "paint": "#c8451c", "ink": Color(1.0, 0.92, 0.72), "font": "deco", "taste": "Cinnamon. It glows a little in the dark."},
	{"id": "second_acts", "name": "Second Acts", "kind": "SALT CARAMELS", "paint": "#c9973f", "ink": Color(0.22, 0.07, 0.04), "font": "serif_bold", "taste": "Salt first. Then the caramel comes in."},
	{"id": "foxfire", "name": "Foxfire", "kind": "LIME PASTILLES", "paint": "#2f5a3c", "ink": Color(0.93, 0.95, 0.72), "font": "round", "taste": "Lime, and a cold wind."},
	{"id": "curtain_calls", "name": "Curtain Calls", "kind": "VIOLET CREAMS", "paint": "#3b2a55", "ink": Color(0.93, 0.85, 0.96), "font": "deco", "taste": "Violets. Somebody claps, a long way off."},
	{"id": "usual", "name": "The Usual", "kind": "", "paint": "#e6dcc2", "ink": Color(0.35, 0.3, 0.26), "font": "typed", "taste": "You don't remember having a usual. It is, though."},
]

var _waiting := -1 # The pack in the tray.
var _pack: Node3D
var _tray: Interactable
var _knobs: Array[Interactable] = []


func _ready() -> void:
	words("CANDY", 0.098, Vector3(0, 1.4, 0.1712), Color(0.33, 0.04, 0.05), "deco")
	words("PULL ONCE", 0.02, Vector3(0, 0.742, 0.1612), Color(0.93, 0.76, 0.46), "deco").visibility_range_end = 5.0
	for i: int in SWEETS.size():
		var x := (i - 2.5) * PITCH
		var shown := pack_model(i, 7.0)
		shown.position = Vector3(x, 1.02, 0.192)
		shown.scale = Vector3.ONE * 1.45
		add_child(shown)
		var knob := pivot(Vector3(x, 0.865, 0.176))
		lathe([Vector2(0.024, 0), Vector2(0.024, 0.004), Vector2(0.009, 0.007), Vector2(0.008, 0.028), Vector2(0.023, 0.036), Vector2(0.024, 0.046), Vector2(0.016, 0.052), Vector2(0, 0.053)], Vector3.ZERO, "chrome", knob).rotation.x = PI / 2.0
		_knobs.append(handle(String(SWEETS[i].name), Vector3(PITCH * 0.95, 0.42, 0.09), Vector3(x, 1.04, 0.2), func(_by: Player) -> void: pull(i, knob)))
	_tray = handle("Take the candy", Vector3(0.44, 0.2, 0.14), Vector3(0, 0.5, 0.2), func(player: Player) -> void:
		var took := _waiting
		_empty_tray()
		Hands.of(player).take(candy(took)))
	_tray.enabled = false
	lamp(Vector3(0, 1.2, 0.5), Color(1.0, 0.82, 0.55), 0.4, 1.7)
	Blocks.light_from_probes(self)


func pull(i: int, knob: Node3D = null) -> void:
	if knob != null:
		var tug := create_tween()
		tug.tween_property(knob, "position:z", 0.236, 0.14).set_trans(Tween.TRANS_QUAD)
		tug.tween_property(knob, "position:z", 0.176, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound("breaker", Vector3((i - 2.5) * PITCH, 0.86, 0.2), -13.0, 1.5)
	if _waiting >= 0:
		Captions.say(self, "There is one in the tray already.")
		return
	_waiting = i
	_pack = pack_model(i)
	_pack.position = Vector3(0, 0.62, 0.2)
	_pack.rotation = Vector3(-PI / 2.0 + 0.2, 0.0, 0.3)
	_pack.hide()
	add_child(_pack)
	Blocks.light_from_probes(_pack)
	var drop := create_tween()
	drop.tween_interval(0.35)
	drop.tween_callback(func() -> void:
		_pack.show()
		sound("film_can", Vector3(0, 0.48, 0.2), -14.0, 1.6))
	drop.tween_property(_pack, "position:y", 0.468, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.tween_callback(func() -> void: _tray.enabled = true)


func _empty_tray() -> void:
	_waiting = -1
	_tray.enabled = false
	_pack.queue_free()
	sound("crunch", Vector3(0, 0.5, 0.2), -20.0, 1.7)


## A pack standing up, facing +z.
static func pack_model(i: int, reach := 0.0) -> Node3D:
	var about := SWEETS[i]
	var root := Node3D.new()
	var ink := "#%s r0.5" % (about.ink as Color).to_html(false)
	Blocks.add_mesh(root, "Pack", Blocks.box_mesh(PACK, String(about.paint) + " r0.4"), Vector3.UP * PACK.y / 2.0)
	Blocks.add_mesh(root, "Foil", Blocks.box_mesh(Vector3(PACK.x * 0.98, 0.006, PACK.z * 0.96), "chrome"), Vector3.UP * (PACK.y + 0.002))
	if not String(about.kind).is_empty():
		for y: float in [0.008, 0.086]:
			Blocks.add_mesh(root, "Line", Blocks.box_mesh(Vector3(PACK.x - 0.006, 0.0018, 0.0006), ink), Vector3(0, y, PACK.z / 2.0))
		for line: int in 5: # Rays.
			var ray := Blocks.add_mesh(root, "Ray", Blocks.box_mesh(Vector3(0.0016, 0.018, 0.0005), ink), Vector3((line - 2) * 0.0085, 0.069 - absi(line - 2) * 0.002, PACK.z / 2.0))
			ray.rotation.z = -(line - 2) * 0.35
	ManagerParts.merge(root)
	for text: Array in [[String(about.name).replace(" ", "\n") if about.kind != "" else "the usual", (0.0112 if about.font == "script" else 0.0125) if about.kind != "" else 0.009, 0.041], [about.kind, 0.0048, 0.015]]:
		var label := Label3D.new()
		label.text = text[0]
		label.font = Lettering.font(about.font if text[1] > 0.005 else "sign")
		label.font_size = 64
		label.line_spacing = -14
		label.pixel_size = float(text[1]) / 64.0
		label.modulate = about.ink
		label.outline_size = 0
		label.shaded = true
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.position = Vector3(0, text[2], PACK.z / 2.0 + 0.0006)
		root.add_child(label)
	if reach > 0.0:
		for node: Node in root.get_children():
			(node as GeometryInstance3D).visibility_range_end = reach
	return root


static func candy(i: int) -> Held:
	var item := Held.new(StringName("candy:" + String(SWEETS[i].id)), SWEETS[i].name, PACK)
	item.verb = "Eat one"
	item.mass = 0.05
	item.data = {"left": PIECES}
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-16), deg_to_rad(-18), deg_to_rad(5))), Vector3(0.15, -0.18, -0.33))
	item.add_child(pack_model(i))
	item.on_use = func(player: Player) -> void:
		if item.data.left == PIECES:
			Captions.say(player, SWEETS[i].taste)
		item.data.left -= 1
		Sounds.play(item, "crunch", Vector3.ZERO, -13.0, randf_range(1.2, 1.4))
		if item.data.left == 0:
			item.id = &"empty:box"
			item.title = "Empty candy pack"
			item.verb = ""
			item.on_use = Callable()
		Hands.of(player).describe()
	return item
