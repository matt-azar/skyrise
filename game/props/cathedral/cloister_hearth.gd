extends Prop
## The sacristy's small fire, and the long irons that bake wafers in it, two at a time, with a picture
## pressed into each: a lamp, a bell, a boat. They want about five seconds.

const FIRE := Vector3(0, 0.36, 0.27)
const TABLE := Vector3(0.6, 1.58, 0.4) # The end of the hood's shelf
const EARLY := 3.6
const LATE := 7.0
const MOST := 12
const STAMPS: Array[String] = ["lamp", "bell", "boat"]
const SAYS: Array[String] = ["A lamp, clear to the last ray.", "A bell. It came out of the irons without a mark.", "A boat, with somebody in it."]

var done := 0 # Good wafers in the dish

var _irons: Node3D
var _upper: Node3D
var _flames: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _fire: AudioStreamPlayer3D
var _smoke: CPUParticles3D
var _dish: Array[Node3D] = []
var _use: Interactable
var _stage := 0 # Empty, batter in, in the fire
var _baked := 0.0
var _time := 0.0
var _near := false
var _ate := 0


func _ready() -> void:
	remember()
	for i: int in 5:
		_flames.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0.05), Vector2(0.035, 0.13), Vector2(0, 0.28)]), Blocks.material(["#ff5a0c g0.6", "#ff7a18 g0.7"][i % 2]), 7), FIRE + Vector3(-0.16 + i * 0.08, -0.1, 0.02 * (i % 3 - 1))))
	_glow = lamp(FIRE + Vector3(0, 0.25, 0.45), Color("ff9a4a"), 0.6, 4.0)
	_fire = loop("loop_fire", FIRE, -16.0, 7.0)
	# The irons lie in a rest beside the fire, their plates over it when in use.
	_irons = pivot(Vector3(0.36, 0.62, 0.72))
	part(_plate(false), Vector3.ZERO, _irons)
	_upper = pivot(Vector3(0, 0.014, -0.06), _irons)
	part(_plate(true), Vector3(0, 0, 0.06), _upper)
	var rest := BowlingAssembly.new()
	rest.tube([Vector3(0.36, 0.08, 0.62), Vector3(0.36, 0.59, 0.62), Vector3(0.33, 0.62, 0.62)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.59, 0.62), Vector3(0.39, 0.62, 0.62)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.08, 0.84), Vector3(0.36, 0.59, 0.84), Vector3(0.33, 0.62, 0.84)], 0.009, CathedralCloister.IRON)
	rest.tube([Vector3(0.36, 0.59, 0.84), Vector3(0.39, 0.62, 0.84)], 0.009, CathedralCloister.IRON)
	rest.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.12, 0.018), Vector2(0.117, 0.021), Vector2(0.07, 0.006), Vector2(0, 0.006)], TABLE, "#b9bcc2 r0.25 m0.9", Vector3.ZERO, 26)
	part(rest.build(), Vector3.ZERO)
	for i: int in MOST:
		var wafer := part(_wafer(i % 3), TABLE + Vector3(0.05 * cos(i * 2.4), 0.009 + i * 0.0042, 0.04 * sin(i * 2.4)))
		wafer.rotation.y = i * 1.1
		wafer.hide()
		_dish.append(wafer)
	_smoke = CathedralCloister.smoke(10)
	_smoke.position = FIRE + Vector3(0, 0.15, 0.1)
	add_child(_smoke)
	_use = handle("", Vector3(0.36, 0.34, 0.7), Vector3(0.36, 0.7, 0.74), _work)
	handle("Try a trimming", Vector3(0.28, 0.2, 0.24), TABLE + Vector3(0, 0.06, 0), _eat)
	handle("Warm your hands", Vector3(0.5, 0.45, 0.2), FIRE + Vector3(-0.12, 0.05, 0.25), func(_player: Player) -> void:
		Captions.say(self, "Apple wood. Somebody laid it well, and not long ago."))
	_ask()


static func _plate(top: bool) -> Mesh:
	var made := BowlingAssembly.new()
	var y := 0.008 if top else 0.0
	made.cylinder(0.085, 0.012, Vector3(0, y, 0), "#2b2c2e r0.5 m0.7")
	if top:
		made.cylinder(0.05, 0.004, Vector3(0, y + 0.008, 0), "#35373a r0.5 m0.7")
	else:
		for i: int in 2: # What it presses into the wafers
			made.cylinder(0.034, 0.002, Vector3(-0.037 + i * 0.074, 0.0066, 0), "#17181a r0.6 m0.5")
	made.tube([Vector3(0.01 if top else -0.01, y, 0.08), Vector3(0.012 if top else -0.012, y, 0.4), Vector3(0.02 if top else -0.02, y, 0.62)], 0.007, "#25272a r0.55 m0.7")
	return made.build()


