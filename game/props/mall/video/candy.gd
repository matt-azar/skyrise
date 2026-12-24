extends "res://game/props/mall/video/shop.gd"
## The candy by the register. Six kinds, none of them quite sure of themselves.

const KINDS: Array[Array] = [
	["NOUGAT, PERHAPS", "#b8583a", "ffe08a", "Nougat. Almost certainly."],
	["SOUR OPINIONS", "#5aa838", "f4ff7a", "You did not ask, but here it is: lime."],
	["GUMMY ATTORNEYS", "#5638a8", "ffd86a", "It objects."],
	["CORN SURPRISE", "#f0b040", "7a1420", "The surprise is that there is no corn."],
	["LATE FEES", "#3c1a1c", "ff8fc0", "Dark chocolate. It adds up."],
	["FIZZ BRICKS", "#1f8a86", "ffffff", "It is still going on in there."],
]


func _ready() -> void:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(768, 192)
	sheet.disable_3d = true
	sheet.msaa_2d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := Node2D.new()
	page.draw.connect(func() -> void:
		for i: int in KINDS.size():
			_front(page, Rect2(i * 128, 0, 128, 192), KINDS[i]))
	sheet.add_child(page)
	add_child(sheet)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = sheet.get_texture()
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ink.roughness = 0.35
	ink.emission_enabled = true
	ink.emission_texture = ink.albedo_texture
	ink.emission_energy_multiplier = 0.15
	var fronts := []
	var cases := []
	for i: int in KINDS.size():
		var column := i % 3
		var row := i / 3
		for copy: int in 2:
			for deep: int in 3:
				var at := Vector3((column - 1) * 0.27 + (copy - 0.5) * 0.115, 0.98 - row * 0.26, 0.1 - deep * 0.035)
				cases.append([Vector3(0.1, 0.15, 0.026), at, String(KINDS[i][1]) + " r0.4"])
				if deep == 0:
					fronts.append([Rect2(i / 6.0, 0, 1 / 6.0, 1), Vector2(0.1, 0.15), Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.0136))])
		handle("Take " + String(KINDS[i][0]).capitalize(), Vector3(0.25, 0.2, 0.1), Vector3((column - 1) * 0.27, 0.98 - row * 0.26, 0.1), func(player: Player) -> void:
			sound("mall_v_candy", Vector3(0, 0.9, 0.1), -8.0)
			Hands.of(player).take(_box_of(i, ink)))
	boxes(cases)
	part(cards(fronts, ink), Vector3.ZERO)


func _front(on: CanvasItem, a: Rect2, kind: Array) -> void:
	var paint := Color(String(kind[1]))
	var ink := Color(String(kind[2]))
	on.draw_rect(a, paint)
	for i: int in 9:
		on.draw_circle(a.position + Vector2(18 + (i * 47) % 100, 112 + (i * 31) % 70), 7.0 + i % 3 * 3, Color(ink, 0.75) if i % 2 else paint.lightened(0.35))
	on.draw_rect(Rect2(a.position + Vector2(0, 20), Vector2(128, 76)), paint.darkened(0.45))
	var bottom := Art.headline(on, kind[0], "round", Rect2(a.position + Vector2(8, 28), Vector2(112, 60)), ink, Color(0, 0, 0, 0), 2, 0.26)
	on.draw_rect(Rect2(a.position + Vector2(24, minf(bottom - a.position.y, 88)), Vector2(80, 3)), ink)


func _box_of(kind: int, ink: Material) -> Held:
	var held := Held.new(StringName("candy:%d" % kind), String(KINDS[kind][0]).capitalize(), Vector3(0.1, 0.026, 0.15))
	Blocks.add_mesh(held, "Box", Blocks.box_mesh(Vector3(0.1, 0.026, 0.15), String(KINDS[kind][1]) + " r0.4"), Vector3(0, 0.013, 0))
	Blocks.add_mesh(held, "Front", cards([[Rect2(kind / 6.0, 0, 1 / 6.0, 1), Vector2(0.1, 0.15), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0265, 0))]], ink), Vector3.ZERO)
	held.pose = Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 1.3), Vector3(0.17, -0.2, -0.42))
	held.data = {"left": 5}
	held.verb = "Eat one"
	held.on_use = func(player: Player) -> void:
		held.data.left -= 1
		if held.data.left < 0:
			Sounds.play(player.camera, "mall_v_candy", Vector3(0, -0.1, -0.3), -14.0, 0.7)
			return
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.2), -12.0, 1.1)
		if held.data.left == 4:
			Captions.say(player, KINDS[kind][3])
		elif held.data.left == 0:
			held.title = "Empty box"
			held.verb = ""
			Hands.of(player).describe()
	return held
