extends Prop
## Where guests of the Palm Court wait to be seated. The book is open at
## tonight. Its lamp has a switch.

var lit := true

var _light: OmniLight3D
var _shade: StandardMaterial3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var top := pivot(Vector3(0, 1.108, -0.05))
	top.rotation.x = deg_to_rad(-14.0)
	rounded(Vector3(0.47, 0.018, 0.3), 0.005, Vector3(0, 0.004, 0), "#3a1018 r0.5", top)
	rounded(Vector3(0.45, 0.012, 0.285), 0.004, Vector3(0, 0.014, 0), "#ece4cc r0.9", top)
	var book := Document.new()
	book.name = "Book"
	book.text = "hotel_bar/reservations"
	book.position = Vector3(0, 0.022, 0)
	book.rotation.y = PI
	top.add_child(book)
	tube([Vector3(0.24, 1.04, 0.17), Vector3(0.24, 1.35, 0.17), Vector3(0.22, 1.41, 0.15), Vector3(0.12, 1.43, 0.1)], 0.008, "hotel_brass")
	_shade = StandardMaterial3D.new()
	_shade.albedo_color = Color("e8c88a")
	_shade.emission_enabled = true
	_shade.emission = Color(1.0, 0.72, 0.38)
	var hood := MeshInstance3D.new()
	hood.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.042, 0.03), Vector2(0.02, 0.05), Vector2(-0.02, 0.05), Vector2(-0.042, 0.03)]), 0.24, _shade)
	hood.position = Vector3(0.04, 1.405, 0.09)
	hood.rotation.y = PI / 2.0
	add_child(hood)
	_light = lamp(Vector3(0.03, 1.36, 0.0), Color(1.0, 0.8, 0.5), 0.55, 2.2)
	_switch = handle("Switch the lamp", Vector3(0.3, 0.14, 0.14), Vector3(0.06, 1.43, 0.1), func(_player: Player) -> void:
		sound("switch", Vector3(0.2, 1.4, 0.1), -14.0, 1.2)
		_set_lit(not lit))
	words("THE PALM COURT", 0.036, Vector3(0, 0.87, 0.222), Color("e8c27a"), "deco")
	_set_lit(true)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func _set_lit(now: bool) -> void:
	lit = now
	_light.visible = now
	_shade.emission_energy_multiplier = 1.4 if now else 0.0
