extends Prop
## A boombox on its shelf. Tune it, put a tape in it, or carry it off playing.

const Works := preload("res://game/props/mall/west16/boombox_player.gd")
const AT := Vector3(0, 0.0, 0)

var works: Works

var _body: Node3D
var _station: PropStation
var _carry: Interactable
var _tape: Interactable
var _words: Label3D
var _needle: MeshInstance3D
var _check := 0.0


func _ready() -> void:
	works = Works.new()
	works.position = Vector3(0, 0.15, 0.05)
	add_child(works)
	_body = _model(self)
	_needle = box(Vector3(0.003, 0.012, 0.002), Vector3(0, 0.252, 0.0745), "#ff5040 g1.5", _body)
	_words = words("", 0.02, Vector3(0, 0.27, 0.0745), Color("ffb040"), "terminal", _body)
	for mhz: int in range(88, 109, 5): # Where the needle will be.
		words(str(mhz), 0.013, Vector3((mhz - 98.0) * 0.011, 0.237, 0.0745), Color("c8b890"), "sign_light", _body)
	words("ORBEX  BLOCK PARTY", 0.013, Vector3(0, 0.2, 0.0715), Color("3a3c44"), "bold", _body)
	_station = station("Tune the radio", "[A] [D]  Tune      [Space]  Radio, tape or off      [Esc]  Leave", Vector3(0.5, 0.16, 0.06), Vector3(0, 0.23, 0.09), Vector3(0, 0.36, 0.52), Vector3(0, 0.17, 0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			sound("mall_tape_clunk", Vector3(0, 0.1, 0.1), -8.0)
			var next := (works.mode + 1) % 3
			if next == Works.Mode.TAPE and works.tape.is_empty():
				Captions.say(self, "No tape in it.")
			works.switch_to(next as Works.Mode))
	_station.began.connect(func() -> void:
		if works.mode == Works.Mode.OFF:
			works.switch_to(Works.Mode.RADIO))
	_tape = handle("Look in the tape deck", Vector3(0.17, 0.12, 0.06), Vector3(0, 0.085, 0.09), _on_tape)
	_carry = handle("Take it with you", Vector3(0.56, 0.1, 0.16), Vector3(0, 0.375, 0), _on_carry)


func _on_tape(player: Player) -> void:
	if works == null:
		return
	if Hands.has(self, "mixtape"):
		var item := Hands.carried(self)
		works.tape = item.data.tracks
		works.tape_name = item.data.title
		Hands.of(player).discard()
		sound("mall_tape_clunk", Vector3(0, 0.1, 0.1), -4.0)
		works.switch_to(Works.Mode.TAPE)
		Captions.say(self, "'%s'." % works.tape_name)
	elif works.tape.is_empty():
		sound("mall_tape_clunk", Vector3(0, 0.1, 0.1), -8.0, 1.2)
		Captions.say(self, "Empty. They make tapes next door.")
	else:
		var tape: Held = load("res://game/props/mall/west16/mixtape.gd").tape(works.tape, works.tape_name)
		works.tape = []
		works.switch_to(Works.Mode.OFF)
		sound("mall_tape_clunk", Vector3(0, 0.1, 0.1), -4.0, 0.9)
		Hands.of(player).take(tape)


func _on_carry(player: Player) -> void:
	if works != null:
		_body.hide()
		remove_child(works)
		var item := _held(works)
		works = null
		Hands.of(player).take(item)
	elif Hands.has(self, "boombox"):
		var item := Hands.of(player).give()
		works = item.get_node(^"Works") as Works
		item.remove_child(works)
		add_child(works)
		works.position = Vector3(0, 0.15, 0.05)
		item.queue_free()
		_body.show()
		sound("mall_tape_clunk", Vector3(0, 0, 0), -10.0, 0.7)
	_show()


func _process(delta: float) -> void:
	if _station.in_use() and works != null:
		if absf(_station.stick().x) > 0.1:
			works.tune(_station.stick().x * delta * 2.2)
		_show()
	_check -= delta
	if _check <= 0.0:
		_check = 0.3
		_show()


func _show() -> void:
	var here := works != null
	_station.enabled = here
	_tape.enabled = here
	var carrying := Hands.has(self, "boombox")
	_carry.enabled = here or carrying
	_carry.prompt = "Take it with you" if here else "Put the boombox back"
	if here:
		_tape.prompt = "Put the tape in" if Hands.has(self, "mixtape") else ("Take the tape out" if not works.tape.is_empty() else "Look in the tape deck")
		_words.text = works.title()
		_needle.position.x = (works.frequency - 98.0) * 0.011


static func _held(works_now: Works) -> Held:
	var item := Held.new(&"boombox", "Boombox", Vector3(0.56, 0.32, 0.15))
	load("res://game/props/mall/west16/boombox.gd").shell(item)
	works_now.name = "Works"
	item.add_child(works_now)
	works_now.position = Vector3(0, 0.15, 0)
	item.mass = 2.0
	item.pose = Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.34, -0.5, -0.62))
	item.verb = "Radio, tape or off"
	item.on_use = func(by: Player) -> void:
		Sounds.play(by, "mall_tape_clunk", Vector3(0, 1.2, 0), -12.0)
		if works_now.mode == Works.Mode.RADIO: # Go up the dial before giving up.
			for entry: Array in Works.STATIONS:
				if float(entry[0]) > works_now.frequency + 0.1:
					works_now.frequency = entry[0]
					Captions.say(by, works_now.title(), 2.0)
					return
			works_now.frequency = Works.STATIONS[0][0]
			works_now.switch_to(Works.Mode.TAPE)
		elif works_now.mode == Works.Mode.TAPE:
			works_now.switch_to(Works.Mode.OFF)
		else:
			works_now.switch_to(Works.Mode.RADIO)
		Captions.say(by, works_now.title(), 2.0)
	return item


