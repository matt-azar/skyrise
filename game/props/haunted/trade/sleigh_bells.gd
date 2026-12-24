extends HauntedProp
## Bishop's harness on the wall, with a strap of bells to shake. He knows them.

var _strap: Node3D


func _ready() -> void:
	_strap = pivot(Vector3(0.8, 0.12, 0.14))
	rounded(Vector3(0.045, 0.62, 0.008), 0.003, Vector3(0, -0.31, 0), "#241610 r0.45", _strap)
	for i: int in 7:
		ball(0.028, Vector3(0, -0.08 - i * 0.08, 0.024), "haunted_brass", _strap)
		box(Vector3(0.04, 0.004, 0.003), Vector3(0, -0.085 - i * 0.08, 0.05), "#0a0806 r1", _strap)
	HauntedJoin.merge(_strap)
	handle("Shake the bells", Vector3(0.2, 0.7, 0.16), Vector3(0.8, -0.2, 0.15), func(_by: Player) -> void: shake())


func shake() -> void:
	sound("haunted_trade_bells", _strap.position, -5.0, randf_range(0.95, 1.05))
	var tween := create_tween()
	for i: int in 6:
		tween.tween_property(_strap, ^"rotation:z", (0.16 if i % 2 else -0.16) * (1.0 - i / 6.0), 0.09)
	tween.tween_property(_strap, ^"rotation:z", 0.0, 0.1)
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"harness_bells")
