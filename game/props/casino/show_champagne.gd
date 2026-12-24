class_name CasinoShowChampagne
extends Prop
## The waiter's station at the back of the showroom: champagne to open and pour. The bottle
## is never empty. The front is +Z.

var _busy := false


func _ready() -> void:
	handle("Open the champagne", Vector3(0.75, 0.5, 0.35), Vector3(-0.57, 1.18, 0), func(_player: Player) -> void: pour())


func pour() -> void:
	if _busy:
		return
	_busy = true
	sound("hotel_cork", Vector3(-0.57, 1.3, 0), 0.0)
	var cork := cylinder(0.012, 0.03, Vector3(-0.42, 1.4, 0.05), "#c9a878 r0.9")
	var tween := create_tween()
	tween.tween_property(cork, "position", Vector3(-0.1, 2.5, 0.9), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(cork, "position", Vector3(0.2, 0.02, 1.7), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void: cork.visible = false)
	await get_tree().create_timer(0.7, false).timeout
	sound("hotel_pour", Vector3(-0.3, 1.0, 0.1), -4.0)
	await get_tree().create_timer(1.0, false).timeout
	cork.queue_free()
	var glass := Held.new(&"champagne", "Champagne", Vector3(0.06, 0.2, 0.06))
	part(Shapes.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.005, 0.008), Vector2(0.005, 0.09), Vector2(0.022, 0.12), Vector2(0.026, 0.2)]), Blocks.material("#dfeaf0 r0.05 a0.35"), 12), Vector3.ZERO, glass)
	var wine := part(Shapes.lathe(PackedVector2Array([Vector2(0.006, 0.095), Vector2(0.02, 0.12), Vector2(0.023, 0.175), Vector2(0.0001, 0.175)]), Blocks.material("#f0cf78 r0.1 g0.25"), 12), Vector3.ZERO, glass)
	glass.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.32, -0.5))
	glass.verb = "Drink"
	glass.on_use = func(player: Player) -> void:
		if not wine.visible:
			return
		Sounds.play(player, "hotel_clink", Vector3.ZERO, -12.0)
		Captions.say(player, "Cold, dry, and exactly as old as it was in 1962.", 3.0)
		wine.visible = false
		glass.title = "Empty glass"
		glass.verb = ""
		Hands.of(player).describe()
	var visitor := get_tree().get_first_node_in_group(&"player") as Player
	if visitor != null and visitor.global_position.distance_to(global_position) < 4.0:
		Hands.of(visitor).take(glass)
	else:
		glass.queue_free()
	_busy = false
