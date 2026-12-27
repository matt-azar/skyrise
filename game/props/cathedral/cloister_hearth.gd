extends Prop
## The sacristy's small fire, and the long irons that bake altar bread in it, two at a time. One wafer is
## stamped with a cross and the other with IHS, for the name of Jesus. They take about five seconds.

const FIRE := Vector3(0, 0.36, 0.27)
const TABLE := Vector3(0.6, 1.58, 0.47) # The end of the hood's shelf
const EARLY := 3.6
const LATE := 7.0
const MOST := 12

var done := 0 # Good wafers in the dish

var _irons: Node3D
var _upper: Node3D
var _flames: Array[ShaderMaterial] = []
var _glow: OmniLight3D
var _fire: AudioStreamPlayer3D
var _smoke: CPUParticles3D
var _dish: Array[Node3D] = []
var _use: Interactable
var _stage := 0 # Empty, batter in, in the fire
var _baked := 0.0
var _time := 0.0
var _near := false


func _ready() -> void:
	remember()
	_flames = HotelFlames.lay(self, FIRE + Vector3(0, -0.12, -0.02), Vector2(0.62, 0.52))
	_glow = lamp(FIRE + Vector3(0, 0.25, 0.45), Color("ff9a4a"), 0.6, 4.0)
	_fire = loop("loop_fire", FIRE, -16.0, 7.0)
	# The irons lie in a rest beside the fire, their plates over it when in use.
	_irons = pivot(Vector3(0.36, 0.62, 0.72))
	part(LibThings.mesh("cloister_irons", "lower", "cathedral"), Vector3.ZERO, _irons)
	_upper = pivot(Vector3(0, 0.0135, 0.125), _irons)
	part(LibThings.mesh("cloister_irons", "upper", "cathedral"), Vector3(0, 0, -0.125), _upper)
	var rest := BowlingAssembly.new()
	rest.tube([Vector3(0.36, 0.08, 0.62), Vector3(0.36, 0.59, 0.62), Vector3(0.33, 0.62, 0.62)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.59, 0.62), Vector3(0.39, 0.62, 0.62)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.08, 0.84), Vector3(0.36, 0.59, 0.84), Vector3(0.33, 0.62, 0.84)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.59, 0.84), Vector3(0.39, 0.62, 0.84)], 0.009, CathedralCloister.IRON)
	rest.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.12, 0.018), Vector2(0.117, 0.021), Vector2(0.07, 0.006), Vector2(0, 0.006)], TABLE, "#b9bcc2 r0.25 m0.9", Vector3.ZERO, 26)
	part(rest.build(), Vector3.ZERO)
	for i: int in MOST:
		var wafer := part(_wafer(i % 2), TABLE + Vector3(0.05 * cos(i * 2.4), 0.009 + i * 0.0042, 0.04 * sin(i * 2.4)))
		wafer.rotation.y = i * 1.1
		wafer.hide()
		_dish.append(wafer)
	_smoke = CathedralCloister.smoke(10)
	_smoke.position = FIRE + Vector3(0, 0.15, 0.1)
	add_child(_smoke)
	_use = handle("", Vector3(0.36, 0.34, 0.7), Vector3(0.36, 0.7, 0.74), _work)
	handle("Taste a broken wafer", Vector3(0.28, 0.2, 0.24), TABLE + Vector3(0, 0.06, 0), _eat)
	handle("Warm your hands", Vector3(0.5, 0.45, 0.2), FIRE + Vector3(-0.12, 0.05, 0.25), func(_player: Player) -> void:
		Captions.say(self, "The fire is warm."))
	_ask()


