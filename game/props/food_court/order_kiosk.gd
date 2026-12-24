extends Prop
## A touch screen that takes orders for every stall.


func _ready() -> void:
	var screen := KioskScreen.new()
	screen.name = "Screen"
	screen.screen_size = Vector2(0.44, 0.78)
	screen.pixels = Vector2i(720, 1276)
	screen.view_distance = 0.62
	screen.position = Vector3(0, 1.3, 0.075)
	add_child(screen)
	for side: float in [1.0, -1.0]:
		words("ORDER HERE", 0.075, Vector3(0, 1.88, 0.063 * side), Color("fff6e4"), "round").rotation.y = 0.0 if side > 0 else PI


class KioskScreen extends ScreenStation:
	const CREAM := Color("f6eedc")
	const DARK := Color("2a2230")
	const TEAL := Color("2f8f8a")

	var _page: VBoxContainer
	var _basket: Array[String] = []
	var _stall := ""

	func _init() -> void:
		super()
		prompt = "Order food"
		hint = "[Click]  Touch the screen      [Esc]  Step away"

	func _make_interface() -> Control:
		var back := ColorRect.new()
		back.color = CREAM
		back.size = pixels
		var margin := MarginContainer.new()
		margin.size = pixels
		for side: String in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 40)
		back.add_child(margin)
		_page = VBoxContainer.new()
		_page.add_theme_constant_override("separation", 18)
		margin.add_child(_page)
		_show_stalls()
		return back

	func _finish() -> void:
		_show_stalls()
		super()

	func _clear(title: String, below: String) -> void:
		for old: Node in _page.get_children():
			_page.remove_child(old)
			old.queue_free()
		_text(title, "round", 64, TEAL)
		_text(below, "sign_light", 34, DARK)

	func _show_stalls() -> void:
		_clear("Hungry?", "Touch a stall. Someone will be right with you.")
		for stall: Dictionary in FoodCourt.data().stalls:
			_button(String(stall.name), Color(String(stall.color)), func() -> void: _show_dishes(stall.id), 150)
		_foot()

	func _show_dishes(id: String) -> void:
		_stall = id
		var stall := FoodCourt.stall(id)
		_clear(String(stall.name).capitalize(), "Touch to add.")
		for dish: Dictionary in stall.dishes:
			var name_and_price := "%s    $%.2f\n%s" % [dish.name, dish.price, dish.note]
			_button(name_and_price, Color(String(stall.color)), func() -> void:
				_basket.append(dish.id)
				_show_dishes(id), 170, 36)
		_button("Back to all stalls", DARK.lightened(0.35), _show_stalls, 90, 34)
		_foot()

	func _foot() -> void:
		var space := Control.new()
		space.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_page.add_child(space)
		if _basket.is_empty():
			_text("Your tray is empty.", "sign_light", 32, DARK)
			return
		var total := 0.0
		var names := PackedStringArray()
		for id: String in _basket:
			total += float(FoodCourt.dish(id).price)
			names.append(String(FoodCourt.dish(id).name))
		_text("On your tray: " + ", ".join(names), "sign_light", 28, DARK)
		_button("Pay  $%.2f" % total, TEAL, _show_payment, 130)
		_button("Start over", DARK.lightened(0.35), func() -> void:
			_basket.clear()
			_show_stalls(), 80, 32)

	func _show_payment() -> void:
		_clear("How would you like to pay?", "Cards, cash and coins are not needed today.")
		_button("Use the house account", TEAL, _place_order, 170)
		_button("Put it on table 57", Color("8a4a70"), _place_order, 170)
		_button("Go back", DARK.lightened(0.35), _show_stalls, 90, 34)

	func _place_order() -> void:
		var number := FoodCourt.next_number()
		var waits := 6.0
		var stalls := PackedStringArray()
		for id: String in _basket:
			for shelf: Node in get_tree().get_nodes_in_group(FoodCourt.SHELVES):
				if shelf.call(&"sells", id):
					shelf.call(&"order", id, number, waits)
					waits += 3.0
					var where := String(FoodCourt.stall(shelf.get(&"stall")).name).capitalize()
					if where not in stalls:
						stalls.append(where)
		_basket.clear()
		get_tree().call_group(FoodCourt.BOARDS, &"take", number)
		Sounds.play(self, "printer", Vector3(0, -0.5, 0), -8.0)
		_clear("Number %d" % number, "Pick up at " + " and ".join(stalls) + ".\n\nWatch the board, or listen for your number.")
		_button("Thank you", TEAL, _show_stalls, 130)

	func _text(words: String, font: String, points: int, tint: Color) -> void:
		var label := Label.new()
		label.text = words
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Lettering.apply(label, font, points, tint)
		_page.add_child(label)

	func _button(words: String, tint: Color, action: Callable, tall: int, points := 46) -> void:
		var button := Button.new()
		button.text = words
		button.custom_minimum_size.y = tall
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", Lettering.font("sign"))
		button.add_theme_font_size_override("font_size", points)
		for state: Array in [["normal", 0.0], ["hover", 0.12], ["pressed", -0.15]]:
			var look := StyleBoxFlat.new()
			look.bg_color = tint.lightened(state[1]) if state[1] >= 0.0 else tint.darkened(-state[1])
			look.set_corner_radius_all(18)
			button.add_theme_stylebox_override(state[0], look)
		var ink := Color.WHITE if tint.get_luminance() < 0.35 else DARK
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, ink)
		button.pressed.connect(func() -> void:
			Sounds.play(self, "click", Vector3.ZERO, -10.0)
			action.call())
		_page.add_child(button)
