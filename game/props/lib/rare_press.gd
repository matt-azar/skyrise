extends LibRareBench
## A flower press. Lay a flower between the sheets, screw the lid down, wait, and
## take out something flat that will outlast you.

const FLOWERS: Array[String] = ["fern", "pansy", "cornflower", "buttercup", "ginkgo leaf"]
const LINES: Array[String] = [
	"A fern. They were here before flowers, and disapprove of them.", "A pansy, for thoughts. Someone in a play says so, and means it.",
	"A cornflower. The blue will hold for a hundred years if you keep the book shut.", "A buttercup. It is still a little bit yesterday.",
	"A ginkgo leaf, from a street tree. The tree is older than the idea of leaves."]
const TURNS := 1.0
const WAIT := 30.0 ## Seconds until it is dry.
const TOP := 0.92
const HINT := "[A] [D]  Choose a flower     [E]  Hold to turn the screw"
const TABLE := Vector2(0.0, 0.0)

enum Step { CHOOSE, SCREW, DRYING, READY }

var step := Step.CHOOSE
var flower := 0
var turned := 0.0
var _screw: Node3D
var _lid: Node3D
var _shown: Sprite3D
var _timer: Timer
var _take: Interactable
var _layer := 0
var _clicks := 0


func _ready() -> void:
	remember()
	surface = Transform3D(Basis.IDENTITY, Vector3(0, TOP, 0.02))
	set_up("Press a flower", HINT, Vector3(0.36, 0.3, 0.32), Vector3(0, TOP + 0.13, 0), Vector3(0.06, 1.42, 0.42), Vector3(0, TOP + 0.07, 0.0), 46.0)
	station_.wants_mouse = false
	work_light(Vector3(-0.2, 1.32, 0.2), 0.3, 1.2)
	var iron := "#4a6b60 r0.6 m0.4"
	part(Ironwork.join([[Ironwork.box(Vector3(0.3, 0.025, 0.24), 0.004, "#4a3220 r0.6"), Vector3(0, TOP + 0.0125, 0)], [Ironwork.box(Vector3(0.22, 0.02, 0.17), 0.0, "#d9c9a0 r0.95"), Vector3(0, TOP + 0.035, 0)],
		[Ironwork.rod(Vector3(-0.13, TOP + 0.02, 0), Vector3(-0.13, TOP + 0.27, 0), 0.009, iron), Vector3.ZERO], [Ironwork.rod(Vector3(0.13, TOP + 0.02, 0), Vector3(0.13, TOP + 0.27, 0), 0.009, iron), Vector3.ZERO],
		[Ironwork.box(Vector3(0.3, 0.03, 0.045), 0.008, iron), Vector3(0, TOP + 0.27, 0)]]), Vector3.ZERO)
	_lid = pivot(Vector3(0, TOP + 0.13, 0))
	part(Ironwork.join([[Ironwork.box(Vector3(0.23, 0.02, 0.18), 0.004, "#6b4327 r0.5"), Vector3.ZERO], [Ironwork.spun([Vector2(0, 0.01), Vector2(0.03, 0.01), Vector2(0.026, 0.02), Vector2(0, 0.02)], iron), Vector3.ZERO]]), Vector3.ZERO, _lid)
	_screw = pivot(Vector3(0, TOP + 0.15, 0))
	part(Ironwork.join([[Ironwork.rod(Vector3(0, 0, 0), Vector3(0, 0.19, 0), 0.0095, "lib_brass_loose"), Vector3.ZERO], [Ironwork.rod(Vector3(-0.085, 0.18, 0), Vector3(0.085, 0.18, 0), 0.006, iron), Vector3.ZERO],
		[Shapes.sphere(Vector3.ONE * 0.024, Blocks.material("lib_brass_loose"), 12), Vector3(-0.085, 0.18, 0)], [Shapes.sphere(Vector3.ONE * 0.024, Blocks.material("lib_brass_loose"), 12), Vector3(0.085, 0.18, 0)]]), Vector3.ZERO, _screw)
	_shown = _picture(0.15)
	_shown.position = Vector3(0, TOP + 0.047, 0)
	add_child(_shown)
	_take = handle("Take out the flower", Vector3(0.3, 0.1, 0.26), Vector3(0, TOP + 0.06, 0.03), _give)
	_layer = _take.collision_layer
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = WAIT
	_timer.timeout.connect(_dry)
	add_child(_timer)
	_show()


