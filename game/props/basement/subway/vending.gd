extends Prop
## A cast iron machine that still drops chewing gum or chocolate, one cent.

const GOODS: Array[Array] = [["Spearmint", "#3f7a54 r0.6", "It has kept its flavor. It has kept all of it."], ["Licorice", "#231d1b r0.6", "Black, sweet and a little like tar."], ["Violet", "#6a4a86 r0.6", "It tastes the way a drawer smells."], ["Chocolate", "#5a3420 r0.6", "White at the edges, and perfectly good."]]


func _ready() -> void:
	for i: int in GOODS.size():
		var x := -0.18 + 0.12 * i
		for k: int in 5:
			box(Vector3(0.085, 0.022, 0.03), Vector3(x, 1.18 + k * 0.026, 0.09), GOODS[i][1])
		words(GOODS[i][0], 0.02, Vector3(x, 1.12, 0.132), Color("efe2bc"), "serif_bold")
		var knob := pivot(Vector3(x, 0.98, 0.135))
		var stem := cylinder(0.02, 0.05, Vector3.ZERO, "brass", knob)
		stem.rotation.x = PI / 2.0
		handle("Push for %s" % String(GOODS[i][0]).to_lower(), Vector3(0.11, 0.34, 0.12), Vector3(x, 1.07, 0.13), _vend.bind(i, knob))
	words("GUM & CHOCOLATE", 0.05, Vector3(0, 1.42, 0.132), Color("d9b45e"), "serif_bold")


func _vend(player: Player, which: int, knob: Node3D) -> void:
	var push := create_tween()
	push.tween_property(knob, ^"position:z", 0.1, 0.1)
	push.tween_property(knob, ^"position:z", 0.135, 0.25)
	sound("subway_coin", Vector3(0, 1.1, 0.1), -12.0)
	sound("subway_plunger", Vector3(0, 0.9, 0.1), -5.0)
	var item := Held.new(StringName("subway_sweet:%d" % which), String(GOODS[which][0]) + (" gum" if which < 3 else ""), Vector3(0.075, 0.02, 0.03))
	item.verb = "Eat" if which == 3 else "Chew"
	item.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0)), Vector3(0.18, -0.2, -0.38))
	var stick := MeshInstance3D.new()
	stick.mesh = Blocks.box_mesh(Vector3(0.075, 0.014, 0.024), GOODS[which][1])
	stick.position.y = 0.007
	item.add_child(stick)
	item.on_use = func(by: Player) -> void:
		Sounds.play(by, "subway_chew", Vector3.UP * 1.6, -10.0)
		Captions.say(by, GOODS[which][2])
		Hands.of(by).discard()
	Hands.of(player).take(item)
	fact("subway_vending")
