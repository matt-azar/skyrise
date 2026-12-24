extends Prop
## A seltzer siphon. It tops up a glass, or wets the bar.

var _lever: Node3D
var _jet: MeshInstance3D
var _busy := false


func _ready() -> void:
	add_child(BarDrinks.one_bottle("siphon", Color("3f8f94"), -1, 0.8, 0.4))
	lathe([Vector2(0.0215, 0.222), Vector2(0.0225, 0.25), Vector2(0.018, 0.27), Vector2(0.008, 0.276), Vector2(0, 0.276)], Vector3.ZERO, "chrome")
	tube([Vector3(0, 0.258, 0.012), Vector3(0, 0.262, 0.06), Vector3(0, 0.252, 0.08), Vector3(0, 0.225, 0.085)], 0.0065, "chrome")
	_lever = pivot(Vector3(0, 0.272, -0.004))
	tube([Vector3.ZERO, Vector3(0, 0.02, 0.034), Vector3(0, 0.012, 0.066)], 0.005, "chrome", _lever)
	_jet = tube([Vector3(0, 0.225, 0.085), Vector3(0, 0.14, 0.1), Vector3(0, 0.0, 0.112)], 0.0035, "#e6f4f6 r0.05 a0.6")
	_jet.hide()
	handle("Squirt the siphon", Vector3(0.14, 0.31, 0.2), Vector3(0, 0.15, 0.02), func(player: Player) -> void: _squirt(player))


func _squirt(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("bowling_bar_siphon", Vector3(0, 0.25, 0.08), -6.0, randf_range(0.95, 1.05))
	_lever.rotation.x = 0.25
	var glass := BarDrinks.glass_in_hand(self)
	if glass != null and glass.room_left() > 0.2:
		var entry := BarDrinks.bottle("seltzer")
		glass.pour(Color(String(entry.tint)), float(entry.stops), minf(1.2, glass.room_left()))
		glass.stir()
		glass.fizz = 1.0
		glass.refresh()
		var item := Hands.carried(self)
		item.verb = "Sip"
		if item.id == &"glass":
			item.id = &"drink:"
			item.title = "Glass of seltzer"
		Hands.of(player).describe()
	else:
		_jet.show()
	await get_tree().create_timer(0.55, false).timeout
	_jet.hide()
	_lever.rotation.x = 0.0
	_busy = false