## A thin round of bread with a cross or the letters IHS raised on it.
static func _wafer(kind: int) -> Mesh:
	const PALE := "#e9dcb6 r0.9"
	const DARK := "#cdae74 r0.9"
	var made := BowlingAssembly.new()
	made.cylinder(0.034, 0.003, Vector3.ZERO, PALE, Vector3.ZERO, 28)
	made.lathe([Vector2(0.029, 0), Vector2(0.0305, 0), Vector2(0.0305, 0.0008), Vector2(0.029, 0.0008)], Vector3(0, 0.0015, 0), DARK, Vector3.ZERO, 28)
	if kind == 0:
		made.box(Vector3(0.004, 0.0009, 0.042), Vector3(0, 0.0018, 0), DARK)
		made.box(Vector3(0.028, 0.0009, 0.004), Vector3(0, 0.0018, -0.006), DARK)
	else:
		for x: float in [-0.015, -0.0055, 0.0055]:
			made.box(Vector3(0.0024, 0.0009, 0.02), Vector3(x, 0.0018, 0.002), DARK)
		made.box(Vector3(0.011, 0.0009, 0.0024), Vector3(0, 0.0018, 0.002), DARK)
		made.box(Vector3(0.0024, 0.0009, 0.012), Vector3(0, 0.0018, -0.013), DARK)
		made.box(Vector3(0.009, 0.0009, 0.0022), Vector3(0, 0.0018, -0.015), DARK)
		for row: int in 3: # S
			made.box(Vector3(0.0075, 0.0009, 0.0022), Vector3(0.0155, 0.0018, 0.002 + (row - 1) * 0.0088), DARK)
		made.box(Vector3(0.0022, 0.0009, 0.0088), Vector3(0.0128, 0.0018, -0.0024), DARK)
		made.box(Vector3(0.0022, 0.0009, 0.0088), Vector3(0.0182, 0.0018, 0.0064), DARK)
	return made.build()


func _ask() -> void:
	_use.prompt = ["Pour batter in the irons", "Close the irons and hold them in the fire", "Open the irons"][_stage]


func _work(_player: Player) -> void:
	match _stage:
		0:
			_stage = 1
			sound("greenhouse_pour", Vector3(0.36, 0.7, 0.7), -18.0, 1.5)
			create_tween().tween_property(_upper, ^"rotation:x", 0.75, 0.25)
			Captions.say(self, "The batter is only flour and water.")
		1:
			_stage = 2
			_baked = 0.0
			sound("cathedral_cloister_sizzle", FIRE, -6.0)
			create_tween().tween_property(_upper, ^"rotation:x", 0.0, 0.2)
			create_tween().tween_property(_irons, ^"position", Vector3(0.1, 0.52, 0.3), 0.5).set_trans(Tween.TRANS_SINE)
			Captions.say(self, "Wait until it smells of toast.")
		2:
			_open()
	_ask()


func _open() -> void:
	_stage = 0
	_smoke.emitting = false
	create_tween().tween_property(_irons, ^"position", Vector3(0.36, 0.62, 0.72), 0.5).set_trans(Tween.TRANS_SINE)
	sound("cathedral_cloister_chink", Vector3(0.36, 0.7, 0.7), -12.0, 0.6)
	if _baked < EARLY:
		Captions.say(self, "It is not cooked. Leave it longer next time.")
	elif _baked > LATE:
		Captions.say(self, "It is burned. Take it out sooner next time.")
	else:
		if done >= MOST:
			done = 0 # The dish has been emptied into the box.
		done = mini(done + 2, MOST)
		sound("crunch", TABLE, -22.0, 1.5)
		Captions.say(self, "Two wafers. One is stamped with a cross, and one with IHS, for the name of Jesus." if done < MOST else "The dish is full.", 4.5)
		_fill()


func _eat(_player: Player) -> void:
	if done == 0:
		Captions.say(self, "The dish is empty. Bake some wafers first.")
		return
	sound("crunch", TABLE, -16.0, 1.3)
	Captions.say(self, "It is thin and plain. It has not been blessed.")


func _fill() -> void:
	for i: int in MOST:
		_dish[i].visible = i < done


func _process(delta: float) -> void:
	var near := CathedralCloister.near(self, 9.0)
	if near != _near:
		_near = near
		if near:
			_fire.play()
		else:
			_fire.stop()
	if _stage == 2:
		var before := _baked
		_baked += delta
		if before < EARLY and _baked >= EARLY:
			Captions.say(self, "It smells of toast.")
		elif before < LATE and _baked >= LATE:
			_smoke.emitting = true
			Captions.say(self, "It smells burned.")
	if not near:
		return
	_time += delta
	_glow.light_energy = 0.85 + 0.1 * sin(_time * 7.0) + 0.07 * sin(_time * 11.3)


func capture() -> Dictionary:
	return {"done": done}


func restore(state: Dictionary) -> void:
	done = clampi(int(state.get("done", 0)), 0, MOST)
	_fill()
