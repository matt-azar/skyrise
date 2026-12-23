extends Prop
## Bowlers' seats in a horseshoe round the scorer's desk: a lit glass to write
## on, a pad of score sheets, and paper cups on the little table.

@export var sheet := "bowling/score_pad"
@export var lit := true

const TABLE := Vector3(0, 0.548, 0.85)

var _glass: MeshInstance3D
var _lamp: OmniLight3D
var _switch: Interactable
var _stack: Node3D


func _ready() -> void:
	remember()
	_glass = rounded(Vector3(0.6, 0.006, 0.24), 0.003, Vector3(-0.06, 0.795, -0.87), "#e8cf9c r0.3 g0.35")
	_glass.rotation.x = 0.2
	var pad := Document.new()
	pad.text = sheet
	add_child(pad)
	pad.position = Vector3(-0.12, 0.8055, -0.87)
	pad.rotation = Vector3(0.2, 0, 0)
	pad.scale = Vector3.ONE * 0.85
	var trim := BowlingAssembly.new()
	trim.tube([Vector3(0.12, 0.802, -0.93), Vector3(0.24, 0.8, -0.83)], 0.0035, "#d9a030 r0.45", 6)
	trim.tube([Vector3(0.33, 0.8, -1.06), Vector3(0.33, 0.98, -1.05), Vector3(0.3, 1.05, -1.02), Vector3(0.2, 1.08, -0.97)], 0.007, "#b08a3c r0.28 m1")
	trim.lathe([Vector2(0.0, 0.045), Vector2(0.014, 0.045), Vector2(0.022, 0.034), Vector2(0.06, 0.0), Vector2(0.057, 0.0), Vector2(0.018, 0.03), Vector2(0, 0.03)], Vector3(0.17, 1.05, -0.955), "#1d6b6e r0.35", Vector3(0, 0, 0))
	part(trim.build(), Vector3.ZERO)
	ball(0.018, Vector3(0.17, 1.068, -0.955), "#ffe0b0 g2.5")
	_lamp = lamp(Vector3(0.12, 1.02, -0.94), Color("ffb469"), 0.5, 1.5)
	_switch = handle("", Vector3(0.18, 0.3, 0.16), Vector3(0.24, 0.98, -0.98), func(_player: Player) -> void: _light(not lit))
	_stack = pivot(TABLE)
	var cups := BowlingAssembly.new()
	for i: int in 7:
		cups.add(_cup_mesh(), Vector3(-0.05, i * 0.012, 0.03), "#efe2c6 r0.8")
	cups.add(_cup_mesh(), Vector3(0.09, 0, -0.02), "#efe2c6 r0.8")
	cups.cylinder(0.0325, 0.012, Vector3(0.09, 0.055, -0.02), "#d4622a r0.6")
	cups.cylinder(0.029, 0.001, Vector3(0.09, 0.066, -0.02), "#3a1c0c r0.1")
	part(cups.build(), Vector3.ZERO, _stack)
	handle("Take a paper cup", Vector3(0.1, 0.18, 0.1), TABLE + Vector3(-0.05, 0.08, 0.03), _take_cup)
	handle("Finish the soda", Vector3(0.1, 0.12, 0.1), TABLE + Vector3(0.09, 0.05, -0.02), func(player: Player) -> void:
		Sounds.play(player, "slurp", Vector3(0, 1.5, 0), -10.0)
		Captions.say(self, "Flat, but still cold."))
	_light(lit, true)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_light(bool(state), true)


func _light(now: bool, quietly := false) -> void:
	lit = now
	_lamp.visible = now
	_glass.material_override = null if now else Blocks.material("#cfc6b0 r0.3")
	_switch.prompt = "Turn the desk lamp " + ("off" if now else "on")
	if not quietly:
		sound("bowling_switch", Vector3(0.3, 0.9, -1.0), -10.0, 1.4)


func _take_cup(player: Player) -> void:
	var cup := Held.new(&"cup", "Paper cup", Vector3(0.08, 0.1, 0.08))
	cup.pose = Transform3D(Basis.IDENTITY, Vector3(0.18, -0.26, -0.45))
	var made := BowlingAssembly.new()
	made.add(_cup_mesh(), Vector3.ZERO, "#efe2c6 r0.8")
	made.cylinder(0.0325, 0.012, Vector3(0, 0.055, 0), "#d4622a r0.6")
	part(made.build(), Vector3.ZERO, cup)
	sound("bowling_paper", TABLE, -16.0, 1.5)
	Hands.of(player).take(cup)


static func _cup_mesh() -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.024, 0.0), Vector2(0.036, 0.085), Vector2(0.0375, 0.087), Vector2(0.035, 0.085), Vector2(0.023, 0.004), Vector2(0, 0.004)]), null, 16)
