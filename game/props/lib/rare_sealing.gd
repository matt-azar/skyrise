extends LibRareBench
## Letters to seal. Melt a stick of wax in the spoon, pour it on the flap, and
## press one of six seals in it before it sets. Then take the letter to the box.

enum Step { MELT, POUR, PRESS, DONE }

const PLACE := Vector3(0, 0.775, 0.03)
const LETTER := Vector2(0.19, 0.125)
const FLAP := Vector2(0.0, 0.03) ## Where the wax goes, on the surface.
const FLAME := Vector2(-0.2, -0.05)
const SEALS := ["lantern", "owl", "key", "whale", "moon", "bee"]
const WAXES: Array[Color] = [Color("7d1016"), Color("16305f"), Color("245238"), Color("1c1a1a"), Color("a8813a")]
const WAX_NAMES: Array[String] = ["Red", "Lapis", "Green", "Black", "Gold"]
const ADDRESSES: Array[String] = ["Miss Clara Lanthorn\n14 Harbor Street", "Mr. J. Fenn\nThe Lighthouse, Port Ellery", "Mrs. R. Adeyemi\nChildren's Room", "The Harbor Bookshop\n9 Mercer Row", "Miss E. Sorrel\nRare Books"]
const HINT := "[A] [D]  Seal     [W] [S]  Color of wax     [Mouse]  Hold to work"
const SAID: Dictionary[int, String] = {
	Step.MELT: "Hold the spoon in the flame until the wax melts.", Step.POUR: "Pour the wax on the flap.",
	Step.PRESS: "Wait a few seconds, then hold the seal in the wax.", Step.DONE: "The letter is sealed. You can post it in the box on the wall."}

var step := Step.MELT
var seal := 0
var wax := 0
var letter := 0
var melted := 0.0
var poured := 0.0
var heat := 0.0
var pressed := 0.0
var posted := 0

var _letter: Node3D
var _name: Label3D
var _pool: MeshInstance3D
var _look: ShaderMaterial
var _spoon: Node3D
var _full: MeshInstance3D
var _stamps: Array[Node3D] = []
var _flame: MeshInstance3D
var _holding := false
var _take: Interactable
var _tick := 0.0
var _layer := 0


