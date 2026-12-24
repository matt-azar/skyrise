extends Prop
## A wooden soldier with a lever in his back. The jaw works.

const Kit := preload("res://game/props/mall/magic/kit.gd")

@export var coat := "#a8282c r0.4"
@export var tall := 1.0

var cracked := 0

var _jaw: Node3D
var _busy := false


func _ready() -> void:
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 1.0 * tall, 0.1))
	var all := pivot(Vector3.ZERO)
	all.scale = Vector3.ONE * tall
	var join := Kit.Join.new()
	var gold := "#d8a848 r0.3 m0.6"
	var ink := "#17171c r0.3"
	var skin := "#f2cfae r0.45"
	join.cylinder(0.27, 0.09, Vector3(0, 0.045, 0), "#2c6a48 r0.4")
	join.cylinder(0.275, 0.016, Vector3(0, 0.085, 0), gold)
	for side: float in [-1.0, 1.0]:
		join.cylinder(0.07, 0.34, Vector3(side * 0.09, 0.25, 0), ink)
		join.ball(Vector3(0.14, 0.09, 0.22), Vector3(side * 0.09, 0.12, 0.05), ink)
		join.cylinder(0.066, 0.24, Vector3(side * 0.09, 0.53, 0), "#f6f0e4 r0.4")
		join.cylinder(0.052, 0.4, Vector3(side * 0.225, 0.86, 0), coat, Vector3(0, 0, side * 0.1))
		join.ball(Vector3.ONE * 0.1, Vector3(side * 0.245, 0.64, 0), "#f6f2ea r0.6")
		join.ball(Vector3(0.14, 0.09, 0.14), Vector3(side * 0.195, 1.08, 0), gold)
		join.cylinder(0.055, 0.03, Vector3(side * 0.24, 0.72, 0), gold)
	join.lathe([Vector2(0.19, 0.0), Vector2(0.2, 0.06), Vector2(0.15, 0.16), Vector2(0.17, 0.42), Vector2(0.12, 0.47), Vector2(0.0, 0.47)], Vector3(0, 0.62, 0), coat)
	join.cylinder(0.158, 0.05, Vector3(0, 0.78, 0), ink)
	join.box(Vector3(0.07, 0.06, 0.02), Vector3(0, 0.78, 0.16), gold)
	for i: int in 3:
		join.box(Vector3(0.18, 0.012, 0.01), Vector3(0, 0.88 + i * 0.06, 0.163 + i * 0.002), gold)
		for side: float in [-1.0, 1.0]:
			join.ball(Vector3.ONE * 0.026, Vector3(side * 0.09, 0.88 + i * 0.06, 0.15), gold)
	join.cylinder(0.125, 0.24, Vector3(0, 1.21, 0), skin)
	join.ball(Vector3(0.045, 0.07, 0.07), Vector3(0, 1.24, 0.125), skin)
	for side: float in [-1.0, 1.0]:
		join.ball(Vector3(0.045, 0.05, 0.02), Vector3(side * 0.05, 1.27, 0.115), "#fbf6ea r0.2")
		join.ball(Vector3(0.022, 0.026, 0.014), Vector3(side * 0.05, 1.27, 0.125), "#1c3a5a r0.1")
		join.box(Vector3(0.055, 0.014, 0.012), Vector3(side * 0.05, 1.312, 0.118), ink, Vector3(0, 0, -side * 0.22))
		join.tube([Vector3(side * 0.012, 1.196, 0.13), Vector3(side * 0.05, 1.186, 0.128), Vector3(side * 0.08, 1.205, 0.112)], 0.0125, "#f6f2ea r0.9", 6)
		join.ball(Vector3(0.03, 0.03, 0.014), Vector3(side * 0.085, 1.215, 0.094), "#e08a80 r0.5")
	for i: int in 5: # Teeth.
		join.box(Vector3(0.016, 0.018, 0.01), Vector3(-0.034 + i * 0.017, 1.165, 0.12), "#fbf8f0 r0.3")
	join.lathe([Vector2(0.135, 0.0), Vector2(0.135, 0.03), Vector2(0.125, 0.04), Vector2(0.145, 0.27), Vector2(0.14, 0.28), Vector2(0.0, 0.28)], Vector3(0, 1.33, 0), ink)
	join.cylinder(0.137, 0.022, Vector3(0, 1.35, 0), gold)
	join.ball(Vector3(0.08, 0.1, 0.02), Vector3(0, 1.48, 0.135), gold)
	join.ball(Vector3(0.05, 0.16, 0.05), Vector3(0, 1.66, 0.06), coat)
	for side: float in [-1.0, 1.0]:
		join.ball(Vector3(0.07, 0.17, 0.12), Vector3(side * 0.115, 1.2, -0.03), "#f6f2ea r1")
	part(join.done(), Vector3.ZERO, all).visibility_range_end = 0.0
	_jaw = pivot(Vector3(0, 1.17, -0.06), all)
	var chin := Kit.Join.new()
	chin.box(Vector3(0.095, 0.085, 0.09), Vector3(0, -0.05, 0.15), skin)
	chin.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.05), Vector2(0.05, 0.12), Vector2(0.0, 0.12)], Vector3(0, -0.2, 0.17), "#f6f2ea r1", 12)
	for i: int in 5:
		chin.box(Vector3(0.016, 0.016, 0.01), Vector3(-0.034 + i * 0.017, -0.004, 0.182), "#fbf8f0 r0.3")
	chin.box(Vector3(0.03, 0.03, 0.24), Vector3(0, -0.02, -0.16), "walnut")
	part(chin.done(), Vector3.ZERO, _jaw)
	handle("Crack a nut", Vector3(0.6, 1.5, 0.55) * tall, Vector3(0, 0.95, 0) * tall, func(_player: Player) -> void: crack())


func waved(_player: Player) -> void:
	crack()


func crack() -> void:
	if _busy:
		return
	_busy = true
	cracked += 1
	var mouth := Vector3(0, 1.16, 0.14) * tall
	var nut := ball(0.018, mouth + Vector3(0, 0.0, 0.03), "#a8743c r0.8")
	var tween := create_tween()
	tween.tween_property(_jaw, "rotation:x", 0.34, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.25)
	tween.tween_property(_jaw, "rotation:x", 0.0, 0.07)
	sound("creak", mouth, -18.0, 1.6)
	await tween.finished
	nut.queue_free()
	sound("crack", mouth, -4.0)
	Kit.sparkle(self, mouth + Vector3(0, 0, 0.05), Color("b0824a"), 10, 0.5)
	player_rumble()
	if cracked == 3:
		Captions.say(self, "He keeps the nuts.")
	await get_tree().create_timer(0.3, false).timeout
	_busy = false


func player_rumble() -> void:
	var player := Kit.player_of(self)
	if player == null or player.rumble > 0.0:
		return
	player.rumble = 0.004
	await get_tree().create_timer(0.12, false).timeout
	player.rumble = 0.0
