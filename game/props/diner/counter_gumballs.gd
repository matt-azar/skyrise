extends Prop
## A gumball machine. Planets, one for a crank. No penny needed: the last customer
## left it turned.

const COLORS: Array[String] = ["#c4202b", "#f0c63a", "#2f9c95", "#ef8fa6", "#f4f1e8", "#4d86c9", "#e07a2c"]
const PLANETS: Array[String] = ["Mars. Cinnamon.", "The Sun. Lemon, and too much of it.", "Neptune. Spearmint.", "Venus. Bubble gum.", "The Moon. No taste at all.", "Earth. Blueberry, and salt.", "Jupiter. Orange, and it goes on for days."]

var taken := 0

var _knob: Node3D
var _ball: MeshInstance3D
var _take: Interactable
var _turn: Interactable
var _waiting := -1
var _busy := false


func _ready() -> void:
	remember()
	part(DinerCounterMesh.once("gumball machine", _build), Vector3.ZERO)
	_knob = pivot(Vector3(0, 0.74, 0.108))
	part(DinerCounterMesh.once("gumball knob", func(mesh: DinerCounterMesh) -> void:
		mesh.cylinder(0.026, 0.01, Vector3.ZERO, "chrome", Vector3(90, 0, 0), 20)
		mesh.rounded(Vector3(0.05, 0.012, 0.016), 0.005, Vector3(0, 0, 0.012), "chrome")), Vector3.ZERO, _knob)
	_turn = handle("Turn the crank", Vector3(0.12, 0.12, 0.08), _knob.position + Vector3(0, 0, 0.02), _crank)
	_ball = part(Shapes.sphere(Vector3.ONE * 0.022, Blocks.material("#ffffff r0.2"), 14), Vector3(0, 0.655, 0.125))
	_ball.hide()
	_take = handle("Take the gumball", Vector3(0.09, 0.07, 0.09), Vector3(0, 0.655, 0.125), _give)
	DinerHopStand.enable(_take, "")


static func _build(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.155, 0.01), Vector2(0.14, 0.03), Vector2(0.05, 0.06), Vector2(0.026, 0.1), Vector2(0.024, 0.5), Vector2(0.05, 0.56), Vector2(0.09, 0.59), Vector2(0, 0.59)], Vector3.ZERO, "#b81f2b r0.3", Vector3.ZERO, 28)
	mesh.lathe([Vector2(0, 0.59), Vector2(0.105, 0.59), Vector2(0.11, 0.6), Vector2(0.105, 0.62), Vector2(0.092, 0.7), Vector2(0.092, 0.78), Vector2(0.105, 0.83), Vector2(0.11, 0.85), Vector2(0.1, 0.862), Vector2(0, 0.862)], Vector3.ZERO, "#b81f2b r0.3", Vector3.ZERO, 28)
	mesh.lathe([Vector2(0.0915, 0.0), Vector2(0.0945, 0.003), Vector2(0.0945, 0.012), Vector2(0.0915, 0.015)], Vector3(0, 0.79, 0), "chrome", Vector3.ZERO, 28)
	mesh.add(Shapes.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.125, 0.03), Vector2(0.145, 0.08), Vector2(0.145, 0.13), Vector2(0.12, 0.185), Vector2(0.075, 0.215)]), null, 28), Vector3(0, 0.86, 0), "glass")
	mesh.lathe([Vector2(0.078, 0), Vector2(0.085, 0.004), Vector2(0.08, 0.02), Vector2(0.05, 0.05), Vector2(0.015, 0.062), Vector2(0.012, 0.075), Vector2(0.02, 0.088), Vector2(0.012, 0.1), Vector2(0, 0.102)], Vector3(0, 1.072, 0), "chrome", Vector3.ZERO, 24)
	mesh.rounded(Vector3(0.07, 0.035, 0.07), 0.008, Vector3(0, 0.632, 0.115), "chrome") # The chute
	mesh.box(Vector3(0.05, 0.004, 0.05), Vector3(0, 0.6505, 0.118), "#26282b r0.5")
	mesh.label("gum", Vector2(0.1, 0.067), Vector3(0, 0.83, 0.1085), Vector3(-10, 0, 0), 0.0)
	var chance := RandomNumberGenerator.new()
	chance.seed = 11
	for ring: int in 4: # Only the ones against the glass, and a heap on top
		var y := 0.03 + ring * 0.03
		var out: float = [0.095, 0.115, 0.123, 0.118][ring]
		var count := roundi(TAU * out / 0.025)
		for i: int in count:
			var angle := TAU * (i + 0.5 * (ring % 2)) / count
			mesh.ball(Vector3.ONE * 0.0235, Vector3(sin(angle) * out, 0.862 + y, cos(angle) * out), COLORS[chance.randi() % COLORS.size()] + " r0.2", Vector3.ZERO, 5)
	for i: int in 34:
		var out := 0.108 * sqrt((i + 0.5) / 34.0)
		mesh.ball(Vector3.ONE * 0.0235, Vector3(sin(i * 2.4) * out, 0.985 - out * 0.06 + 0.012 * (i % 2), cos(i * 2.4) * out), COLORS[chance.randi() % COLORS.size()] + " r0.2", Vector3.ZERO, 5)


func capture() -> Dictionary:
	return {"taken": taken}


func restore(state: Variant) -> void:
	taken = int((state as Dictionary).get("taken", 0))


func _crank(_player: Player) -> void:
	if _busy or _waiting >= 0:
		return
	_busy = true
	sound("diner_counter_crank", _knob.position, -6.0)
	var tween := create_tween()
	tween.tween_property(_knob, "rotation:z", _knob.rotation.z - TAU, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_waiting = randi() % COLORS.size()
		_ball.material_override = Blocks.material(COLORS[_waiting] + " r0.2")
		_ball.show()
		sound("diner_counter_gum", _ball.position, -8.0)
		_busy = false
		DinerHopStand.enable(_turn, "") # It hangs over the chute.
		DinerHopStand.enable(_take, "Take the gumball"))


func _give(player: Player) -> void:
	var which := _waiting
	_waiting = -1
	taken += 1
	_ball.hide()
	DinerHopStand.enable(_take, "")
	DinerHopStand.enable(_turn, "Turn the crank")
	var gum := Held.new(&"diner_gumball", "Gumball", Vector3.ONE * 0.024)
	var look := Blocks.add_mesh(gum, "Look", Shapes.sphere(Vector3.ONE * 0.024, Blocks.material(COLORS[which] + " r0.2"), 16), Vector3(0, 0.012, 0))
	look.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	gum.pose = Transform3D(Basis.IDENTITY, Vector3(0.08, -0.12, -0.28))
	gum.verb = "Chew"
	gum.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "diner_bite", Vector3(0, -0.1, -0.2), -16.0, 1.3)
		Captions.say(by, PLANETS[which], 3.5)
		Hands.of(by).discard()
	Hands.of(player).take(gum)