func _ready() -> void:
	remember()
	surface = Transform3D(Basis.IDENTITY, PLACE)
	reach = Vector2(0.34, 0.16)
	set_up("Seal a letter", HINT, Vector3(0.78, 0.2, 0.46), Vector3(0, 0.83, -0.02), over(Vector2(0, 0.2), 0.42), over(Vector2(0, -0.01)), 50.0)
	work_light(over(FLAME, 0.14), 0.45, 1.2, Color("ffb866"))
	_letter = pivot(over(Vector2(0, 0.03), 0.003))
	part(Ironwork.join([[Ironwork.box(Vector3(LETTER.x, 0.005, LETTER.y), 0.001, "#ded0ac r0.95"), Vector3.ZERO], [Shapes.prism(PackedVector2Array([Vector2(-0.092, 0.0), Vector2(0.092, 0.0), Vector2(0.006, 0.07), Vector2(-0.006, 0.07)]), 0.0012, Blocks.material("#d2c39c r0.95")), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.0032, -0.061))]]), Vector3.ZERO, _letter)
	_name = words("", 0.0088, Vector3(0, 0.0031, 0.042), Color("35281c"), "hand", _letter)
	_name.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	_name.width = 0.17 / _name.pixel_size
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD
	_name.visibility_range_end = 3.0
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/rare_wax.gdshader") as Shader
	_look.set_shader_parameter(&"seals", load("res://art/grand_library/rare/seals.png"))
	var pool := PlaneMesh.new()
	pool.size = Vector2.ONE * 0.052
	_pool = part(pool, Vector3(0, 0.0052, 0), _letter)
	_pool.material_override = _look
	_pool.visibility_range_end = 6.0
	# A candle, always lit, in a green iron stick
	var still: Array[Array] = [[Ironwork.spun([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.047, 0.006), Vector2(0.03, 0.01), Vector2(0.014, 0.014), Vector2(0.014, 0.03), Vector2(0, 0.03)], "#4a6b60 r0.6 m0.4"), over(FLAME)],
		[Ironwork.spun([Vector2(0, 0.03), Vector2(0.0105, 0.03), Vector2(0.01, 0.075), Vector2(0, 0.073)], "#e9dfc4 r0.7 g0.25", 14), over(FLAME)]]
	for i: int in WAXES.size(): # Sticks of wax in a row
		still.append([Ironwork.box(Vector3(0.011, 0.011, 0.085), 0.002, "#%s r0.3" % WAXES[i].to_html(false)), over(Vector2(-0.31 + i * 0.018, 0.075), 0.006)])
	still.append([Ironwork.box(Vector3(0.36, 0.016, 0.042), 0.003, "#4a3220 r0.6"), over(Vector2(0.09, -0.13), 0.008)])
	part(Ironwork.join(still), Vector3.ZERO)
	_flame = part(Ironwork.spun([Vector2(0, 0), Vector2(0.0045, 0.008), Vector2(0.0035, 0.016), Vector2(0, 0.03)], "#ffb45e g3", 10), over(FLAME, 0.074))
	_spoon = pivot(over(Vector2(-0.12, 0.06), 0.006))
	part(Ironwork.join([[Ironwork.spun([Vector2(0, 0), Vector2(0.012, 0.001), Vector2(0.017, 0.008), Vector2(0.0155, 0.008), Vector2(0.011, 0.003), Vector2(0, 0.002)], "lib_brass_loose", 18), Vector3.ZERO], [Ironwork.rod(Vector3(0.015, 0.007, 0.003), Vector3(0.1, 0.02, 0.05), 0.0028, "lib_brass_loose"), Vector3.ZERO], [Ironwork.rod(Vector3(0.075, 0.016, 0.036), Vector3(0.14, 0.026, 0.073), 0.0055, "#4a3220 r0.5"), Vector3.ZERO]]), Vector3.ZERO, _spoon)
	_full = part(Ironwork.spun([Vector2(0, 0.0055), Vector2(0.0142, 0.0055), Vector2(0.0142, 0.0065), Vector2(0, 0.0065)], "#ffffff r0.1", 16), Vector3.ZERO, _spoon)
	var liquid := StandardMaterial3D.new()
	liquid.roughness = 0.1
	_full.material_override = liquid
	var seals := load("res://art/grand_library/rare/seals.png") as Texture2D
	for i: int in SEALS.size():
		var stamp := pivot(_home(i))
		part(Ironwork.join([[Ironwork.spun([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.019, 0.004), Vector2(0.01, 0.012), Vector2(0.007, 0.02), Vector2(0, 0.02)], "lib_brass_loose", 20), Vector3.ZERO],
			[Ironwork.spun([Vector2(0, 0.019), Vector2(0.008, 0.02), Vector2(0.012, 0.038), Vector2(0.0075, 0.052), Vector2(0.0135, 0.07), Vector2(0.011, 0.082), Vector2(0, 0.086)], ["#5a2a1f r0.4", "#4a3220 r0.4", "#22355c r0.4", "#1b1a19 r0.4", "#e4dcc4 r0.4", "#8a6238 r0.4"][i], 16), Vector3.ZERO]]), Vector3.ZERO, stamp)
		_stamps.append(stamp)
		var sign_ := Sprite3D.new() # A paper label in front of each
		sign_.texture = seals
		sign_.region_enabled = true
		sign_.region_rect = Rect2(i * 256, 0, 256, 256)
		sign_.pixel_size = 0.03 / 256.0
		sign_.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), _home(i) + Vector3(0, -0.013, 0.04))
		sign_.modulate = Color("caa55c")
		sign_.visibility_range_end = 3.0
		add_child(sign_)
	_take = handle("Take the letter", Vector3(0.2, 0.05, 0.13), over(Vector2(0, 0.03), 0.02), _carry)
	_layer = _take.collision_layer
	_show()


func _home(i: int) -> Vector3:
	return over(Vector2(-0.06 + i * 0.06, -0.13), 0.016)


func capture() -> Dictionary:
	return {"step": step if step == Step.DONE else Step.MELT, "seal": seal, "wax": wax, "letter": letter, "posted": posted}


func restore(state: Dictionary) -> void:
	seal = clampi(int(state.get("seal", 0)), 0, SEALS.size() - 1)
	wax = clampi(int(state.get("wax", 0)), 0, WAXES.size() - 1)
	letter = int(state.get("letter", 0)) % ADDRESSES.size()
	posted = int(state.get("posted", 0))
	if int(state.get("step", 0)) == Step.DONE:
		step = Step.DONE
		poured = 1.0
		pressed = 1.0
	_show()


func _show() -> void:
	_name.text = ADDRESSES[letter]
	_look.set_shader_parameter(&"which", float(seal))
	_look.set_shader_parameter(&"color", WAXES[wax])
	_look.set_shader_parameter(&"pressed", pressed)
	_look.set_shader_parameter(&"heat", heat)
	_pool.scale = Vector3.ONE * maxf(sqrt(poured), 0.01)
	_pool.visible = poured > 0.0
	_full.visible = melted > 0.02
	_full.scale = Vector3.ONE * clampf(sqrt(melted), 0.05, 1.0)
	(_full.material_override as StandardMaterial3D).albedo_color = WAXES[wax]
	_take.collision_layer = _layer if step == Step.DONE else 0
	station_.collision_layer = 0 if step == Step.DONE else _layer


func _started() -> void:
	station_.say_hint(HINT)
	Captions.say(self, SAID[step], 4.0)