func _model(parent: Node3D) -> Node3D:
	var holder := pivot(Vector3.ZERO, parent)
	shell(holder)
	return holder


## The still parts, as one mesh.
static func shell(parent: Node3D) -> void:
	var tools: Dictionary[String, SurfaceTool] = {}
	var add := func(mesh: Mesh, id: String, place: Transform3D) -> void:
		if not tools.has(id):
			tools[id] = SurfaceTool.new()
			tools[id].begin(Mesh.PRIMITIVE_TRIANGLES)
		var arrays := mesh.surface_get_arrays(0)
		var plain := ArrayMesh.new()
		arrays[Mesh.ARRAY_TANGENT] = null
		arrays[Mesh.ARRAY_TEX_UV] = null
		arrays[Mesh.ARRAY_TEX_UV2] = null
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[id].append_from(Shapes.loose(plain), 0, place)
	var silver := "#c8ccd2 r0.35 m0.6"
	var dark := "#1d1f24 r0.4"
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	add.call(Blocks.rounded_mesh(Vector3(0.56, 0.29, 0.14), 0.012, silver), silver, Transform3D(Basis.IDENTITY, Vector3(0, 0.145, 0)))
	for x: float in [-0.185, 0.185]:
		add.call(Blocks.cylinder_mesh(Vector3(0.17, 0.01, 0.17), dark), dark, Transform3D(lying, Vector3(x, 0.105, 0.071)))
		add.call(Shapes.lathe(PackedVector2Array([Vector2(0.088, 0), Vector2(0.088, 0.01), Vector2(0.075, 0)]), Blocks.material(silver)), silver, Transform3D(lying, Vector3(x, 0.105, 0.072)))
		add.call(Blocks.cylinder_mesh(Vector3(0.055, 0.02, 0.055), silver), silver, Transform3D(lying, Vector3(x, 0.105, 0.071)))
		add.call(Blocks.box_mesh(Vector3(0.014, 0.08, 0.02), dark), dark, Transform3D(Basis.IDENTITY, Vector3(signf(x) * 0.25, 0.32, 0)))
	add.call(Blocks.box_mesh(Vector3(0.52, 0.02, 0.026), dark), dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.365, 0)))
	add.call(Blocks.box_mesh(Vector3(0.155, 0.1, 0.008), dark), dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0.07)))
	add.call(Blocks.box_mesh(Vector3(0.26, 0.055, 0.004), "#2a2014 r0.3"), "#2a2014 r0.3", Transform3D(Basis.IDENTITY, Vector3(0, 0.257, 0.0715)))
	for i: int in 6:
		add.call(Blocks.box_mesh(Vector3(0.022, 0.016, 0.016), dark), dark, Transform3D(Basis.IDENTITY, Vector3((i - 2.5) * 0.026, 0.165, 0.072)))
	for i: int in 5:
		add.call(Blocks.box_mesh(Vector3(0.012, 0.03, 0.01), "#d86c9c r0.4"), "#d86c9c r0.4", Transform3D(Basis.IDENTITY, Vector3(0.15 + i * 0.022, 0.255, 0.073)))
	add.call(Blocks.cylinder_mesh(Vector3(0.034, 0.02, 0.034), dark), dark, Transform3D(lying, Vector3(-0.2, 0.255, 0.075)))
	var whole := ArrayMesh.new()
	for id: String in tools:
		tools[id].set_material(Blocks.material(id))
		tools[id].commit(whole)
	var node := MeshInstance3D.new()
	node.name = "Shell"
	node.mesh = whole
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
