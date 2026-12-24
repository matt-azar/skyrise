extends Prop
## Five pegs for five lost gloves, over a drawer that opens when all are home.

var home: Array[int] = []

var _pegs: Array[Node3D] = []
var _drawer: Node3D


func _ready() -> void:
	remember()
	for i: int in 5:
		var x := -0.5 + 0.25 * i
		var peg := cylinder(0.012, 0.1, Vector3(x, 0.16, 0.08), "brass")
		peg.rotation.x = PI / 2.0
		var hung := pivot(Vector3(x, 0.06, 0.07))
		hung.rotation.x = PI / 2.0
		SubwayGlove.build(i, hung)
		hung.visible = false
		_pegs.append(hung)
	words("GLOVES, LEFT", 0.05, Vector3(0, 0.27, 0.031), Color("d9b45e"), "serif_bold")
	handle("Hang up a glove", Vector3(1.3, 0.55, 0.16), Vector3(0, 0.08, 0.1), _hang)
	_drawer = pivot(Vector3(0, -0.32, 0.12))
	box(Vector3(0.5, 0.14, 0.02), Vector3.ZERO, "subway_varnish", _drawer)
	box(Vector3(0.46, 0.01, 0.26), Vector3(0, -0.05, -0.13), "subway_varnish", _drawer)
	ball(0.018, Vector3(0, 0, 0.02), "brass", _drawer)
	var right := pivot(Vector3(0, -0.045, -0.1), _drawer)
	right.scale.x = -1.0
	SubwayGlove.build(4, right)
	handle("Open the drawer", Vector3(0.52, 0.16, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		if home.size() == 5:
			Captions.say(self, "One right glove, white cotton. It has been waiting for the others.")
		else:
			sound("subway_lever_stuck", _drawer.position, -14.0, 1.3)
			Captions.say(self, "Locked. The pegs above it lean a little, as if they wanted weight."), _drawer)
	FloorManager.when_complete(_show.bind(true))


func capture() -> Variant:
	return home.duplicate()


func restore(state: Variant) -> void:
	home.clear()
	for number: Variant in state as Array:
		home.append(int(number))
	_show(true)


func _hang(player: Player) -> void:
	if not Hands.has(self, "subway_glove"):
		Captions.say(self, "%s of the five are home." % ["None", "One", "Two", "Three", "Four", "All"][home.size()])
		return
	var number := String(Hands.carried(self).id).get_slice(":", 1).to_int()
	Hands.of(player).discard()
	if not home.has(number):
		home.append(number)
	sound("click", Vector3(0, 0.1, 0.1), -10.0, 0.8)
	_show(false)
	fact("subway_glove_%d" % number)
	if home.size() == 5:
		await get_tree().create_timer(0.8).timeout
		if is_inside_tree():
			sound("drawer_open", _drawer.position, -6.0)
			Captions.say(self, "Under the pegs, the drawer slides open.")


func _show(at_once: bool) -> void:
	if not is_inside_tree():
		return
	for i: int in 5:
		_pegs[i].visible = home.has(i)
	for node: Node in get_tree().get_nodes_in_group(&"subway_gloves"):
		var glove := node as SubwayGlove
		if home.has(glove.which) or (at_once and Hands.has(self, "subway_glove:%d" % glove.which)):
			glove.show_it(false)
	var out := 0.34 if home.size() == 5 else 0.12
	if at_once:
		_drawer.position.z = out
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer, ^"position:z", out, 0.9)
