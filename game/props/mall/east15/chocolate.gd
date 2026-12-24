extends Prop
## A chocolate fountain, and marshmallows on sticks to put in it.

const Kit := preload("res://game/props/mall/east15/kit.gd")

var running := true

var _flow := ShaderMaterial.new()
var _falls: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _knob: Interactable


func _ready() -> void:
	Kit.gather(self)
	remember()
	_flow.shader = load("res://game/props/mall/east15/chocolate.gdshader") as Shader
	var kit := Kit.new()
	kit.lathe([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.27, 0.05), Vector2(0.27, 0.11), Vector2(0.255, 0.11), Vector2(0.25, 0.06), Vector2(0, 0.05)], Transform3D.IDENTITY, "#d8dce4", 28)
	kit.rod(0.035, 0.55, Kit.at(0, 0.3, 0), "#d8dce4")
	for tier: Array in [[0.18, 0.27], [0.12, 0.44]]:
		kit.lathe([Vector2(0.03, tier[1] - 0.03), Vector2(tier[0], tier[1]), Vector2(tier[0], tier[1] + 0.012), Vector2(0.03, tier[1] + 0.005)], Transform3D.IDENTITY, "#d8dce4", 24)
	part(kit.mesh(0.2, 0.7), Vector3.ZERO)
	_falls = part(Shapes.lathe(PackedVector2Array([Vector2(0.24, 0.08), Vector2(0.19, 0.085), Vector2(0.187, 0.27), Vector2(0.17, 0.29), Vector2(0.13, 0.29), Vector2(0.126, 0.44), Vector2(0.11, 0.462), Vector2(0.06, 0.465), Vector2(0.055, 0.57), Vector2(0.03, 0.6), Vector2(0, 0.605)]), _flow, 28), Vector3.ZERO)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.252, 0.075), Vector2(0, 0.08)]), Blocks.material("#3a1c10 r0.12"), 24), Vector3.ZERO)
	var plate := Kit.new()
	plate.lathe([Vector2(0, 0.0), Vector2(0.09, 0.0), Vector2(0.14, 0.02), Vector2(0.14, 0.026), Vector2(0.09, 0.008), Vector2(0, 0.008)], Kit.at(0.45, 0, 0.02), "#fbf6ea")
	for n: int in 7:
		var at := Vector3(0.45 + sin(n * 2.4) * 0.065, 0.028, 0.02 + cos(n * 2.4) * 0.065) if n < 6 else Vector3(0.45, 0.03, 0.02)
		plate.rod(0.021, 0.034, Transform3D(Basis.IDENTITY, at), ["#fffaf4", "#f8d8e0"][n % 2], -1.0, 10)
		plate.rod(0.0025, 0.15, Transform3D(Basis.from_euler(Vector3(0.2 * sin(n * 2.0), 0, 0.3 * cos(n * 3.0))), at + Vector3(0, 0.08, 0)), "#e0b878", -1.0, 6)
	part(plate.mesh(0.8), Vector3.ZERO)
	_hum = loop("loop_mall_candy_chocolate", Vector3(0, 0.3, 0), -16.0, 7.0)
	handle("Take a marshmallow", Vector3(0.3, 0.24, 0.3), Vector3(0.45, 0.11, 0.02), func(player: Player) -> void: Hands.of(player).take(_marshmallow()))
	handle("Dip it", Vector3(0.5, 0.6, 0.5), Vector3(0, 0.33, 0), _dip)
	var dial := cylinder(0.025, 0.02, Vector3(0, 0.055, 0.268), "#d8443c r0.3")
	dial.rotation.x = PI / 2.0
	_knob = handle("Turn it off", Vector3(0.12, 0.1, 0.06), Vector3(0, 0.05, 0.29), func(_player: Player) -> void:
		running = not running
		sound("switch", Vector3(0, 0.05, 0.28), -10.0)
		_show())
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_show()


func _show() -> void:
	_falls.visible = running
	_hum.playing = running
	_knob.prompt = "Turn it off" if running else "Turn it on"


func _marshmallow() -> Held:
	var item := Held.new(&"marshmallow", "Marshmallow", Vector3(0.05, 0.22, 0.05))
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0, -0.3)), Vector3(0.12, -0.26, -0.36))
	cylinder(0.003, 0.17, Vector3(0, 0.085, 0), "#e0b878 r0.8", item)
	cylinder(0.022, 0.04, Vector3(0, 0.19, 0), "#fffaf4 r0.9", item)
	item.data = {"dips": 0}
	item.verb = "Eat"
	item.on_use = func(player: Player) -> void:
		var dips := int(item.data.dips)
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -12.0, 0.9)
		Captions.say(player, "Plain marshmallow. Like eating a pillow's opinion." if dips == 0 else "Oh, that's good." if dips == 1 else "Mostly fountain, at this point.")
		Hands.of(player).discard()
	return item


func _dip(player: Player) -> void:
	var item := Hands.of(player).item
	if not running:
		Captions.say(self, "The fountain is off. It is just a very sad statue.")
	elif item == null:
		Captions.say(self, "Not with your hands. There are marshmallows right there.")
	elif item.id == &"marshmallow":
		item.data.dips = int(item.data.dips) + 1
		if item.data.dips <= 3:
			var coat := ball(0.03 + 0.004 * item.data.dips, Vector3(0, 0.192, 0), "#4a2414 r0.15", item)
			coat.scale.y = 1.05
		item.title = "Dipped marshmallow"
		Hands.of(player).describe()
		sound("slurp", Vector3(0.1, 0.3, 0.2), -16.0, 0.7)
	else:
		Captions.say(self, "The %s would never forgive you." % item.title.to_lower())
