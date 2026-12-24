extends Prop
## "Today's pie", with a card that can be changed. Ivy's favorite comes back by itself.

const PIES: Array[String] = ["cherry_pie", "apple_pie", "lemon_pie"]

var today := 0

var _card: Label3D


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.cylinder(0.25, 0.02, Vector3(0, 0, 0.01), "#f1e7d0 r0.4", Vector3(90, 0, 0), 36)
	made.lathe([Vector2(0.245, 0), Vector2(0.268, 0.006), Vector2(0.27, 0.024), Vector2(0.25, 0.03), Vector2(0.236, 0.02)], Vector3.ZERO, "#c3c8cb r0.28 m0.9", Vector3(90, 0, 0), 36)
	made.text("Today's Pie", 0.09, Vector3(0, 0.1, 0.022), "#c4202b r0.4", "script")
	made.rounded(Vector3(0.4, 0.1, 0.01), 0.004, Vector3(0, -0.03, 0.026), "#2f9f98 r0.4")
	part(made.build(), Vector3.ZERO)
	_card = words("", 0.062, Vector3(0, -0.03, 0.033), Color("f4f1e8"), "bold")
	words("25¢ a slice", 0.05, Vector3(0, -0.13, 0.022), Color("17191d"), "sign")
	handle("Change today's pie", Vector3(0.48, 0.48, 0.05), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		today = (today + 1) % PIES.size()
		sound("tile", Vector3(0, 0, 0.05), -10.0, 0.9)
		_show()
		if today == 1:
			Diner.when_unseen(self, Vector3(0, 0, 0.05), func() -> void:
				today = 0
				_show()))
	_show()


func _show() -> void:
	var title := String(Diner.item(PIES[today]).get("title", "Cherry pie")).trim_suffix(" pie").to_upper()
	_card.text = title
	_card.scale.x = minf(1.0, 0.36 / (Lettering.font("bold").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * _card.pixel_size))


func capture() -> Variant:
	return today


func restore(state: Variant) -> void:
	today = posmod(int(state), PIES.size())
	_show()