## A thin round of bread with a picture raised on it.
static func _wafer(kind: int) -> Mesh:
	const PALE := "#e4d3a4 r0.9"
	const DARK := "#b98d4e r0.9"
	var made := BowlingAssembly.new()
	made.cylinder(0.034, 0.004, Vector3.ZERO, PALE, Vector3.ZERO, 22)
	made.lathe([Vector2(0.028, 0), Vector2(0.03, 0), Vector2(0.03, 0.001), Vector2(0.028, 0.001)], Vector3(0, 0.002, 0), DARK)
	var line: PackedVector2Array
	match STAMPS[kind]:
		"lamp":
			line = PackedVector2Array([Vector2(-0.009, -0.014), Vector2(0.009, -0.014), Vector2(0.011, 0.004), Vector2(0, 0.016), Vector2(-0.011, 0.004)])
		"bell":
			line = PackedVector2Array([Vector2(-0.015, -0.012), Vector2(0.015, -0.012), Vector2(0.009, -0.004), Vector2(0.007, 0.01), Vector2(0, 0.015), Vector2(-0.007, 0.01), Vector2(-0.009, -0.004)])
		_:
			line = PackedVector2Array([Vector2(-0.011, -0.012), Vector2(0.011, -0.012), Vector2(0.017, -0.003), Vector2(0.002, -0.003), Vector2(0.002, 0.016), Vector2(-0.01, -0.001), Vector2(-0.017, -0.003)])
	made.prism(line, 0.0012, Vector3(0, 0.0025, 0), DARK, Vector3(-90, 0, 0))
	return made.build()


func _ask() -> void:
	_use.prompt = ["Pour batter in the irons", "Close the irons and hold them in the fire", "Open the irons"][_stage]


func _work(_player: Player) -> void:
	match _stage:
		0:
			_stage = 1
			sound("greenhouse_pour", Vector3(0.36, 0.7, 0.7), -18.0, 1.5)
			create_tween().tween_property(_upper, ^"rotation:x", -1.1, 0.25)
			Captions.say(self, "Flour and water, and nothing else.")
		1:
			_stage = 2
			_baked = 0.0
			sound("cathedral_cloister_sizzle", FIRE, -6.0)
			create_tween().tween_property(_upper, ^"rotation:x", 0.0, 0.2)
			create_tween().tween_property(_irons, ^"position", Vector3(0.1, 0.52, 0.3), 0.5).set_trans(Tween.TRANS_SINE)
			Captions.say(self, "It hisses. Wait for the smell of toast.")
		2:
			_open()
	_ask()


func _open() -> void:
	_stage = 0
	_smoke.emitting = false
	create_tween().tween_property(_irons, ^"position", Vector3(0.36, 0.62, 0.72), 0.5).set_trans(Tween.TRANS_SINE)
	sound("cathedral_cloister_chink", Vector3(0.36, 0.7, 0.7), -12.0, 0.6)
	if _baked < EARLY:
		Captions.say(self, "Glue, with a bell on it. Longer next time.")
	elif _baked > LATE:
		Captions.say(self, "Charcoal. It can go in the thurible.")
	else:
		if done >= MOST:
			done = 0 # The dish has been emptied into the box.
		var kind := done / 2 % 3
		done = mini(done + 2, MOST)
		sound("crunch", TABLE, -22.0, 1.5)
		Captions.say(self, SAYS[kind] if done < MOST else "Twelve wafers, one for each boat. That is how many are always made.")
		_fill()


func _eat(_player: Player) -> void:
	if done == 0:
		Captions.say(self, "An empty dish. The baker eats the trimmings, so there must first be a baker.")
		return
	sound("crunch", TABLE, -16.0, 1.3)
	Captions.say(self, ["Thin, plain, and gone at once.", "The trimmings are for whoever makes them. That is you."][_ate % 2])
	_ate += 1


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
			Captions.say(self, "Toast.")
		elif before < LATE and _baked >= LATE:
			_smoke.emitting = true
			Captions.say(self, "That is no longer toast.")
	if not near:
		return
	_time += delta
	for i: int in _flames.size():
		var beat := 0.75 + 0.25 * sin(_time * (6.0 + i) + i * 2.0) + 0.12 * sin(_time * 13.0 + i)
		_flames[i].scale = Vector3(0.9 + 0.15 * beat, beat, 0.9)
	_glow.light_energy = 0.85 + 0.1 * sin(_time * 7.0) + 0.07 * sin(_time * 11.3)


func capture() -> Dictionary:
	return {"done": done}


func restore(state: Dictionary) -> void:
	done = clampi(int(state.get("done", 0)), 0, MOST)
	_fill()
