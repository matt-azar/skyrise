extends Prop
## Makes a tape while you wait: pick songs, watch it copy them, name it.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Records := preload("res://game/props/mall/west16/records.gd")


func _ready() -> void:
	var screen := MixScreen.new()
	screen.name = "Screen"
	screen.screen_size = Vector2(0.5, 0.38)
	screen.pixels = Vector2i(1000, 760)
	screen.view_distance = 0.34
	screen.position = Vector3(0, 1.36, 0.045)
	screen.rotation.x = -0.12
	add_child(screen)
	screen.speaker = loop("loop_mall_tape_whir", Vector3(0, 1.1, 0.1), -10.0, 8.0)
	for x: float in [-0.07, 0.07]:
		var reel := pivot(Vector3(x, 1.03, 0.062))
		for i: int in 3:
			box(Vector3(0.012, 0.06, 0.006), Vector3.ZERO, "#f2e2cc r0.4", reel).rotation.z = i * PI / 3.0
		Squash.parts(reel)
		screen.reels.append(reel)


static func tape(tracks: Array, title: String) -> Held:
	var item := Held.new(&"mixtape", "Mixtape", Vector3(0.11, 0.018, 0.07))
	item.data = {"tracks": tracks, "title": title}
	Blocks.add_mesh(item, "Case", Blocks.rounded_mesh(Vector3(0.11, 0.017, 0.07), 0.003, "#3a1434 r0.3"), Vector3(0, 0.009, 0))
	Blocks.add_mesh(item, "Label", Blocks.box_mesh(Vector3(0.096, 0.001, 0.034), "#f8f2dc r0.8"), Vector3(0, 0.018, -0.012))
	for x: float in [-0.022, 0.022]:
		Blocks.add_mesh(item, "Hub%d" % signf(x), Blocks.cylinder_mesh(Vector3(0.012, 0.001, 0.012), "#f2e2cc r0.5"), Vector3(x, 0.018, 0.017))
	var ink := Label3D.new()
	ink.text = title
	ink.font = Lettering.font("hand")
	ink.font_size = 48
	ink.outline_size = 0
	ink.pixel_size = minf(0.0004, 0.082 / maxf(ink.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x, 1.0))
	ink.modulate = Color("25356b")
	ink.position = Vector3(0, 0.0192, -0.012)
	ink.rotation.x = -PI / 2.0
	item.add_child(ink)
	item.pose = Transform3D(Basis.from_euler(Vector3(1.1, -0.15, 0)), Vector3(0.13, -0.11, -0.32))
	item.verb = "Read the card"
	item.on_use = func(by: Player) -> void:
		var names := PackedStringArray()
		for id: String in tracks:
			names.append(String(Records.STOCK[Records.index_of(id)].by))
		Captions.say(by, "'%s'. %s. It needs something to play it on." % [title, ", ".join(names)], 6.0)
	return item


