class_name LullBackVanity
extends "res://game/props/tv_studio/dressing/mirror_desk.gd"
## The star's vanity: bulbs round a mirror to write on, drawers with things in them, powder,
## scent and false lashes.

const FINDS: Array[String] = [
	"Hairpins, a hundred at least, and one brass key that fits nothing in this room.",
	"Gloves, in pairs, and one that isn’t.",
	"Telegrams, tied with a garter: BREAK A LEG. BREAK THE OTHER.",
	"Sheet music. “The Lull,” with a fourth verse in pencil. It’s only one word, and it’s been rubbed out.",
	"A sewing kit, a corn plaster and a bus schedule. This is what glamour is made of.",
	"Tuesday’s drawer. A folded towel, a new cake of soap, a clean glass. It’s all set out for somebody.",
]
const DRAWERS: Array[Vector3] = [Vector3(-0.52, 0.56, 0.0), Vector3(-0.52, 0.37, 0.0), Vector3(-0.52, 0.18, 0.0), Vector3(0.52, 0.56, 0.0), Vector3(0.52, 0.37, 0.0), Vector3(0.52, 0.18, 0.0)]
const FACE := 0.235

var _pulls: Array[LullBackOpener] = []
var _puff: Node3D
var _cloud: CPUParticles3D
var _mist: CPUParticles3D
var _powdered := 0


func _init() -> void:
	glass = Vector2(1.0, 0.86)
	middle = Vector3(0, 1.36, -0.2)
	lit = true
	glow = 1.0


func _make_mirror() -> TvMirror:
	var made := LullBackMirror.new()
	made.size = glass
	return made


func _ready() -> void:
	super()
	for i: int in DRAWERS.size():
		_drawer(i)
	_powder()
	_scent()
	_lashes()


func _drawer(i: int) -> void:
	var home := DRAWERS[i] + Vector3(0, 0, FACE)
	var slide := pivot(home)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.33, 0.175, 0.018), 0.005, Vector3(0, 0, 0.009), "#dccfae r0.35")
	made.box(Vector3(0.27, 0.115, 0.002), Vector3(0, 0, 0.0185), "#e9dfc6 r0.35")
	made.box(Vector3(0.3, 0.008, 0.36), Vector3(0, -0.07, -0.18), "#7a5a3a r0.8")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.008, 0.12, 0.36), Vector3(side * 0.146, -0.015, -0.18), "#7a5a3a r0.8")
	made.box(Vector3(0.3, 0.12, 0.008), Vector3(0, -0.015, -0.356), "#7a5a3a r0.8")
	made.ball(Vector3(0.028, 0.028, 0.022), Vector3(0, 0, 0.032), "#b8924e r0.32 m0.9", Vector3.ZERO, 12)
	match i:
		0:
			for n: int in 9:
				made.tube([Vector3(-0.1 + n * 0.024, -0.062, -0.1 - 0.02 * (n % 3)), Vector3(-0.09 + n * 0.024, -0.062, -0.15 - 0.013 * (n % 4))], 0.0012, "#17151a r0.3 m0.5", 4)
			made.cylinder(0.05, 0.02, Vector3(0.08, -0.056, -0.27), "#d9694f r0.5", Vector3.ZERO, 20)
		1:
			for n: int in 3:
				made.rounded(Vector3(0.075, 0.012, 0.23), 0.005, Vector3(-0.09 + n * 0.085, -0.058, -0.17), ["#e6dabd r0.7", "#131117 r0.7", "#d9694f r0.7"][n], Vector3(0, n * 4 - 4, 0))
		2:
			for n: int in 4:
				made.box(Vector3(0.19, 0.004, 0.12), Vector3(0.01 * (n % 2), -0.062 + n * 0.005, -0.16), "#e3c98a r0.9", Vector3(0, n * 3 - 4, 0))
			made.box(Vector3(0.012, 0.024, 0.125), Vector3(0, -0.055, -0.16), "#d9694f r0.6")
		3:
			made.box(Vector3(0.21, 0.01, 0.28), Vector3(0, -0.06, -0.18), "#e9e2cc r0.9")
			for n: int in 5:
				made.box(Vector3(0.17, 0.0006, 0.004), Vector3(0, -0.0546, -0.08 - n * 0.045), "#3a3630 r0.9")
		4:
			for n: int in 6:
				made.cylinder(0.012, 0.028, Vector3(-0.1 + n * 0.036, -0.05, -0.13), ["#18203f r0.6", "#d9694f r0.6", "#e6dabd r0.6", "#b56a42 r0.4 m0.6", "#131117 r0.6", "#7a2430 r0.6"][n], Vector3.ZERO, 12)
			made.box(Vector3(0.12, 0.003, 0.09), Vector3(0.04, -0.062, -0.26), "#b9c4b0 r0.9", Vector3(0, 12, 0))
		5:
			for n: int in 3:
				made.rounded(Vector3(0.15, 0.016, 0.13), 0.006, Vector3(-0.06, -0.056 + n * 0.015, -0.17), "#f2eee4 r1")
			made.rounded(Vector3(0.05, 0.022, 0.036), 0.008, Vector3(0.09, -0.053, -0.12), "#cfe0d4 r0.5")
			made.lathe([Vector2(0.024, 0), Vector2(0.03, 0.085), Vector2(0.028, 0.085), Vector2(0.022, 0.004), Vector2(0, 0.004)], Vector3(0.09, -0.066, -0.22), "#dfeaea r0.05 a0.4")
	part(made.build(), Vector3.ZERO, slide)
	var pull := LullBackOpener.new()
	pull.words = ["Open the drawer", "Close the drawer"]
	pull.noises = ["hotel_slide", "hotel_slide"]
	pull.home = self
	pull.pose = func(t: float) -> void: slide.position.z = home.z + t * 0.26
	pull.position = Vector3(0, 0, 0.02)
	slide.add_child(pull)
	Blocks.add_shape(pull, "Shape", Vector3(0.33, 0.175, 0.05), Vector3.ZERO)
	pull.turn(false, true)
	pull.used.connect(func(_player: Player) -> void:
		if pull.is_open:
			Captions.say(self, FINDS[i]))
	_pulls.append(pull)


