extends Prop
## The clock over the orchard door. Rome had none that struck, but the play has, so this one
## does. Whoever pulls the cord, it is always three.

const STROKES := 3

var is_striking := false
var heard := 0

var _hammer: Node3D


func _ready() -> void:
	var hand := pivot(Vector3(0, 0, 0.075))
	hand.rotation.z = -TAU * 3.0 / 12.0
	part(Shapes.prism(PackedVector2Array([Vector2(-0.012, -0.05), Vector2(0.012, -0.05), Vector2(0.008, 0.12), Vector2(0.02, 0.13), Vector2(0, 0.18), Vector2(-0.02, 0.13), Vector2(-0.008, 0.12)]), 0.006, Blocks.material("#34322f r0.6 m0.6")), Vector3.ZERO, hand)
	for i: int in 12:
		var way := -TAU * (i + 1) / 12.0
		words(["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i], 0.05, Vector3(-sin(way), cos(way), 0) * 0.215 + Vector3(0, 0, 0.066), Color("3a2a20"), "serif_bold").rotation.z = way
	_hammer = pivot(Vector3(0.13, 0.46, 0.0))
	cylinder(0.006, 0.13, Vector3(0, 0.05, 0), "#34322f r0.6 m0.6", _hammer)
	ball(0.022, Vector3(0, 0.115, 0), "#34322f r0.6 m0.6", _hammer)
	_hammer.rotation.z = -0.35
	handle("Pull the cord", Vector3(0.14, 0.42, 0.12), Vector3(0.24, -0.72, 0.05), func(_player: Player) -> void: strike())
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"brutus_strike":
				strike(true))


func strike(quietly := false) -> void:
	if is_striking:
		return
	is_striking = true
	sound("rome_brutus_whirr", Vector3.ZERO, -8.0)
	await get_tree().create_timer(1.1, false).timeout
	for i: int in STROKES:
		sound("rome_brutus_strike", Vector3(0, 0.45, 0), -4.0)
		var swing := create_tween()
		swing.tween_property(_hammer, ^"rotation:z", 0.25, 0.1)
		swing.tween_property(_hammer, ^"rotation:z", -0.35, 0.5)
		await get_tree().create_timer(1.6, false).timeout
	is_striking = false
	if not quietly:
		heard += 1
		Captions.say(self, ["Three. Rome had no clocks that struck, but nobody has told this one.", "Three again.", "It is always three."][mini(heard, 3) - 1])
