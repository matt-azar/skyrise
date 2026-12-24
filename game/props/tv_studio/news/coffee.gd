extends Prop
## The newsroom coffee maker. The pot is always fresh.

const SIPS := 4

var _pot: Node3D
var _busy := false


func _ready() -> void:
	_pot = pivot(Vector3(0, 0.045, 0.03))
	lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.078, 0.05), Vector2(0.05, 0.115), Vector2(0.055, 0.13)], Vector3.ZERO, "#cfe0e0 r0.05 a0.35", _pot)
	lathe([Vector2(0.0, 0.004), Vector2(0.067, 0.004), Vector2(0.074, 0.05), Vector2(0.066, 0.075), Vector2(0.0, 0.075)], Vector3.ZERO, "#2a1509 r0.1", _pot)
	lathe([Vector2(0.056, 0.128), Vector2(0.058, 0.14), Vector2(0.0, 0.146)], Vector3.ZERO, "#c9652a r0.4", _pot)
	tube([Vector3(0.05, 0.125, 0), Vector3(0.115, 0.12, 0), Vector3(0.12, 0.05, 0), Vector3(0.078, 0.035, 0)], 0.009, "#17181a r0.4", _pot)
	box(Vector3(0.018, 0.006, 0.004), Vector3(0.07, 0.03, 0.127), "#ff5a2a g3")
	handle("Pour a coffee", Vector3(0.26, 0.4, 0.26), Vector3(0, 0.2, 0), _pour)


func _pour(player: Player) -> void:
	if _busy:
		return
	var hands := Hands.of(player)
	var mug: Held = hands.item if hands.item != null and hands.item.id == &"coffee_mug" else null
	if mug != null and int(mug.data.sips) >= SIPS:
		Captions.say(self, "It is full.")
		return
	_busy = true
	sound("tv_pour", Vector3(0, 0.1, 0.1), -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pot, "transform", Transform3D(Basis(Vector3.BACK, 0.75), Vector3(-0.02, 0.17, 0.13)), 0.35)
	tween.tween_interval(1.1)
	tween.tween_property(_pot, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0.03)), 0.35)
	await get_tree().create_timer(1.5, false).timeout
	_busy = false
	if not is_instance_valid(player):
		return
	if mug == null:
		mug = _mug()
		hands.take(mug)
	_fill(mug, SIPS)
	hands.describe()


func _mug() -> Held:
	var mug := Held.new(&"coffee_mug", "Coffee", Vector3(0.1, 0.1, 0.09))
	mug.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.2, -0.27, -0.45))
	lathe([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.041, 0.006), Vector2(0.041, 0.092), Vector2(0.036, 0.092), Vector2(0.036, 0.008), Vector2(0.0, 0.008)], Vector3.ZERO, "#e2d8c2 r0.3", mug)
	for band: Array in [[0.034, "#c9652a r0.4"], [0.045, "#c79a3a r0.4"], [0.056, "#2f6f73 r0.4"]]:
		cylinder(0.0415, 0.008, Vector3(0, band[0], 0), band[1], mug)
	tube([Vector3(0.039, 0.075, 0), Vector3(0.068, 0.07, 0), Vector3(0.068, 0.03, 0), Vector3(0.039, 0.022, 0)], 0.005, "#e2d8c2 r0.3", mug)
	var coffee := cylinder(0.0355, 0.004, Vector3(0, 0.08, 0), "#2a1509 r0.15", mug)
	coffee.name = "Coffee"
	mug.on_use = func(player: Player) -> void:
		if int(mug.data.sips) <= 0:
			return
		Sounds.play(mug, "slurp", Vector3.ZERO, -12.0, 1.1)
		_fill(mug, int(mug.data.sips) - 1)
		Hands.of(player).describe()
	return mug


static func _fill(mug: Held, sips: int) -> void:
	mug.data["sips"] = sips
	mug.title = "Coffee" if sips > 0 else "Empty mug"
	mug.verb = "Drink" if sips > 0 else ""
	var coffee := mug.get_node(^"Coffee") as Node3D
	coffee.position.y = 0.012 + 0.068 * sips / SIPS
	coffee.visible = sips > 0
