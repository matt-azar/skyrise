extends CasinoVowsProp
## The shoeshine stand. Climb up and sit, or take the cloth to the pair somebody left.

const STROKES := 18

var shine := 0

var _station: PropStation
var _leather: StandardMaterial3D
var _white: StandardMaterial3D
var _cloth: Node3D
var _side := 0
var _glint: CPUParticles3D


func _ready() -> void:
	remember()
	words("SHINE", 0.3, Vector3(0, 2.26, 0.06), Color("ffe2a4"), "sign")
	words("SHOES DONE WHILE YOU WAIT.  OR DO THEM YOURSELF.", 0.04, Vector3(0, 2.04, 0.06), Color("ffe2a4"), "sign_light")
	_leather = Blocks.paint("#5a2a18 r0.95").duplicate() as StandardMaterial3D
	_white = Blocks.paint("#d9ceb4 r0.95").duplicate() as StandardMaterial3D
	for paint: StandardMaterial3D in [_leather, _white]:
		paint.clearcoat_enabled = true
		paint.clearcoat_roughness = 0.12
	for side: float in [-1.0, 1.0]:
		var shoe := pivot(Vector3(side * 0.12, 0.51, 0.87))
		rounded(Vector3(0.085, 0.014, 0.27), 0.006, Vector3(0, 0.007, 0), INK, shoe)
		rounded(Vector3(0.076, 0.07, 0.13), 0.03, Vector3(0, 0.045, -0.062), "#5a2a18 r0.95", shoe).material_override = _leather
		part(Shapes.sphere(Vector3(0.084, 0.085, 0.17), Blocks.material(WHITE), 16), Vector3(0, 0.034, 0.03), shoe).material_override = _white
		part(Shapes.sphere(Vector3(0.082, 0.066, 0.09), Blocks.material(WHITE), 16), Vector3(0, 0.036, 0.092), shoe).material_override = _leather
		for i: int in 3:
			box(Vector3(0.034, 0.004, 0.005), Vector3(0, 0.077 - i * 0.004, -0.008 + i * 0.016), INK, shoe)
	_cloth = pivot(Vector3(0, 0.62, 0.9))
	rounded(Vector3(0.34, 0.006, 0.07), 0.002, Vector3.ZERO, "#c8452f r0.95", _cloth)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.06, 0.1, 0.06), 0.02, Vector3(side * 0.18, -0.04, 0), "#c8452f r0.95", _cloth)
	_cloth.hide()
	# Tins and a brush on the step.
	var kit := pivot(Vector3(0.36, 0.34, 0.95))
	for i: int in 3:
		cylinder(0.035, 0.022, Vector3(0, 0.011 + (0.023 if i == 2 else 0.0), -0.075 * (i % 2)), ["#5a2a18 r0.4", INK, "#d9a441 r0.4"][i], kit)
	rounded(Vector3(0.05, 0.03, 0.15), 0.01, Vector3(-0.07, 0.03, -0.03), "walnut", kit)
	box(Vector3(0.044, 0.018, 0.14), Vector3(-0.07, 0.009, -0.03), INK, kit)
	merge_parts(kit)
	_station = station("Shine the shoes", "[A] [D]  Pull the cloth back and forth      [Esc]  Leave it", Vector3(0.42, 0.2, 0.34), Vector3(0, 0.56, 0.9), Vector3(0.05, 1.08, 1.5), Vector3(0, 0.55, 0.88))
	_station.field_of_view = 50.0
	_station.began.connect(_cloth.show)
	_station.finished.connect(_cloth.hide)
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return shine


func restore(state: Variant) -> void:
	shine = int(state)
	_show()


func _on_pressed(event: InputEvent) -> void:
	var way := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if way != 0:
		stroke(way)


func stroke(way: int) -> void:
	if way == _side:
		return # The other way, now.
	_side = way
	sound("mall_brush", _cloth.position, -12.0, randf_range(0.95, 1.15) + shine * 0.015)
	var pull := create_tween().set_trans(Tween.TRANS_SINE)
	pull.tween_property(_cloth, "position:x", way * 0.07, 0.13)
	if shine >= STROKES:
		return
	shine += 1
	_show()
	if shine == STROKES:
		sound("casino_star", _cloth.position, -14.0, 1.3)
		Captions.say(self, "You could read a menu in them. Nobody has come for them since 1962, but they look ready.", 5.0)
		fact("casino_vows_shine")
	elif shine == STROKES / 2:
		Captions.say(self, "There is a shoe under there.", 2.5)


func _show() -> void:
	var share := float(shine) / STROKES
	for paint: StandardMaterial3D in [_leather, _white]:
		paint.roughness = lerpf(0.95, 0.16, share)
		paint.clearcoat = share
	_leather.albedo_color = Color("6a5648").lerp(Color("6b2412"), share)
	_white.albedo_color = Color("a09888").lerp(Color("f1e6cc"), share)
