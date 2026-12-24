extends Prop
## What a waiter keeps by table seven: a crumb scraper, a finger bowl and a candle.

const TOP := 0.725

var scraper_out := false
var lit := true

var _scraper: Node3D
var _scraper_handle: Interactable
var _flame: MeshInstance3D
var _candle: Interactable
var _water: Node3D


func _ready() -> void:
	remember()
	_scraper = pivot(Vector3(0.02, TOP + 0.004, 0.13))
	_draw_scraper(_scraper)
	_scraper_handle = handle("", Vector3(0.24, 0.06, 0.09), Vector3(0.02, TOP + 0.03, 0.13), _use_scraper)
	var bowl := Vector3(-0.1, TOP, -0.03)
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.004), Vector2(0.062, 0.03), Vector2(0.066, 0.052), Vector2(0.063, 0.052), Vector2(0.058, 0.032), Vector2(0, 0.012)], bowl, "#9fd0c6 r0.05 a0.4")
	_water = pivot(bowl + Vector3.UP * 0.04)
	cylinder(0.06, 0.002, Vector3.ZERO, "#cfe6e2 r0.03 a0.55", _water)
	for i: int in 5:
		var petal := part(Shapes.sphere(Vector3(0.02, 0.003, 0.014), Blocks.material("#e6a9bd r0.6"), 8), Vector3(cos(i * 2.4) * 0.014 * sqrt(i + 1.0), 0.003, sin(i * 2.4) * 0.014 * sqrt(i + 1.0)), _water)
		petal.rotation.y = i
	handle("Rinse your fingers", Vector3(0.14, 0.08, 0.14), bowl + Vector3.UP * 0.04, func(_player: Player) -> void:
		sound("restaurant_dining_dip", bowl, -8.0)
		var swirl := create_tween().set_trans(Tween.TRANS_SINE)
		swirl.tween_property(_water, "rotation:y", _water.rotation.y + 1.4, 1.6)
		Captions.say(self, "Warm, with lemon and a rose. One dips, and never drinks."))
	var stick := Vector3(0.12, TOP, -0.08)
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.008), Vector2(0.012, 0.02), Vector2(0.01, 0.09), Vector2(0.022, 0.1), Vector2(0.013, 0.108), Vector2(0, 0.108)], stick, "#c9c8c2 r0.22 m0.95")
	cylinder(0.01, 0.12, stick + Vector3.UP * 0.165, "#f4ecd8 r0.6")
	_flame = part(Shapes.sphere(Vector3(0.011, 0.032, 0.011), Blocks.material("#ffc46a r1 g4"), 8), stick + Vector3.UP * 0.243)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_candle = handle("", Vector3(0.1, 0.28, 0.1), stick + Vector3.UP * 0.14, func(_player: Player) -> void:
		lit = not lit
		sound("hotel_match" if lit else "hotel_snuff", stick, -12.0)
		_show())
	Blocks.light_from_probes(self)
	_show()


func _draw_scraper(parent: Node3D) -> void:
	for piece: Array in [[Vector3(0.13, 0.002, 0.032), Vector3(-0.03, 0.002, 0), "#c9c8c2 r0.22 m0.95"], [Vector3(0.13, 0.014, 0.004), Vector3(-0.03, 0.007, -0.016), "#c9c8c2 r0.22 m0.95"], [Vector3(0.08, 0.01, 0.014), Vector3(0.075, 0.006, 0), "#1c1a18 r0.4"]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.box_mesh(piece[0], String(piece[2]))
		node.position = piece[1]
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)


func _use_scraper(player: Player) -> void:
	var hands := Hands.of(player)
	if scraper_out:
		if Hands.has(self, "crumb_scraper"):
			hands.discard()
		scraper_out = false # A second one was under the cloth all along.
	else:
		var held := Held.new(&"crumb_scraper", "Crumb scraper", Vector3(0.2, 0.03, 0.05))
		held.pose = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.4), Vector3(0.14, -0.22, -0.45))
		_draw_scraper(held)
		held.verb = "Look at it"
		held.on_use = func(_player: Player) -> void:
			Captions.say(held, "Engraved: \"A crumb is a guest who stayed.\"")
		scraper_out = true
		hands.take(held)
	sound("hotel_silver", _scraper.position, -14.0, 1.2)
	_show()


func capture() -> Variant:
	return {"scraper_out": scraper_out, "lit": lit}


func restore(state: Variant) -> void:
	scraper_out = bool((state as Dictionary).get("scraper_out", false))
	lit = bool((state as Dictionary).get("lit", true))
	_show()


func _show() -> void:
	_scraper.visible = not scraper_out
	_scraper_handle.prompt = "Put the crumb scraper back" if scraper_out else "Take the crumb scraper"
	_flame.visible = lit
	_candle.prompt = "Snuff the candle" if lit else "Light the candle"
