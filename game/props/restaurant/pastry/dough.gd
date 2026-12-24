class_name RestPastryDough
extends Prop
## A lump of dough, a rolling pin and a flour sifter. The dough gets flatter and wider each
## time it is rolled, and sticks unless there is flour. Cutters are in the island's drawer.

const ROLLS := 5
const MOST := 7
const CENTER := Vector3(0, 0.004, 0)
const PIN := Vector3(0, 0.03, 0.28)
const SIFTER := Vector3(-0.5, 0, 0.05)
const SPOTS: Array[Vector2] = [Vector2(-0.11, -0.07), Vector2(0.0, -0.08), Vector2(0.11, -0.06), Vector2(-0.12, 0.05), Vector2(-0.01, 0.03), Vector2(0.1, 0.06), Vector2(0.03, 0.12)]

var rolled := 0
var flour := 0.35
## The shape cut at each spot, in order.
var cuts: Array = []

var _dough: Node3D
var _slab: MeshInstance3D
var _pin: Node3D
var _sifter: Node3D
var _dust: CPUParticles3D
var _white: MeshInstance3D
var _white_paint: StandardMaterial3D
var _holes: Array[MeshInstance3D] = []
var _handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_white = part(Shapes.sphere(Vector3(0.62, 0.003, 0.44), Blocks.material("#f6f1e6 r0.95"), 24), Vector3(0, 0.001, 0))
	_white_paint = RestPastryWork.fresh("#fdf9f0 r1 a0.5")
	_white.material_override = _white_paint
	_dough = pivot(CENTER)
	_slab = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.92, 0), Vector2(1.0, 0.3), Vector2(0.97, 0.75), Vector2(0.86, 1.0), Vector2(0, 1.06)]), Blocks.material("#ecd29a r0.85"), 26, Vector2(1.0, 0.86)), Vector3.ZERO, _dough)
	_pin = pivot(PIN)
	var roller := cylinder(0.027, 0.3, Vector3.ZERO, "#c39a66 r0.7", _pin)
	roller.rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var grip := cylinder(0.012, 0.09, Vector3(side * 0.2, 0, 0), "#8a5a34 r0.6", _pin)
		grip.rotation.z = PI / 2.0
	_sifter = pivot(SIFTER)
	lathe([Vector2(0.05, 0), Vector2(0.055, 0.002), Vector2(0.055, 0.1), Vector2(0.058, 0.103), Vector2(0.052, 0.1), Vector2(0.05, 0.01)], Vector3.ZERO, "#c9c8c2 r0.35 m0.8", _sifter)
	cylinder(0.05, 0.05, Vector3(0, 0.05, 0), "#f6f1e6 r0.95", _sifter)
	tube([Vector3(0.055, 0.085, 0), Vector3(0.09, 0.08, 0), Vector3(0.09, 0.03, 0), Vector3(0.055, 0.02, 0)], 0.005, "#c9c8c2 r0.35 m0.8", _sifter)
	_dust = HotelFood.steam(self, CENTER + Vector3(0, 0.16, 0), 0.07, 26, 0.1)
	_dust.direction = Vector3.DOWN
	_dust.gravity = Vector3(0, -0.25, 0)
	_dust.lifetime = 1.0
	_dust.preprocess = 0.0
	_dust.emitting = false
	handle("Roll the dough", Vector3(0.5, 0.1, 0.1), PIN, func(_player: Player) -> void: roll())
	handle("Dust with flour", Vector3(0.16, 0.16, 0.14), SIFTER + Vector3(0.01, 0.07, 0), func(_player: Player) -> void: sift())
	_handle = handle("", Vector3(0.4, 0.12, 0.34), CENTER + Vector3(0, 0.05, 0), _use_dough)
	Blocks.light_from_probes(self)
	_show(true)


