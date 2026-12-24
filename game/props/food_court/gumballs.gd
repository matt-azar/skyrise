extends Prop
## A gumball machine that needs no coin.

const COLORS: Array[Array] = [["Red", "#d02020"], ["Yellow", "#f0c020"], ["Blue", "#2060d0"], ["Green", "#30a040"], ["White", "#f0f0ea"], ["Orange", "#f08020"], ["Pink", "#f080b0"], ["Gray", "#6c7078"]]
const FLAVORS: Dictionary[String, String] = {"Red": "cherry", "Yellow": "lemon", "Blue": "blueberry", "Green": "apple", "White": "mint", "Orange": "orange", "Pink": "bubble gum", "Gray": "licorice"}

var _knob: Node3D
var _busy := false


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var batches: Array[SurfaceTool] = []
	for color: Array in COLORS.slice(0, 7):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(String(color[1]) + " r0.2"))
		batches.append(tool)
	var one := Shapes.sphere(Vector3.ONE * 0.034, null, 10)
	for i: int in 170:
		var at := Vector3(random.randf_range(-1, 1), random.randf_range(-1, 0.25), random.randf_range(-1, 1))
		if at.length() > 0.98:
			at = at.normalized() * 0.98
		batches[i % 7].append_from(Shapes.loose(one), 0, Transform3D(Basis.IDENTITY, at * 0.168 + Vector3.UP * 1.17))
	for tool: SurfaceTool in batches:
		part(tool.commit(), Vector3.ZERO)
	_knob = pivot(Vector3(0, 0.88, 0.135))
	cylinder(0.035, 0.015, Vector3.ZERO, "chrome", _knob).rotation.x = PI / 2.0
	rounded(Vector3(0.075, 0.018, 0.018), 0.006, Vector3(0, 0, 0.014), "chrome", _knob)
	handle("Turn the knob", Vector3(0.3, 0.6, 0.1), Vector3(0, 0.95, 0.2), _turn)


func _turn(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("gumball", Vector3(0, 0.85, 0.1), -4.0)
	var tween := create_tween()
	tween.tween_property(_knob, "rotation:z", _knob.rotation.z - TAU, 0.6)
	await get_tree().create_timer(1.7, false).timeout
	_busy = false
	var color: Array = COLORS[7] if randf() < 0.08 else COLORS[randi() % 7]
	var gum := Held.new(&"gumball", String(color[0]) + " gumball", Vector3.ONE * 0.034)
	ball(0.017, Vector3(0, 0.017, 0), String(color[1]) + " r0.2", gum)
	gum.pose = Transform3D(Basis.IDENTITY, Vector3(0.14, -0.17, -0.4))
	gum.verb = "Chew"
	gum.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "bite", Vector3(0, -0.1, -0.2), -12.0, 0.8)
		Captions.say(self, "It tastes of %s." % String(FLAVORS[color[0]]))
		Hands.of(by).discard()
	Hands.of(player).take(gum)
