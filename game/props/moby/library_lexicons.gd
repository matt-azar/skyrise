class_name MobyLibraryLexicons
extends Prop
## The usher's thirteen lexicons, one for each tongue that has a word for the
## whale, and the handkerchief he dusted them with.

const SHELVES := preload("res://game/props/penthouse/library_shelves.gd")
const FLAGS := "res://art/textures/moby_library/flags.jpg"
const CLOTH := &"flag_handkerchief"
const FLOOR := 1.2
const HOOK := Vector3(1.12, 1.42, 0.1)
const CLOTHS: Array[String] = ["#5a2a1f", "#34453f", "#6b4a2a", "#26323c", "#7a5a2a"]

var dusted: Array[int] = []

var _dust: Array[MeshInstance3D] = []
var _books: Array[Node3D] = []
var _hung: MeshInstance3D
var _hook: Interactable
var _list: Array


func _ready() -> void:
	remember()
	_list = MobyLibraryShapes.words().lexicons
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	var x := -1.1
	for i: int in _list.size():
		var size := Vector3(dice.randf_range(0.115, 0.15), dice.randf_range(0.27, 0.36), 0.2)
		x += size.x / 2.0
		var book: Node3D = SHELVES.single(self, tongue(i), CLOTHS[i % CLOTHS.size()], size, Vector3(x, FLOOR, 0.1), 0.032)
		_books.append(book)
		var film := MeshInstance3D.new() # Dust lies on the top and down the back.
		film.mesh = Ironwork.join([
			[Ironwork.box(Vector3(size.x * 0.99, 0.004, 0.19), 0.0, "#8f8674 r1"), Vector3(0, size.y + 0.002, -0.095)],
			[Ironwork.box(Vector3(size.x * 0.93, size.y * 0.99, 0.0015), 0.0, "#8f8674 r1 a0.28"), Vector3(0, size.y / 2.0, 0.0022)],
		])
		film.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		book.add_child(film)
		_dust.append(film)
		handle("Dust the lexicon", Vector3(size.x * 0.98, size.y, 0.06), Vector3(0, size.y / 2.0, 0.02), func(player: Player) -> void: _touch(i, player), book)
		x += size.x / 2.0 + 0.012
	_hung = part(_cloth(0.34, 0.03), HOOK - Vector3(0, 0.02, 0))
	_hook = handle("Take the handkerchief", Vector3(0.26, 0.42, 0.14), HOOK - Vector3(0, 0.15, 0), _take)


static func tongue(i: int) -> String:
	return String(MobyLibraryShapes.words().lexicons[i][1]).replace("_", "").trim_suffix(".")


static func word(i: int) -> String:
	return String(MobyLibraryShapes.words().lexicons[i][0]).replace("_", "").strip_edges().trim_suffix(",")


func capture() -> Variant:
	return dusted


func restore(state: Variant) -> void:
	dusted.clear()
	for i: Variant in state as Array:
		dusted.append(int(i))
	if dusted.size() == _list.size(): # It settles again, given time.
		dusted.clear()
	for i: int in _dust.size():
		_dust[i].visible = i not in dusted


func _take(player: Player) -> void:
	if not _hung.visible:
		if Hands.has(self, CLOTH):
			Hands.of(player).discard()
		_hung.show()
		_hook.prompt = "Take the handkerchief"
		sound("moby_library_dust", HOOK, -14.0, 1.2)
		return
	var held := Held.new(CLOTH, "Handkerchief", Vector3(0.24, 0.02, 0.24))
	held.verb = "Look at the flags"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.35, 0.1)), Vector3(0.24, -0.2, -0.55))
	held.on_use = func(_by: Player) -> void: Captions.say(held, "“… mockingly embellished with all the gay flags of all the known nations of the world.”")
	var cloth := MeshInstance3D.new()
	cloth.mesh = _cloth(0.3, 0.02)
	held.add_child(cloth)
	Hands.of(player).take(held)
	_hung.hide()
	_hook.prompt = "Hang up the handkerchief"
	sound("moby_library_dust", HOOK, -12.0, 1.1)


func _touch(i: int, _player: Player) -> void:
	var book := _books[i]
	var said := "%s. %s." % [word(i), tongue(i)]
	if i in dusted:
		sound("moby_library_shelve", book.position, -12.0, 1.1)
		Captions.say(self, said)
		return
	if not Hands.has(self, CLOTH):
		Captions.say(self, "The lexicon is too dusty to read. There is a handkerchief on the hook.")
		return
	dusted.append(i)
	sound("moby_library_dust", book.position, -6.0, randf_range(0.93, 1.07))
	_dust[i].hide()
	var puff := Ironwork.puffs(self, book.position + Vector3(0, 0.3, 0.05), 10, 1.4, 0.09, Color(0.66, 0.62, 0.53, 0.35))
	puff.one_shot = true
	puff.restart()
	puff.finished.connect(puff.queue_free)
	Captions.say(self, said)
	if dusted.size() == _list.size():
		get_tree().create_timer(2.6).timeout.connect(func() -> void:
			if is_inside_tree():
				Captions.say(self, "“%s”" % MobyLibraryShapes.words().usher, 6.0))


## A handkerchief held up by its middle, in folds.
static func _cloth(tall: float, deep: float) -> ArrayMesh:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FLAGS) as Texture2D
	paint.roughness = 0.95
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	tool.set_smooth_group(0)
	const N := 16
	for i: int in N:
		for j: int in 6:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var u := float(i + step.x) / N
				var v := float(j + step.y) / 6.0
				var spread := tall * lerpf(0.1, 0.42, sqrt(v))
				tool.set_uv(Vector2(u, v * 0.8))
				tool.add_vertex(Vector3((u - 0.5) * 2.0 * spread, -v * tall * (1.0 - 0.16 * absf(sin(u * 9.0))), sin(u * 22.0) * deep * sqrt(v)))
	tool.generate_normals()
	return tool.commit()
