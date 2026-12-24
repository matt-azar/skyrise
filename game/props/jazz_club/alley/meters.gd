extends Prop
## Two electric meters. One turns for the neighbors. The Lull's runs whether or not anybody is here.

var _discs: Array[Node3D] = []


func _ready() -> void:
	for i: int in 2:
		var x := -0.12 + 0.24 * i
		var disc := pivot(Vector3(x, 1.4, 0.142))
		cylinder(0.042, 0.002, Vector3.ZERO, "#c9c8c4 r0.3 m1", disc)
		box(Vector3(0.012, 0.0025, 0.012), Vector3(0.036, 0, 0), "#a02a20 r0.5", disc)
		_discs.append(disc)
		words(["NEXT DOOR", "THE LULL"][i], 0.02, Vector3(x, 1.27, 0.123), Color("d9c9a0"), "sign")
	handle("Read the meters", Vector3(0.46, 0.4, 0.14), Vector3(0, 1.42, 0.09), func(_by: Player) -> void:
		Captions.say(self, "Next door: 00114. The Lull: 19471, and counting.", 4.0))
	var near := VisibleOnScreenEnabler3D.new()
	near.aabb = AABB(Vector3(-0.3, 1.2, 0), Vector3(0.6, 0.4, 0.2))
	add_child(near)


func _process(delta: float) -> void:
	_discs[0].rotation.y += delta * 0.35
	_discs[1].rotation.y += delta * 2.6