func _stopped() -> void:
	_holding = false
	_spoon.transform = Transform3D(Basis.IDENTITY, over(Vector2(-0.12, 0.06), 0.006))
	for i: int in _stamps.size():
		_stamps[i].position = _home(i)


func _key(event: InputEvent) -> void:
	if step == Step.DONE:
		return
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		_stamps[seal].position = _home(seal)
		seal = posmod(seal + (1 if event.is_action_pressed(&"right") else -1), SEALS.size())
		Captions.say(self, "The %s." % SEALS[seal], 2.0)
		sound("lib_rare_click", PLACE, -14.0)
	elif (event.is_action_pressed(&"forward") or event.is_action_pressed(&"back")) and step == Step.MELT:
		wax = posmod(wax + (1 if event.is_action_pressed(&"back") else -1), WAXES.size())
		melted = 0.0
		Captions.say(self, "%s wax." % WAX_NAMES[wax], 2.0)
		sound("lib_rare_click", PLACE, -14.0, 0.8)
	_show()


func _next(new_step: Step) -> void:
	step = new_step
	Captions.say(self, SAID[step], 4.0)
	_show()


func _grip() -> void:
	if step == Step.PRESS and hand.distance_to(FLAP) < 0.07:
		if heat > 0.8:
			Captions.say(self, "The wax is still too hot.", 2.5)
		else:
			_holding = true
			sound("lib_rare_wax", PLACE, -8.0)


func _let_go() -> void:
	if _holding and pressed < 1.0:
		pressed = 0.0
		Captions.say(self, "Hold the seal until the wax sets.", 2.5)
	_holding = false
	_show()


## One stretch of time with the hand at work, or not. Tests call it too.
func advance(delta: float, held: bool) -> void:
	heat = move_toward(heat, 0.0, delta * 0.16)
	match step:
		Step.MELT:
			if held and hand.distance_to(FLAME) < 0.05:
				melted = minf(melted + delta * 0.45, 1.0)
				if melted >= 1.0:
					_next(Step.POUR)
		Step.POUR:
			if held and hand.distance_to(FLAP) < 0.06:
				if poured == 0.0:
					sound("lib_rare_pour", PLACE, -10.0)
				poured = minf(poured + delta * 0.6, 1.0)
				melted = 1.0 - poured
				heat = 1.0
				if poured >= 1.0:
					melted = 0.0
					_next(Step.PRESS)
		Step.PRESS:
			if _holding and held:
				pressed = minf(pressed + delta * 0.7, 1.0)
				if pressed >= 1.0:
					_holding = false
					heat = 0.0
					sound("lib_rare_click", PLACE, -6.0, 0.6)
					_next(Step.DONE)
	_show()


func _work(delta: float, held: bool) -> void:
	advance(delta, held)
	var speed := 1.0 - exp(-18.0 * delta)
	if step <= Step.POUR:
		var over_flame := hand.distance_to(FLAME) < 0.05
		_spoon.position = _spoon.position.lerp(over(hand, 0.112 if over_flame else 0.045), speed)
		_spoon.rotation.x = lerpf(_spoon.rotation.x, 0.9 if step == Step.POUR and held else 0.0, speed)
	elif step == Step.PRESS:
		_spoon.position = _spoon.position.lerp(over(Vector2(-0.12, 0.06), 0.006), speed)
		_spoon.rotation.x = 0.0
		var spot := FLAP if _holding else hand
		_stamps[seal].position = _stamps[seal].position.lerp(over(spot, 0.009 if _holding else 0.05), speed)
	else:
		_stamps[seal].position = _stamps[seal].position.lerp(_home(seal), speed * 0.4)
	_tick += delta
	_flame.scale = Vector3(1.0, 1.0 + 0.12 * sin(_tick * 9.0) + 0.06 * sin(_tick * 23.0), 1.0)


## Hands the sealed letter to the player and lays out the next one.
func _carry(player: Player) -> void:
	var held := Held.new(&"rare_letter", "A sealed letter", Vector3(LETTER.x, 0.01, LETTER.y))
	held.data = {"to": letter, "seal": seal}
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(58), deg_to_rad(-12), 0)), Vector3(0.17, -0.16, -0.42))
	var copy := _letter.duplicate() as Node3D
	copy.position = Vector3(0, 0.003, 0)
	for one: Node in copy.find_children("*", "MeshInstance3D", true, false):
		if (one as MeshInstance3D).material_override == _look:
			(one as MeshInstance3D).material_override = _look.duplicate() as Material
	held.add_child(copy)
	Hands.of(player).take(held)
	letter = (letter + 1) % ADDRESSES.size()
	step = Step.MELT
	melted = 0.0
	poured = 0.0
	pressed = 0.0
	sound("lib_rare_parchment", PLACE, -10.0, 1.2)
	_show()
