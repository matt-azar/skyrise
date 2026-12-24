class_name MobyHoldBunks
extends Prop
## Two tiers of bunks against the ship's side, three long. The oak is in the data. This
## adds bedding, curtains to draw, a lamp to light in each, and places to lie down.
## They run along X and open toward +Z.

const LONG := 2.02
const LEVELS: Array[float] = [0.5, 1.42] ## Tops of the mattresses.
const DEEP := 0.74
const COVERS: Array[String] = ["#4a4f4c", "#5b3029", "#38485a", "#5c5136", "#46513e", "#6a6250"]

@export var luck := 0
@export var lit: Array = [true, false, true, true, false, false]

var drawn: Array[bool] = [false, false, false, false, false, false]

var _berths: Array[MobyHoldBerth] = []
var _cloths: Array[Node3D] = []
var _pulls: Array[Interactable] = []
var _flames: Array[MeshInstance3D] = []
var _wicks: Array[Interactable] = []
var _light: OmniLight3D


func _ready() -> void:
	remember()
	add_child(MobyHoldKit.show(MobyHoldKit.shared("bedding %d" % luck, _bedding)))
	for i: int in 6:
		var x := (i % 3 - 1) * LONG
		var y := LEVELS[i / 3]
		var flip := 1.0 if (i + luck) % 2 == 0 else -1.0 # Which end the head is.
		var berth := MobyHoldBerth.new()
		berth.name = "Berth%d" % (i + 1)
		berth.position = Vector3(x - flip * 0.72, y + 0.04, -0.03)
		berth.rotation.y = flip * PI / 2.0
		add_child(berth)
		berth.used.connect(func(_player: Player) -> void: sound("moby_hold_canvas", Vector3(x, y, 0), -8.0))
		_berths.append(berth)
		_make_curtain(i, x, y, flip)
		_make_lamp(i, x, y, flip)
	_light = lamp(Vector3(0, 1.3, 0.75), Color("ffb870"), 0.5, 4.0)
	_show_lamps()


func _make_curtain(i: int, x: float, y: float, flip: float) -> void:
	var cloth := pivot(Vector3(x - flip * (LONG / 2.0 - 0.07), y + 0.78, DEEP / 2.0 + 0.035))
	cloth.scale.x = flip
	var color: String = ["#5a3a2c", "#3f4a5a", "#6b5a38", "#3d4b42", "#55303a", "#5d5a4e"][(i * 2 + luck) % 6]
	cloth.add_child(MobyHoldKit.show(MobyHoldKit.shared("curtain " + color, func(kit: MobyHoldKit) -> void:
		var made := HotelParts.cloth(1.0, 0.8, 9, 0.022, "#ffffff")
		kit.add(made[0] as Mesh, color)
		for j: int in 10:
			kit.box(Vector3(0.006, 0.02, 0.012), Vector3(0.02 + j * 0.105, 0.006, 0), "bone"))))
	_cloths.append(cloth)
	var pull := handle("Draw the curtain", Vector3(0.3, 0.7, 0.09), Vector3(x - flip * (LONG / 2.0 - 0.2), y + 0.36, DEEP / 2.0 + 0.04), func(_player: Player) -> void:
		drawn[i] = not drawn[i]
		sound("moby_hold_curtain", Vector3(x, y + 0.5, DEEP / 2.0), -8.0)
		_draw_curtain(i))
	pull.name = "Curtain%d" % (i + 1)
	_pulls.append(pull)
	_draw_curtain(i, true)


func _draw_curtain(i: int, instant := false) -> void:
	var flip := signf(_cloths[i].scale.x)
	var to := flip * (LONG - 0.14 if drawn[i] else 0.24)
	_pulls[i].prompt = "Open the curtain" if drawn[i] else "Draw the curtain"
	if instant:
		_cloths[i].scale.x = to
	else:
		create_tween().tween_property(_cloths[i], "scale:x", to, 0.7).set_trans(Tween.TRANS_SINE)


