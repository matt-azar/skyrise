extends Prop
## A soda machine, facing +Z. Twenty cents, or nothing if you hit it right.

const KINDS: Array[Array] = [["Fizzo", "#b3230f"], ["Fizzo Lime", "#3c7a3a"], ["Root", "#5c3418"], ["Grape", "#4a2a66"]]

var _tray: Node3D
var _face: MeshInstance3D
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	rounded(Vector3(0.92, 1.86, 0.74), 0.05, Vector3(0, 0.95, 0), "#8f1c12 r0.4 m0.2")
	Blocks.add_shape(self, "Body", Vector3(0.92, 1.88, 0.74), Vector3(0, 0.94, 0))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 1.104)
	quad.material = GarageCar.picture("soda.webp", 0.4)
	_face = part(quad, Vector3(-0.1, 1.24, 0.373))
	box(Vector3(0.16, 1.1, 0.02), Vector3(0.32, 1.24, 0.368), "#c9ccd0 r0.3 m0.9")
	for i: int in KINDS.size():
		var at := Vector3(0.32, 1.62 - i * 0.13, 0.385)
		rounded(Vector3(0.12, 0.09, 0.03), 0.008, at, KINDS[i][1] + " r0.35")
		words(String(KINDS[i][0]).to_upper(), 0.02, at + Vector3(0, 0, 0.017), Color("f2e6c6"), "sign")
		handle(KINDS[i][0], Vector3(0.14, 0.11, 0.06), at, _on_used.bind(i))
	box(Vector3(0.004, 0.035, 0.012), Vector3(0.32, 1.06, 0.38), "#0b0b0b r0.8")
	words("20¢", 0.04, Vector3(0.32, 0.99, 0.38), Color("2a2320"), "bold")
	box(Vector3(0.36, 0.2, 0.03), Vector3(-0.1, 0.42, 0.362), "#0b0b0b r0.7")
	_tray = pivot(Vector3(-0.1, 0.37, 0.4))
	_light = lamp(Vector3(-0.1, 1.3, 0.9), Color("ffb27a"), 0.7, 3.2)
	_hum = loop("loop_fridge", Vector3(0, 0.3, 0), -14.0, 8.0)
	Blocks.light_from_probes(self)
	Basement.of(self).power_changed.connect(_on_power)
	_on_power(Basement.of(self).power())


func _on_power(on: bool) -> void:
	_light.visible = on
	_hum.playing = on
	var lit := GarageCar.picture("soda.webp", 0.4).duplicate() as StandardMaterial3D
	lit.emission_enabled = true
	lit.emission_texture = lit.albedo_texture
	lit.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	lit.emission = Color.WHITE
	lit.emission_energy_multiplier = 0.55
	_face.material_override = lit if on else null


func _on_used(player: Player, kind: int) -> void:
	sound("garage_click", Vector3(0.3, 1.4, 0.4), -6.0, 0.8)
	if not Basement.of(self).power():
		return
	await get_tree().create_timer(0.35).timeout
	sound("garage_can", Vector3(-0.1, 0.4, 0.3), 0.0)
	await get_tree().create_timer(0.6).timeout
	if is_instance_valid(player):
		Hands.of(player).take(_can(kind))
	fact("garage/soda")


func _can(kind: int) -> Held:
	var item := Held.new(&"soda_can", String(KINDS[kind][0]) + " can", Vector3(0.066, 0.12, 0.066))
	item.verb = "Drink"
	item.data["left"] = 4
	for shape: Array in [
		[Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.033, 0.008), Vector2(0.033, 0.108), Vector2(0.027, 0.118), Vector2(0.0, 0.117)]), Blocks.material("#c9ccd0 r0.3 m0.9"))],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0333, 0.012), Vector2(0.0333, 0.104)]), Blocks.material(KINDS[kind][1] + " r0.35 m0.3"))],
	]:
		var node := MeshInstance3D.new()
		node.mesh = shape[0]
		item.add_child(node)
	item.on_use = func(player: Player) -> void:
		var left: int = item.data.left
		if left == 4:
			Sounds.play(player, "garage_drink", Vector3(0, 1.4, 0), -6.0)
		elif left > 0:
			Sounds.play(player, "garage_drink", Vector3(0, 1.4, 0), -16.0, 1.3)
		if left > 0:
			item.data.left = left - 1
			if left == 4:
				Captions.say(player, ["Flat, and wonderful.", "Lime, they say.", "Tastes like a drugstore.", "Purple."][kind])
			if left == 1:
				item.title = "Empty can"
				item.verb = ""
				Hands.of(player).describe()
	return item
