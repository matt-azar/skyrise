extends Prop
## A machine that sells pocket combs for a dime. The dime comes out of your tips, and
## if you have none, one is already waiting in the slot. It goes with the mirror.

const PRICE := 10
const COLORS: Array[String] = ["#17191d r0.25", "#c4202b r0.25", "#2f9f98 r0.25"]

var sold := 0

var _knob: Node3D
var _busy := false


func _ready() -> void:
	remember()
	part(DinerSignsBoard.piece("combs", 0.27), Vector3(0, 0.06, 0.122))
	_knob = pivot(Vector3(0.0, -0.2, 0.125))
	cylinder(0.032, 0.02, Vector3.ZERO, "#c3c8cb r0.28 m0.9", _knob).rotation.x = PI / 2.0
	rounded(Vector3(0.014, 0.062, 0.018), 0.005, Vector3(0, 0, 0.016), "#c3c8cb r0.28 m0.9", _knob)
	handle("Buy a comb, 10¢", Vector3(0.32, 0.62, 0.16), Vector3(0, 0, 0.09), _buy)


func _buy(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var diner := Diner.of(self)
	if diner != null and diner.tips() >= PRICE:
		diner.add_tip(-PRICE)
	else:
		Captions.say(self, "There is a dime in the slot already.")
	sound("diner_signs_coin", Vector3(0, -0.15, 0.12), -8.0)
	var tween := create_tween()
	tween.tween_property(_knob, "rotation:z", -TAU, 0.6).set_delay(0.35)
	await tween.finished
	_knob.rotation.z = 0.0
	sound("diner_signs_drop", Vector3(0, -0.28, 0.12), -8.0)
	Hands.of(player).take(comb(sold % COLORS.size()))
	sold += 1
	_busy = false


static func comb(color: int) -> Held:
	var held := Held.new(&"comb", "Pocket comb", Vector3(0.13, 0.03, 0.02))
	held.verb = "Comb your hair"
	held.data = {"color": color}
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "diner_signs_comb", Vector3.ZERO, -12.0)
		Captions.say(held, "There is a mirror in the restroom.")
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.126, 0.011, 0.004), 0.0018, Vector3(0, 0.022, 0), COLORS[color])
	for i: int in 30:
		made.box(Vector3(0.0022 if i > 12 else 0.0014, 0.018, 0.002), Vector3(-0.06 + i * 0.0041, 0.01, 0), COLORS[color])
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	held.add_child(node)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0.2)), Vector3(0.16, -0.2, -0.42))
	return held


func capture() -> Variant:
	return sold


func restore(state: Variant) -> void:
	sold = int(state)
