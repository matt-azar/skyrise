extends CasinoVowsProp
## The chapel's instant camera, on legs at the end of the aisle. It photographs what is in
## front of it and hands over the print in a paper frame. The best one goes on the wall.

const LENS := Vector3(0, 1.42, -0.24)

var is_busy := false

var _station: PropStation
var _flash: MeshInstance3D
var _black: ColorRect


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	for i: int in 3:
		var turn := TAU * i / 3.0 + 0.5
		tube([Vector3(0, 1.2, 0), Vector3(sin(turn) * 0.32, 0, cos(turn) * 0.32)], 0.014, "walnut", still)
	cylinder(0.05, 0.08, Vector3(0, 1.23, 0), BRASS, still)
	rounded(Vector3(0.24, 0.19, 0.16), 0.02, Vector3(0, 1.4, 0), "#ecdcb6 r0.4", still)
	rounded(Vector3(0.246, 0.05, 0.166), 0.01, Vector3(0, 1.34, 0), "#5a2a18 r0.6", still)
	for i: int in 3:
		box(Vector3(0.13 - i * 0.015, 0.13 - i * 0.015, 0.025), Vector3(0, 1.42, -0.09 - i * 0.028), INK, still)
	cylinder(0.042, 0.05, Vector3(0, 1.42, -0.185), "chrome", still).rotation.x = PI / 2.0
	cylinder(0.03, 0.052, Vector3(0, 1.42, -0.186), "#0a1420 r0.05", still).rotation.x = PI / 2.0
	tube([Vector3(0.12, 1.42, 0), Vector3(0.21, 1.46, 0), Vector3(0.21, 1.6, 0)], 0.009, "chrome", still)
	var dish := lathe([Vector2(0.015, 0), Vector2(0.09, 0.05), Vector2(0.094, 0.054), Vector2(0, 0.012)], Vector3(0.21, 1.62, 0.0), "#d9d2c0 r0.25 m0.3", still)
	dish.rotation.x = -PI / 2.0
	box(Vector3(0.05, 0.03, 0.01), Vector3(0, 1.45, 0.082), INK, still)
	merge_parts(still)
	Blocks.add_shape(self, "Legs", Vector3(0.3, 1.5, 0.3), Vector3(0, 0.75, 0))
	_flash = ball(0.03, Vector3(0.21, 1.62, -0.03), "#e8f0ff r0.2")
	_station = station("Take a photograph", "[Space]  Take the picture      [W] [S]  Closer, farther      [Esc]  Step back", Vector3(0.3, 0.3, 0.12), Vector3(0, 1.42, 0.18), LENS, LENS + Vector3(0, -0.075, -1))
	_station.field_of_view = 36.0
	_station.began.connect(func() -> void: hide())
	_station.finished.connect(func() -> void: show())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			shoot()
		else:
			var step := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
			_station.field_of_view = clampf(_station.field_of_view + step * 5.0, 21.0, 51.0))


func shoot() -> void:
	if is_busy:
		return
	is_busy = true
	var player := _station.player
	Captions.say(self, "", 0.1)
	var hidden: Array[CanvasLayer] = []
	for node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (node as CanvasLayer).visible:
			hidden.append(node as CanvasLayer)
			(node as CanvasLayer).hide()
	sound("camera_flash", LENS, -4.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var picture: Image
	if DisplayServer.get_name() != "headless":
		picture = get_viewport().get_texture().get_image()
	for layer: CanvasLayer in hidden:
		if is_instance_valid(layer):
			layer.show()
	picture = _develop(picture)
	var about := notes(self)
	var service := CasinoVowsService.of(self)
	var pair: Array[String] = ["The Groom", "The Bride"]
	if service != null:
		pair = service.couple()
	var words_ := "%s & %s" % [pair[0], pair[1]]
	about["photo"] = Marshalls.raw_to_base64(picture.save_jpg_to_buffer(0.82))
	about["photo_words"] = words_
	get_tree().call_group(CasinoVowsPhotos.GROUP, &"show_newest")
	fact("casino_vows_photo")
	await get_tree().create_timer(0.7, false).timeout
	sound("printer", LENS, -10.0)
	if player != null and _station.player == player:
		await get_tree().create_timer(0.8, false).timeout
		if _station.player == player:
			_station.leave()
		Hands.of(player).take(photograph(picture, words_))
		Captions.say(self, "A copy of the photograph is on the wall in the passage.", 4.5)
	is_busy = false


## The middle of the view, square, a little warm and faded.
func _develop(view: Image) -> Image:
	var side := CasinoVowsPhotos.PIXELS
	if view == null or view.is_empty():
		view = Image.create_empty(side, side, false, Image.FORMAT_RGB8)
		view.fill(Color("d98a70"))
		return view
	var edge := mini(view.get_width(), view.get_height())
	var cut := view.get_region(Rect2i((view.get_width() - edge) / 2, (view.get_height() - edge) / 2, edge, edge))
	cut.convert(Image.FORMAT_RGB8)
	cut.resize(side, side, Image.INTERPOLATE_LANCZOS)
	cut.adjust_bcs(1.18, 0.92, 0.86)
	var warm := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	warm.fill(Color(1.0, 0.72, 0.42, 0.13))
	cut.convert(Image.FORMAT_RGBA8)
	cut.blend_rect(warm, Rect2i(0, 0, side, side), Vector2i.ZERO)
	cut.convert(Image.FORMAT_RGB8)
	return cut


static func photograph(picture: Image, line: String) -> Held:
	var held := Held.new(&"casino_vows_photo", "Wedding photograph", Vector3(0.16, 0.006, 0.19))
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(0.16, 0.19, 0.003), "#f1ebdd r0.6")
	held.add_child(card)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	quad.material = CasinoVowsPhotos.paper(picture)
	var print_ := MeshInstance3D.new()
	print_.mesh = quad
	print_.position = Vector3(0, 0.014, 0.002)
	held.add_child(print_)
	for row: Array in [[line, 0.011, -0.063, "hand"], ["CHAPEL OF THE ELEVEN MINUTES", 0.0062, -0.082, "sign"]]:
		var label := Label3D.new()
		label.text = row[0]
		label.font = Lettering.font(row[3])
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = float(row[1]) / 64.0
		label.modulate = Color("7a2a22")
		label.position = Vector3(0, row[2], 0.0025)
		held.add_child(label)
		var wide := label.get_aabb().size.x
		if wide > 0.145:
			label.pixel_size *= 0.145 / wide
	var low := Transform3D(Basis.from_euler(Vector3(-0.35, -0.2, 0.05)), Vector3(0.17, -0.15, -0.4))
	var near := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.24))
	held.pose = low
	held.verb = "Look"
	held.on_use = func(player: Player) -> void:
		held.pose = near if held.pose == low else low
		held.basis = held.pose.basis
		held.verb = "Look" if held.pose == low else "Lower"
		Hands.of(player).describe()
	return held
