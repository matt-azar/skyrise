extends Prop
## A talking scale. It wants exactly half a pound. Eating is allowed.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const GOAL := 8.0

var ribbons := 0

var _needle: Node3D
var _reading: Label3D
var _voice: Voice
var _pan: Node3D
var _busy := false
var _pinned: MultiMesh


func _ready() -> void:
	Kit.gather(self)
	remember()
	var kit := Kit.new()
	kit.lathe([Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.1, 0.07), Vector2(0.06, 0.2), Vector2(0, 0.2)], Transform3D.IDENTITY, "#d86c9c")
	kit.rod(0.17, 0.09, Kit.turned(0, 0.34, 0, Vector3(90, 0, 0)), "#d86c9c", -1.0, 28)
	kit.rod(0.15, 0.094, Kit.turned(0, 0.34, 0, Vector3(90, 0, 0)), "#fbf6ea", -1.0, 28)
	for n: int in 17:
		var angle := -2.2 + n * 4.4 / 16.0
		var main := n % 4 == 0
		kit.box(Vector3(0.006 if main else 0.003, 0.026 if main else 0.014, 0.001), Kit.turned(sin(angle) * 0.128, 0.34 + cos(angle) * 0.128, 0.048, Vector3(0, 0, -rad_to_deg(angle))), "#d8443c" if n == 8 else "#1d1f24")
		if main:
			kit.words(str(n), "bold", 0.02, 0.001, Kit.at(sin(angle) * 0.095, 0.34 + cos(angle) * 0.095, 0.048), "#d8443c" if n == 8 else "#1d1f24")
	part(kit.mesh(0.35), Vector3.ZERO)
	_pan = pivot(Vector3(0, 0.52, 0))
	lathe([Vector2(0, 0), Vector2(0.1, 0.004), Vector2(0.17, 0.045), Vector2(0.175, 0.045), Vector2(0.1, -0.006), Vector2(0, -0.01)], Vector3(0, 0.02, 0), "chrome", _pan)
	_needle = pivot(Vector3(0, 0.34, 0.052))
	box(Vector3(0.005, 0.12, 0.002), Vector3(0, 0.045, 0), "#1d1f24 r0.4", _needle)
	cylinder(0.012, 0.006, Vector3.ZERO, "#d8443c r0.3", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = 2.2
	_reading = words("", 0.028, Vector3(0, 0.27, 0.05), Color("4a2246"), "bold")
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.1), -4.0)
	var rosette := Kit.new()
	rosette.rod(0.022, 0.006, Kit.turned(0, 0, 0, Vector3(90, 0, 0)), "#f0b040", -1.0, 12)
	rosette.rod(0.012, 0.009, Kit.turned(0, 0, 0, Vector3(90, 0, 0)), "#fbf6ea", -1.0, 12)
	rosette.box(Vector3(0.01, 0.045, 0.003), Kit.turned(-0.008, -0.034, 0, Vector3(0, 0, -12)), "#d8443c")
	rosette.box(Vector3(0.01, 0.045, 0.003), Kit.turned(0.008, -0.034, 0, Vector3(0, 0, 12)), "#d8443c")
	_pinned = MultiMesh.new()
	_pinned.transform_format = MultiMesh.TRANSFORM_3D
	_pinned.mesh = rosette.mesh(0.4)
	_pinned.instance_count = 5
	for n: int in 5:
		_pinned.set_instance_transform(n, Kit.at((n - 2) * 0.055, 0.115, 0.115 - absf(n - 2) * 0.022))
	_pinned.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _pinned
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	handle("Weigh it", Vector3(0.4, 0.62, 0.36), Vector3(0, 0.31, 0), func(_player: Player) -> void: _weigh())


func capture() -> Variant:
	return ribbons


func restore(state: Variant) -> void:
	ribbons = int(state)
	_pinned.visible_instance_count = mini(ribbons, 5)


func _weigh() -> void:
	if _busy:
		return
	var item := Hands.carried(self)
	if item == null:
		sound("mall_toys_squeak", Vector3(0, 0.5, 0), -18.0, 0.6)
		_voice.speak("mall_east15/scale_nothing")
		return
	_busy = true
	var ounces := item.mass * 35.3
	if item.id == &"candy_bag":
		ounces = float(item.data.ounces)
	create_tween().tween_property(_pan, "position:y", 0.505, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	sound("mall_candy_lid", Vector3(0, 0.5, 0), -8.0, 0.7)
	var swing := create_tween()
	swing.tween_property(_needle, "rotation:z", 2.2 - clampf(ounces, 0.0, 16.6) / 16.0 * 4.4, 1.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await swing.finished
	_reading.text = "%.1f oz" % ounces
	_voice.speak("mall_east15/scale_" + _verdict(item, ounces))
	if item.id == &"candy_bag" and is_equal_approx(ounces, GOAL):
		ribbons += 1
		_pinned.visible_instance_count = mini(ribbons, 5)
		sound("mall_candy_win", Vector3(0, 0.4, 0), -4.0)
		Facts.put("mall_candy.half_pound", ribbons)
	elif item.id == &"candy_bag" and ounces > 0.0:
		Captions.say(self, "%.1f ounces. $%.2f." % [ounces, ounces * 0.35], 2.5)
	await get_tree().create_timer(3.0, false).timeout
	create_tween().tween_property(_pan, "position:y", 0.52, 0.3)
	create_tween().tween_property(_needle, "rotation:z", 2.2, 0.8).set_trans(Tween.TRANS_BACK)
	_reading.text = ""
	_busy = false


static func _verdict(item: Held, ounces: float) -> String:
	if item.id != &"candy_bag":
		return "other"
	if ounces <= 0.0:
		return "empty"
	if is_equal_approx(ounces, GOAL):
		return "exact"
	if absf(ounces - GOAL) < 0.55:
		return "close_over" if ounces > GOAL else "close_under"
	return "over" if ounces > GOAL else "under"