## An outline to cut: a star, a heart, a lily or a moon.
static func outline(shape: int, size: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 30:
		var t := TAU * i / 30.0
		match shape:
			1:
				points.append(Vector2(pow(sin(t), 3.0) * 1.0, (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0) * size)
			2:
				points.append(Vector2(sin(t), cos(t)) * size * (0.62 + 0.38 * cos(3.0 * t)))
			3:
				points.append((Vector2(sin(t), cos(t)) if i < 16 else Vector2(sin(t) * 0.42, cos(t) * 0.92)) * size)
			_:
				points.append(Vector2(sin(t), cos(t)) * size * (0.74 + 0.26 * cos(5.0 * t)))
	return points


func capture() -> Variant:
	return {"rolled": rolled, "flour": flour, "cuts": cuts}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	rolled = clampi(int(was.get("rolled", 0)), 0, ROLLS)
	flour = float(was.get("flour", 0.35))
	cuts = (was.get("cuts", []) as Array).slice(0, MOST)
	_show(true)


func roll() -> void:
	if _busy:
		return
	if rolled >= ROLLS:
		Captions.say(self, "The dough is thin enough. The cutters are in a drawer of the big table.")
		return
	_busy = true
	var sticks := flour < 0.12
	if not sticks:
		rolled += 1
	flour = maxf(flour - 0.14, 0.0)
	sound("rome_street_dough", CENTER, -10.0, 0.9 + 0.04 * rolled)
	var passes := create_tween()
	passes.tween_property(_pin, "position", Vector3(0, 0.06, 0.1), 0.25).set_trans(Tween.TRANS_SINE)
	for z: float in [-0.12, 0.12, -0.1]:
		passes.tween_property(_pin, "position", Vector3(0, 0.032 + 0.06 / (rolled + 1.0), z), 0.3).set_trans(Tween.TRANS_SINE)
	passes.parallel().tween_callback(_show)
	passes.tween_property(_pin, "position", PIN, 0.35).set_trans(Tween.TRANS_SINE)
	passes.tween_callback(func() -> void: _busy = false)
	if sticks:
		Captions.say(self, "The dough sticks to the pin. Dust it with flour.")
	elif rolled == ROLLS:
		Captions.say(self, "The dough is thin enough. The cutters are in a drawer of the big table.")


func sift() -> void:
	flour = minf(flour + 0.35, 1.0)
	sound("restaurant_pastry_sift", CENTER, -8.0)
	_dust.emitting = true
	var shake := create_tween()
	shake.tween_property(_sifter, "position", CENTER + Vector3(-0.05, 0.2, 0), 0.3).set_trans(Tween.TRANS_SINE)
	for i: int in 6:
		shake.tween_property(_sifter, "position:x", 0.05 if i % 2 == 0 else -0.05, 0.12)
	shake.tween_callback(func() -> void: _dust.emitting = false)
	shake.tween_property(_sifter, "position", SIFTER, 0.3).set_trans(Tween.TRANS_SINE)
	_show()


func _use_dough(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "cutter") and cuts.size() < MOST:
		if rolled < 3:
			Captions.say(self, "The dough is too thick to cut. Roll it first.")
			return
		var shape := int(hands.item.data.shape)
		cuts.append(shape)
		sound("restaurant_pastry_set", CENTER, -10.0, 0.7)
		_show()
		hands.take(RestPastryTreats.held("cookie", {"shape": shape}))
		return
	if rolled == 0 and cuts.is_empty():
		sound("splat", CENTER, -18.0, 0.8)
		Captions.say(self, "The dough is cold and soft. Roll it before you cut it.")
		return
	rolled = 0
	cuts.clear()
	sound("splat", CENTER, -14.0, 0.7)
	_show()


func _process(_delta: float) -> void:
	_handle.prompt = "Cut a shape" if Hands.has(self, "cutter") and cuts.size() < MOST else "Press the dough" if rolled == 0 and cuts.is_empty() else "Gather the dough up"


func _show(at_once := false) -> void:
	var flat := rolled / float(ROLLS)
	var goal := Vector3(lerpf(0.075, 0.21, flat), lerpf(0.075, 0.011, sqrt(flat)), lerpf(0.075, 0.2, flat))
	if at_once:
		_slab.scale = goal
	else:
		create_tween().tween_property(_slab, "scale", goal, 0.35).set_trans(Tween.TRANS_SINE)
	_white_paint.albedo_color.a = 0.12 + 0.75 * flour
	for old: MeshInstance3D in _holes:
		old.queue_free()
	_holes.clear()
	for i: int in cuts.size(): # Where a shape was, there is marble again.
		var hole := part(Shapes.prism(outline(int(cuts[i]), 0.038), 0.001, Blocks.material("#d9d5cc r0.4")), CENTER + Vector3(SPOTS[i].x, 0.0126, SPOTS[i].y))
		hole.rotation.x = -PI / 2.0
		_holes.append(hole)