func _powder() -> void:
	var at := Vector3(-0.4, 0.76, 0.1)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.046, 0), Vector2(0.05, 0.004), Vector2(0.05, 0.04), Vector2(0.046, 0.04), Vector2(0.046, 0.03), Vector2(0, 0.03)], at, "#d9a08c r0.4", Vector3.ZERO, 24)
	made.lathe([Vector2(0.05, 0), Vector2(0.052, 0.004), Vector2(0.052, 0.014), Vector2(0.02, 0.02), Vector2(0, 0.021)], at + Vector3(-0.075, 0, 0.07), "#d9a08c r0.4", Vector3.ZERO, 24)
	part(made.build(), Vector3.ZERO)
	_puff = pivot(at + Vector3(0, 0.032, 0))
	ball(0.03, Vector3(0, 0.008, 0), "#f2e4da r1", _puff).scale.y = 0.45
	ball(0.008, Vector3(0, 0.024, 0), "#d9694f r0.6", _puff)
	_cloud = _spray(26, 0.5, "#f2dccb", 0.012, 1.6)
	_cloud.position = at + Vector3(0, 0.09, 0)
	handle("Powder your nose", Vector3(0.15, 0.1, 0.16), at + Vector3(-0.02, 0.04, 0.02), func(_player: Player) -> void:
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		for i: int in 3:
			tween.tween_property(_puff, "position", at + Vector3(0, 0.1, 0.03), 0.12)
			tween.tween_property(_puff, "position", at + Vector3(0, 0.032, 0), 0.12)
		_cloud.restart()
		sound("tv_makeup_puff", at, -10.0)
		_powdered += 1
		Captions.say(self, ["It smells of violets and other people’s birthdays.", "Now you look like someone about to be announced.", "That’s plenty."][mini(_powdered - 1, 2)]))