func capture() -> Dictionary:
	return {"step": step, "flower": flower}


func restore(state: Dictionary) -> void:
	flower = clampi(int(state.get("flower", 0)), 0, FLOWERS.size() - 1)
	step = clampi(int(state.get("step", 0)), 0, 3) as Step
	if step == Step.SCREW:
		step = Step.CHOOSE
	elif step == Step.DRYING: # It had all the time it needed.
		step = Step.READY
	turned = TURNS if step == Step.READY else 0.0
	_show()


func _picture(wide: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://art/grand_library/rare/flowers.png")
	sprite.region_enabled = true
	sprite.pixel_size = wide / 512.0
	sprite.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	sprite.shaded = true
	sprite.region_rect = Rect2(flower * 512, 0, 512, 512)
	return sprite


func _show() -> void:
	_shown.region_rect = Rect2(flower * 512, 0, 512, 512)
	_lid.position.y = TOP + lerpf(0.15, 0.057, turned)
	_screw.position.y = _lid.position.y + 0.02
	_screw.rotation.y = turned * TAU * 3.0
	_take.collision_layer = _layer if step == Step.READY else 0


func choose(way: int) -> void:
	if step > Step.SCREW:
		Captions.say(self, "There is one in there already, thinking it over." if step == Step.DRYING else "It is done. Step back, and take it out.", 3.0)
		return
	flower = posmod(flower + way, FLOWERS.size())
	turned = 0.0
	step = Step.CHOOSE
	sound("lib_rare_parchment", Vector3(0, TOP, 0), -16.0, 1.5)
	Captions.say(self, "A %s." % FLOWERS[flower], 2.0)
	_show()


## Turns the screw for a stretch of time.
func screw(delta: float) -> void:
	if step > Step.SCREW:
		return
	step = Step.SCREW
	turned = minf(turned + delta * 0.45, TURNS)
	if int(turned * 6.0) != _clicks:
		_clicks = int(turned * 6.0)
		sound("lib_rare_press", Vector3(0, TOP + 0.2, 0), -12.0, 0.9 + turned * 0.2)
	if turned >= TURNS:
		step = Step.DRYING
		_timer.start()
		Captions.say(self, "Tight. Now leave it alone. That is the hard part.", 4.0)
	_show()


func _dry() -> void:
	step = Step.READY
	_show()


func _started() -> void:
	if step >= Step.DRYING:
		choose(0)
	else:
		Captions.say(self, "A bowl of things from other people's window boxes. Choose one.", 3.5)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		choose(1)
	elif event.is_action_pressed(&"left"):
		choose(-1)


func _work(delta: float, held: bool) -> void:
	if held:
		screw(delta)


func _give(player: Player) -> void:
	var held := Held.new(&"rare_flower", "A pressed %s" % FLOWERS[flower], Vector3(0.09, 0.004, 0.15))
	held.data = {"flower": flower}
	held.verb = "Look at it"
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(64), deg_to_rad(-10), 0)), Vector3(0.15, -0.12, -0.38))
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(0.1, 0.002, 0.15), "#e4d9bd r0.95")
	held.add_child(card)
	var shape := _picture(0.09)
	shape.position.y = 0.004
	held.add_child(shape)
	var line := LINES[flower]
	held.on_use = func(reader: Player) -> void: Captions.say(reader, line, 5.0)
	Hands.of(player).take(held)
	sound("lib_rare_parchment", Vector3(0, TOP, 0), -8.0, 1.3)
	Captions.say(self, line, 5.0)
	step = Step.CHOOSE
	turned = 0.0
	_show()