func _make_lamp(i: int, x: float, y: float, flip: float) -> void:
	var at := Vector3(x - flip * 0.86, y + 0.42, -DEEP / 2.0 + 0.12)
	var flame := MobyHoldKit.show(MobyHoldKit.shared("bunk flame", MobyHoldLamp.flame), 12.0)
	flame.position = at + Vector3(0, 0.045, 0)
	add_child(flame)
	_flames.append(flame)
	var wick := handle("Light the lamp", Vector3(0.13, 0.2, 0.13), at + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		lit[i] = not bool(lit[i])
		sound("moby_hold_match" if lit[i] else "moby_hold_snuff", at, -8.0)
		_show_lamps()
		if lit[i] and not lit.has(false):
			Captions.say(self, "“He makes his berth an Aladdin’s lamp, and lays him down in it”", 4.5))
	wick.name = "Wick%d" % (i + 1)
	_wicks.append(wick)


func _show_lamps() -> void:
	var many := 0
	for i: int in 6:
		_flames[i].visible = lit[i]
		_wicks[i].prompt = "Snuff the lamp" if lit[i] else "Light the lamp"
		many += 1 if lit[i] else 0
	_light.light_energy = 0.11 * many
	_light.visible = many > 0


func _bedding(kit: MobyHoldKit) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = luck + 3
	for i: int in 6:
		var x := (i % 3 - 1) * LONG
		var y := LEVELS[i / 3]
		var flip := 1.0 if (i + luck) % 2 == 0 else -1.0
		# A straw-filled tick, a pillow, and a blanket left as somebody left it.
		kit.box(Vector3(LONG - 0.14, 0.12, DEEP - 0.06), Vector3(x, y - 0.06, -0.01), "canvas", 0.045)
		kit.box(Vector3(0.34, 0.1, 0.46), Vector3(x - flip * 0.75, y + 0.04, -0.03), "linen", 0.045, Vector3(0, dice.randf_range(-8, 8), flip * 6))
		var cover := COVERS[(i + luck * 2) % COVERS.size()]
		var up := dice.randf_range(0.62, 1.1)
		kit.box(Vector3(up, 0.035, DEEP - 0.03), Vector3(x + flip * (0.92 - up / 2.0), y + 0.015, 0), cover, 0.015)
		kit.box(Vector3(0.22, 0.06, DEEP - 0.08), Vector3(x + flip * (0.92 - up), y + 0.035, 0.0), cover, 0.028, Vector3(0, dice.randf_range(-7, 7), 0))
		# The lamp: an old bottle on a shelf no bigger than itself.
		var at := Vector3(x - flip * 0.86, y + 0.42, -DEEP / 2.0 + 0.12)
		kit.box(Vector3(0.16, 0.018, 0.16), at + Vector3(0, -0.09, -0.02), "oak")
		kit.turned([Vector2(0, -0.08), Vector2(0.034, -0.08), Vector2(0.036, -0.03), Vector2(0.03, -0.005), Vector2(0.011, 0.012), Vector2(0.011, 0.032), Vector2(0.004, 0.034), Vector2(0.004, 0.042)], at, "glass" if i % 2 == 0 else "pewter", Vector3.UP, 12)
		# Small things on nails.
		var nail := Vector3(x + flip * dice.randf_range(0.1, 0.6), y + 0.55, -DEEP / 2.0 + 0.04)
		kit.ball(Vector3(0.014, 0.014, 0.03), nail, "iron", 6)
		match (i + luck) % 4:
			0:
				kit.turned([Vector2(0, -0.15), Vector2(0.06, -0.12), Vector2(0.066, -0.05), Vector2(0.02, 0.0)], nail, "leather", Vector3.UP, 10)
			1:
				kit.box(Vector3(0.11, 0.16, 0.008), nail + Vector3(0, -0.09, -0.01), "paper")
				kit.box(Vector3(0.08, 0.06, 0.009), nail + Vector3(0, -0.07, -0.009), "#3a5560")
			2:
				kit.rod([nail, nail + Vector3(0.03, -0.09, 0), nail + Vector3(0, -0.17, 0), nail + Vector3(-0.03, -0.09, 0), nail], 0.006, "rope", 5)
			3:
				kit.box(Vector3(0.2, 0.26, 0.05), nail + Vector3(0, -0.14, 0.01), "wool", 0.02)


func capture() -> Dictionary:
	return {"lit": lit, "drawn": drawn}


func restore(state: Dictionary) -> void:
	var was := state.get("lit", lit) as Array
	var shut := state.get("drawn", drawn) as Array
	for i: int in 6:
		lit[i] = bool(was[i]) if i < was.size() else false
		drawn[i] = bool(shut[i]) if i < shut.size() else false
		_draw_curtain(i, true)
	_show_lamps()