func _scent() -> void:
	var at := Vector3(0.4, 0.76, 0.12)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.02, 0), Vector2(0.034, 0.012), Vector2(0.036, 0.036), Vector2(0.018, 0.056), Vector2(0.009, 0.06), Vector2(0.009, 0.066), Vector2(0, 0.066)], at, "#7fa0c8 r0.05 m0.2", Vector3.ZERO, 8)
	made.cylinder(0.01, 0.02, at + Vector3(0, 0.074, 0), "#b8924e r0.32 m0.9", Vector3.ZERO, 14)
	made.tube([at + Vector3(0, 0.076, 0), at + Vector3(-0.022, 0.078, 0.004)], 0.0035, "#b8924e r0.32 m0.9", 8)
	made.tube([at + Vector3(0.006, 0.076, 0), at + Vector3(0.04, 0.07, 0.02), at + Vector3(0.058, 0.03, 0.045)], 0.0025, "#d9694f r0.8", 6)
	part(made.build(), Vector3.ZERO)
	var bulb := pivot(at + Vector3(0.066, 0.018, 0.055))
	ball(0.018, Vector3.ZERO, "#d9694f r0.8", bulb)
	_mist = _spray(30, 0.35, "#dfe9f2", 0.007, 0.9)
	_mist.position = at + Vector3(-0.03, 0.08, 0.005)
	_mist.direction = Vector3(-1, 0.3, 0.4)
	_mist.initial_velocity_min = 0.35
	_mist.initial_velocity_max = 0.6
	handle("Try the scent", Vector3(0.18, 0.12, 0.14), at + Vector3(0.02, 0.05, 0.02), func(_player: Player) -> void:
		var tween := create_tween()
		tween.tween_property(bulb, "scale", Vector3(0.7, 0.8, 0.7), 0.07)
		tween.tween_property(bulb, "scale", Vector3.ONE, 0.2)
		_mist.restart()
		sound("tv_makeup_spray", at, -10.0)
		Captions.say(self, "Orange flower, then smoke, then somebody just leaving the room."))


func _lashes() -> void:
	var at := Vector3(0.16, 0.763, 0.17)
	box(Vector3(0.09, 0.008, 0.055), at, "#18203f r0.4")
	var strips: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var strip := pivot(at + Vector3(side * 0.022, 0.006, 0))
		var made := BowlingAssembly.new()
		for n: int in 11:
			var a := (n - 5) * 0.2
			made.tube([Vector3(sin(a) * 0.014, 0, 0.006 - cos(a) * 0.006), Vector3(sin(a) * 0.022, 0.005, -0.004 - cos(a) * 0.012)], 0.0005, "#0e0d10 r0.6", 3)
		part(made.build(), Vector3.ZERO, strip)
		strips.append(strip)
	handle("Try the false lashes", Vector3(0.12, 0.06, 0.08), at + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		for i: int in 2:
			var tween := create_tween()
			tween.tween_property(strips[i], "rotation:x", -0.7, 0.09)
			tween.tween_property(strips[i], "rotation:x", 0.0, 0.16)
		Captions.say(self, "One each side. You bat them. Something in the case bats back."))


func _spray(many: int, life: float, paint: String, size: float, spread: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.amount = many
	made.lifetime = life + 0.8
	made.one_shot = true
	made.emitting = false
	made.explosiveness = 0.85
	made.spread = 50.0 * spread
	made.gravity = Vector3(0, -0.06, 0)
	made.initial_velocity_min = 0.05
	made.initial_velocity_max = 0.2
	made.direction = Vector3.UP
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * size
	var haze := StandardMaterial3D.new()
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(paint, 0.35)
	dot.material = haze
	made.mesh = dot
	add_child(made)
	return made


func capture() -> Variant:
	var state: Dictionary = super()
	state["open"] = _pulls.map(func(one: LullBackOpener) -> bool: return one.is_open)
	return state


func restore(state: Variant) -> void:
	super(state)
	var open: Array = (state as Dictionary).get("open", [])
	for i: int in mini(open.size(), _pulls.size()):
		_pulls[i].turn(bool(open[i]), true)
