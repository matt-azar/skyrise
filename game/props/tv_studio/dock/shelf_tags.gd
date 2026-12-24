extends Prop
## The labels on the edges of the prop store's shelves.

const TAGS: Array[Array] = [
	[-0.8, 1, "FOOD, FALSE"], [0.1, 1, "CAKE, 11 WEDDINGS"], [0.85, 1, "GLASS, SUGAR"], [-0.8, 0, "BOTTLES: SMASH ONLY"], [0.55, 0, "THUNDER, SPARE"],
	[-0.75, 2, "CLOCKS (ALL 5:59)"], [0.1, 2, "HATS, LOST"], [0.8, 2, "KEYS, NO DOORS"],
]


func _ready() -> void:
	for tag: Array in TAGS:
		var y := 0.12 + int(tag[1]) * 0.76 - 0.013
		box(Vector3(0.36, 0.045, 0.003), Vector3(tag[0], y, 0.2765), "#e2d8c2 r0.8")
		words(tag[2], 0.026, Vector3(tag[0], y, 0.279), Color("14213d"), "typed")
	# Boxes and clocks that never leave their shelves.
	for i: int in 3:
		var clock := pivot(Vector3(-0.98 + i * 0.27, 1.772, 0.05 - 0.04 * (i % 2)))
		AtticKit.lathe(clock, [Vector2(0.095, 0), Vector2(0.1, 0.02), Vector2(0.1, 0.06), Vector2(0, 0.062)], Vector3(0, 0, -0.04), ["#a8482c r0.4", "#b08a45 r0.3 m1", "#2f6f73 r0.4"][i], Vector3(PI / 2.0, 0, 0))
		AtticKit.lathe(clock, [Vector2(0.084, 0.0), Vector2(0, 0.001)], Vector3(0, 0, 0.023), AtticKit.CREAM, Vector3(PI / 2.0, 0, 0))
		AtticKit.box(clock, Vector3(0.008, 0.042, 0.002), Vector3(0, -0.018, 0.026), AtticKit.NAVY)
		AtticKit.box(clock, Vector3(0.006, 0.066, 0.002), Vector3(-0.003, 0.03, 0.027), AtticKit.NAVY, Vector3(0, 0, 0.105))
		AtticKit.fuse(clock)
	var hats := pivot(Vector3(0.1, 1.675, 0))
	AtticKit.lathe(hats, [Vector2(0.17, 0), Vector2(0.172, 0.008), Vector2(0.095, 0.014), Vector2(0.09, 0.15), Vector2(0, 0.155)], Vector3(-0.1, 0, 0), "#1c1d22 r0.6")
	AtticKit.lathe(hats, [Vector2(0.15, 0), Vector2(0.152, 0.008), Vector2(0.09, 0.02), Vector2(0.085, 0.09), Vector2(0.04, 0.12), Vector2(0, 0.115)], Vector3(0.22, 0, 0.03), "#8a5a34 r0.9")
	AtticKit.lathe(hats, [Vector2(0.0915, 0.02), Vector2(0.0925, 0.05)], Vector3(0.22, 0, 0.03), AtticKit.ORANGE)
	AtticKit.fuse(hats)
	var boxes := pivot(Vector3(0, 0, 0))
	AtticKit.rounded(boxes, Vector3(0.42, 0.24, 0.34), 0.006, Vector3(0.8, 1.795, 0), "#b08a5c r0.95")
	AtticKit.rounded(boxes, Vector3(0.7, 0.42, 0.42), 0.01, Vector3(0.65, 0.365, 0), "#5b5e63 r0.4 m0.7")
	for i: int in 4:
		AtticKit.box(boxes, Vector3(0.62, 0.012, 0.01), Vector3(0.65, 0.25 + i * 0.075, 0.212), "#3a3d42 r0.4 m0.7")
	AtticKit.fuse(boxes)
	handle("Shake the thunder", Vector3(0.7, 0.42, 0.1), Vector3(0.65, 0.365, 0.24), func(_by: Player) -> void:
		sound("tv_attic_thunder", Vector3(0.65, 0.4, 0.2), 0.0, randf_range(0.85, 1.1))
		create_tween().tween_property(boxes, "position:x", 0.0, 0.5).from(0.012).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