class MixScreen extends ScreenStation:
	const BACK := Color("241022")
	const PINK := Color("ff8fc0")
	const CREAM := Color("f2e2cc")
	const TEAL := Color("1f8a86")
	const MOST := 5
	const TITLES: Array[String] = ["For the drive home", "Songs for nobody", "Play this one loud", "Sorry about Tuesday", "Do not tape over", "Side A is me", "In case of rain", "Second floor, going up"]

	var chosen: Array = []
	var reels: Array[Node3D] = []
	var speaker: AudioStreamPlayer3D
	var title := 0

	var _page: VBoxContainer
	var _copying := false

	func _init() -> void:
		super()
		prompt = "Make a mixtape"
		hint = "[Click]  Touch the screen      [Esc]  Step away"

	func _make_interface() -> Control:
		var back := ColorRect.new()
		back.color = BACK
		back.size = pixels
		_page = VBoxContainer.new()
		_page.position = Vector2(30, 22)
		_page.size = Vector2(pixels) - Vector2(60, 40)
		_page.add_theme_constant_override("separation", 10)
		back.add_child(_page)
		show_songs()
		return back

	func _process(delta: float) -> void:
		if _copying:
			for reel: Node3D in reels:
				reel.rotate_z(-delta * 16.0)

	func _finish() -> void:
		super()
		if not _copying:
			chosen.clear()
			show_songs()

	func show_songs() -> void:
		_clear("PICK YOUR SONGS", "Up to %d. Touch one twice to take it off." % MOST)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 10)
		_page.add_child(grid)
		for entry: Dictionary in Records.STOCK.slice(0, 10):
			var place := chosen.find(entry.id)
			_button(grid, ("%d.  " % (place + 1) if place >= 0 else "") + String(entry.by), TEAL if place >= 0 else Color("5a3454"), func() -> void: pick(entry.id), Vector2(464, 78), 36)
		_button(_page, "Make my tape" if not chosen.is_empty() else "Nothing picked yet", PINK if not chosen.is_empty() else Color("3a2438"), copy, Vector2(940, 92), 46)

	func pick(id: String) -> void:
		if id in chosen:
			chosen.erase(id)
		elif chosen.size() < MOST:
			chosen.append(id)
		show_songs()

	## Plays a scrap of each song much too fast, as these machines did.
	func copy() -> void:
		if chosen.is_empty() or _copying:
			return
		_copying = true
		Sounds.play(self, "mall_tape_clunk", Vector3(0, -0.3, 0), -4.0)
		for i: int in chosen.size():
			var entry := Records.STOCK[Records.index_of(chosen[i])]
			_clear("COPYING %d OF %d" % [i + 1, chosen.size()], "%s\n%s" % [entry.by, entry.title])
			speaker.stream = Sounds.stream("loop_mall_rec_" + String(chosen[i]))
			speaker.pitch_scale = 3.4
			speaker.play()
			await get_tree().create_timer(1.3, false).timeout
			if not is_inside_tree():
				return
		speaker.stop()
		Sounds.play(self, "mall_tape_clunk", Vector3(0, -0.3, 0), -4.0, 0.9)
		_copying = false
		title = randi() % TITLES.size()
		show_title()

	func show_title() -> void:
		_clear("WHAT IS IT CALLED?", "Nobody has to know.")
		_text("“%s”" % TITLES[title], "hand", 92, CREAM)
		var space := Control.new()
		space.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_page.add_child(space)
		_button(_page, "Something else", Color("5a3454"), func() -> void:
			title = (title + 1) % TITLES.size()
			show_title(), Vector2(940, 86), 40)
		_button(_page, "Take the tape", PINK, take, Vector2(940, 100), 48)

	func take() -> void:
		var by := player
		if by == null:
			return
		var made: Held = load("res://game/props/mall/west16/mixtape.gd").tape(chosen.duplicate(), TITLES[title])
		leave()
		Sounds.play(self, "mall_print_drop", Vector3(0, -0.4, 0), -6.0)
		Hands.of(by).take(made)

	func _clear(heading: String, below: String) -> void:
		for old: Node in _page.get_children():
			_page.remove_child(old)
			old.queue_free()
		_text(heading, "round", 56, PINK)
		_text(below, "sign_light", 34, CREAM)
		if viewport != null:
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if player != null else SubViewport.UPDATE_ONCE

	func _text(text: String, font: String, points: int, tint: Color) -> void:
		var label := Label.new()
		label.text = text
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Lettering.apply(label, font, points, tint)
		_page.add_child(label)

	func _button(parent: Control, text: String, tint: Color, action: Callable, shape: Vector2, points: int) -> void:
		var button := Button.new()
		button.text = text
		button.custom_minimum_size = shape
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", Lettering.font("sign"))
		button.add_theme_font_size_override("font_size", points)
		for state: Array in [["normal", 0.0], ["hover", 0.12], ["pressed", 0.25]]:
			var look := StyleBoxFlat.new()
			look.bg_color = tint.lightened(state[1])
			look.set_corner_radius_all(14)
			button.add_theme_stylebox_override(state[0], look)
		var ink := CREAM if tint.get_luminance() < 0.4 else BACK
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, ink)
		button.pressed.connect(func() -> void:
			Sounds.play(self, "click", Vector3.ZERO, -10.0)
			action.call())
		parent.add_child(button)
