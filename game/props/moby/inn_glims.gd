extends Prop
## A shelf of candles for the guests, to go up to bed with. "I'll give ye a glim in a jiffy."

const PLACES: Array[float] = [-0.21, -0.07, 0.07, 0.21]

var taken := 0

var _sticks: Array[Node3D] = []


func _ready() -> void:
	for i: int in PLACES.size():
		var stick := pivot(Vector3(PLACES[i], 1.095, 0.085))
		stick.rotation.y = i * 1.3
		_build(stick, 0.085 - (i * 7 % 4) * 0.014)
		_sticks.append(stick)
	handle("Take a glim", Vector3(0.6, 0.3, 0.2), Vector3(0, 1.2, 0.09), _on_used)


func _on_used(player: Player) -> void:
	if Hands.has(self, "glim"): # One each.
		Hands.of(player).discard()
		_show(taken - 1)
		sound("hotel_snuff", Vector3(0, 1.2, 0), -10.0)
		return
	if taken >= PLACES.size() - 1:
		_show(0) # Somebody always brings them down again.
	_show(taken + 1)
	sound("hotel_match", Vector3(0, 1.2, 0), -10.0)
	Captions.say(self, "“There, make yourself comfortable now, and good night to ye.”")
	var held := Held.new(&"glim", "Candle", Vector3(0.12, 0.16, 0.12))
	_build(held, 0.08)
	var flame := Node3D.new()
	flame.position.y = 0.118
	held.add_child(flame)
	var fire := MeshInstance3D.new()
	fire.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.006), Vector2(0.005, 0.012), Vector2(0.003, 0.024), Vector2(0, 0.036)]), HotelCandle._burning(), 10)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(fire)
	var light := OmniLight3D.new()
	light.position.y = 0.05
	light.light_color = Color("ffb870")
	light.light_energy = 0.55
	light.omni_range = 4.5
	light.light_specular = 0.1
	light.light_bake_mode = Light3D.BAKE_DISABLED
	flame.add_child(light)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.24, -0.30, -0.5))
	held.verb = "Blow it out"
	held.on_use = func(by: Player) -> void:
		flame.visible = not flame.visible
		held.verb = "Blow it out" if flame.visible else "Light it"
		Sounds.play(by.camera, "hotel_match" if flame.visible else "hotel_snuff", Vector3(0, -0.2, -0.4), -14.0)
		Hands.of(by).describe()
	Hands.of(player).take(held)


func _show(now: int) -> void:
	taken = clampi(now, 0, PLACES.size())
	for i: int in _sticks.size():
		_sticks[i].visible = i >= taken


static func _build(to: Node3D, high: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = HotelParts.shared("moby_inn_glim %.3f" % high, func() -> Array:
		return [
			HotelParts.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.062, 0.012), Vector2(0.058, 0.012), Vector2(0.05, 0.004), Vector2(0.016, 0.004), Vector2(0.014, 0.035), Vector2(0.018, 0.038), Vector2(0, 0.036)] as Array[Vector2], 0, 0, 0, MobyInnParts.PEWTER),
			HotelParts.tube([Vector3(0.055, 0.008, 0), Vector3(0.085, 0.016, 0), Vector3(0.082, 0.034, 0), Vector3(0.058, 0.014, 0)] as Array[Vector3], 0.004, MobyInnParts.PEWTER),
			HotelParts.cylinder(0.022, high, 0, 0.034, 0, "#e9dfc4 r0.5"),
			HotelParts.cylinder(0.0024, 0.01, 0, 0.034 + high, 0, "#15100c r1"),
		])
	to.add_child(node)
	Blocks.light_from_probes(to)
