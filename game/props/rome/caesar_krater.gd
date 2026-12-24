class_name RomeCaesarKrater
extends Prop
## The mixing bowl. Nobody respectable drinks wine without water. The jug it fills serves four.

const MOST := 8

var wine := 0
var water := 0
var honey := 0

var _station: PropStation
var _liquid: MeshInstance3D
var _paint: StandardMaterial3D
var _stream: MeshInstance3D
var _stream_paint: StandardMaterial3D
var _ladle: Node3D


func _ready() -> void:
	_station = station("Mix the wine", "", Vector3(1.3, 0.7, 0.66), Vector3(0, 1.0, 0), Vector3(0, 1.66, 0.7), Vector3(0, 0.98, -0.02))
	_station.field_of_view = 62.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		_describe()
		_say())
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.06
	_paint.metallic_specular = 0.8
	_liquid = part(Shapes.lathe(PackedVector2Array([Vector2(1, -0.01), Vector2(1, 0), Vector2(0, 0.001)]), _paint, 32), Vector3.ZERO)
	_stream_paint = StandardMaterial3D.new()
	_stream_paint.roughness = 0.1
	_stream = cylinder(0.009, 0.36, Vector3(0, 1.28, 0), "#4a0c14 r0.1")
	_stream.material_override = _stream_paint
	_stream.visible = false
	_ladle = pivot(Vector3(0.1, 1.13, 0.05))
	tube([Vector3(0, -0.12, 0), Vector3(0.05, 0.13, 0.0), Vector3(0.075, 0.13, 0)] as Array[Vector3], 0.006, "#7a5a30 r0.42 m0.85", _ladle)
	remember()
	_show()


func parts() -> int:
	return wine + water


## What this mixture is called: "strong", "even", "weak" or "honey".
static func kind(of_wine: int, of_water: int, of_honey: int) -> String:
	if of_honey > 0:
		return "honey"
	var share := float(of_wine) / maxi(of_wine + of_water, 1)
	return "strong" if share > 0.7 else ("even" if share >= 0.4 else "weak")


func _describe() -> void:
	_station.say_hint("[A]  Wine      [D]  Water      [W]  Honey      [S]  Empty it      [E]  Fill the jug      [Esc]  Leave")


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		var is_wine := event.is_action_pressed(&"left")
		if parts() >= MOST:
			Captions.say(self, "It is full to the brim. Fill the jug, or empty it.", 3.0)
			return
		if is_wine:
			wine += 1
		else:
			water += 1
		_pour(is_wine)
	elif event.is_action_pressed(&"forward"):
		honey += 1
		sound("rome_caesar_stir", Vector3(0, 1.0, 0), -8.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_ladle, "rotation:y", _ladle.rotation.y + TAU, 1.0)
	elif event.is_action_pressed(&"back"):
		wine = 0
		water = 0
		honey = 0
		sound("rome_caesar_pour", Vector3(0, 0.6, 0), -8.0, 0.8)
	elif event.is_action_pressed(&"fire"):
		_fill()
		return
	else:
		return
	_show(true)
	_say()


func _pour(is_wine: bool) -> void:
	sound("rome_caesar_pour", Vector3(0, 1.1, 0), -6.0, 1.0 if is_wine else 1.2)
	_stream_paint.albedo_color = Color("4a0c18") if is_wine else Color(0.6, 0.72, 0.76)
	_stream.visible = true
	await get_tree().create_timer(0.7, false).timeout
	_stream.visible = false


func _say() -> void:
	if parts() == 0:
		Captions.say(self, "The bowl is empty. The guest list says how each of them takes his wine.", 4.0)
		return
	var text := "%d of wine, %d of water%s." % [wine, water, ", and honey" if honey > 0 else ""]
	if honey > 3:
		text += " That is very sweet."
	elif wine >= 5 and water == 0:
		text += " That is very strong."
	elif water >= 5 and wine == 0:
		text += " That is only water."
	Captions.say(self, text, 3.0)


func _fill() -> void:
	if parts() == 0:
		Captions.say(self, "There is nothing in it yet.", 2.4)
		return
	var player := _station.player
	var held := make_jug(wine, water, honey)
	wine = 0
	water = 0
	honey = 0
	_show(true)
	_station.leave()
	sound("rome_caesar_pour", Vector3(0, 1.0, 0), -6.0, 1.1)
	Hands.of(player).take(held)
	Captions.say(self, "A jug for four cups. The guests are waiting.", 3.0)


static func make_jug(of_wine: int, of_water: int, of_honey: int) -> Held:
	var held := Held.new(&"wine_jug", "Jug of wine", Vector3(0.11, 0.18, 0.11))
	var pot := MeshInstance3D.new()
	pot.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.07, 0.07), Vector2(0.066, 0.12), Vector2(0.028, 0.18), Vector2(0.03, 0.22), Vector2(0.04, 0.235), Vector2(0.03, 0.235), Vector2(0, 0.17)]), Blocks.material("#a5613c r0.85"), 20)
	held.add_child(pot)
	var grip := MeshInstance3D.new()
	grip.mesh = Shapes.tube(PackedVector3Array([Vector3(0.03, 0.21, 0), Vector3(0.085, 0.2, 0), Vector3(0.095, 0.13, 0), Vector3(0.066, 0.1, 0)]), 0.007, Blocks.material("#a5613c r0.85"))
	held.add_child(grip)
	for piece: MeshInstance3D in [pot, grip] as Array[MeshInstance3D]:
		piece.scale = Vector3.ONE * 0.75
	held.data = {"kind": kind(of_wine, of_water, of_honey), "wine": of_wine, "water": of_water, "cups": 4}
	held.title = "Jug of wine, 4 cups"
	return held


func _show(smoothly := false) -> void:
	var full := float(parts()) / MOST
	_liquid.visible = full > 0.0
	var high := 0.885 + 0.2 * full
	var wide := 0.1 + 0.115 * sqrt(full)
	var share := float(wine) / maxi(parts(), 1)
	var tint := Color(0.3, 0.4, 0.42).lerp(Color("5c1420"), sqrt(share)).lerp(Color("2f0810"), maxf(share - 0.6, 0.0) * 2.0)
	if honey > 0:
		tint = tint.lerp(Color("9a5a1c"), 0.25)
	if smoothly and is_inside_tree():
		var rising := create_tween().set_parallel()
		rising.tween_property(_liquid, "position:y", high, 0.6)
		rising.tween_property(_liquid, "scale", Vector3(wide, 1, wide), 0.6)
		rising.tween_property(_paint, "albedo_color", tint, 0.6)
	else:
		_liquid.position.y = high
		_liquid.scale = Vector3(wide, 1, wide)
		_paint.albedo_color = tint


func capture() -> Dictionary:
	return {"wine": wine, "water": water, "honey": honey}


func restore(state: Dictionary) -> void:
	wine = int(state.get("wine", 0))
	water = int(state.get("water", 0))
	honey = int(state.get("honey", 0))
	_show()
