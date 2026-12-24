class_name RestCartsSuzette
extends RestCartsTrolley
## Crêpes Suzette, made and set on fire beside the table. Sugar first, until it is amber.
## Then butter, then orange rubbed with a lump of sugar, then the crêpes, folded in four.
## The liqueur has to be warm before it will burn.

const LONG := 1.4
const DEEP := 0.62
const PAN := Vector3(0, TOP + 0.12, 0.02)
const SUGAR := Vector3(-0.53, TOP, 0.13)
const BUTTER := Vector3(-0.35, TOP, 0.18)
const ORANGES := Vector3(-0.46, TOP, -0.12)
const STACK := Vector3(0.36, TOP, -0.13)
const LIQUEUR := Vector3(0.58, TOP, -0.12)
const LADLE := Vector3(0.26, TOP + 0.012, 0.2)
const DISH := Vector3(0.52, TOP, 0.165)
const MOST := 4
const BURNS := 8.0 # Seconds.

var lit := false
var sugar := false
## How brown the sugar is. 1 is amber.
var caramel := 0.0
var butter := false
var zest := 0.0
var crepes := 0
## 0 is none, 1 is in the little pan, 2 is with the crêpes.
var spirit := 0
var warm := 0.0
var flamed := false

var _burn := 0.0 # From 1 to 0 while it burns.
var _caught := 0.0
var _way := 0.0
var _tilt := 0.0
var _flame: MeshInstance3D
var _fires: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _pan: Node3D
var _sauce: MeshInstance3D
var _paint: ShaderMaterial
var _grains: Node3D
var _folded: Array[Node3D] = []
var _orange: Node3D
var _lump: Node3D
var _lump_paint: StandardMaterial3D
var _stack: Array[Node3D] = []
var _bottle: Node3D
var _ladle: Node3D
var _ladle_fill: MeshInstance3D
var _knob: Node3D
var _curl: Node3D
var _steam: MeshInstance3D
var _simmer: AudioStreamPlayer3D
var _rubbing: AudioStreamPlayer3D
var _burning: AudioStreamPlayer3D
var _clock := 0.0


func _ready() -> void:
	remember()
	_set_up(LONG, DEEP)
	paper("restaurant_carts/suzette", Vector3(0.3, 0.545, DEEP / 2.0 + 0.012))
	_build_pan()
	await FloorManager.breathe(self)
	_build_things()
	_add_station("Make crêpes Suzette", Vector3(1.2, 0.4, 0.5), Vector3(0, TOP + 0.2, 0), Vector3(0.0, 1.62, 0.9), Vector3(0.0, 0.93, 0.01), 56.0)
	thing("burner", "Spirit lamp", _flame.get_parent() as Node3D, Vector3(0, TOP + 0.05, 0.08), Vector2(0.2, 0.09))
	thing("sugar", "Sugar", find_child("SugarBowl", false, false) as Node3D, SUGAR + Vector3(0, 0.04, 0), Vector2(0.14, 0.11))
	thing("butter", "Butter", find_child("ButterDish", false, false) as Node3D, BUTTER + Vector3(0, 0.03, 0), Vector2(0.15, 0.08))
	thing("orange", "Orange, and a lump of sugar", _orange, ORANGES + Vector3(0, 0.07, 0), Vector2(0.24, 0.16), true)
	thing("crepes", "Crêpes", find_child("CrepePlate", false, false) as Node3D, STACK + Vector3(0, 0.03, 0), Vector2(0.27, 0.12))
	thing("bottle", "Orange liqueur", _bottle, LIQUEUR + Vector3(0, 0.13, 0), Vector2(0.11, 0.28))
	thing("ladle", "Little copper pan", _ladle, LADLE + Vector3(-0.02, 0.02, 0), Vector2(0.18, 0.08), true)
	thing("pan", "The pan", _pan, PAN + Vector3(0, 0.03, 0), Vector2(0.34, 0.12), true).lift = 0.14
	thing("dish", "A warm plate", find_child("Dish", false, false) as Node3D, DISH + Vector3(0, 0.015, 0), Vector2(0.27, 0.09))
	Blocks.light_from_probes(self)
	_refresh()


# --- Building


func _build_pan() -> void:
	var copper := Blocks.material(RestCartsKit.COPPER)
	_pan = pivot(PAN)
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.135, 0), Vector2(0.158, 0.03), Vector2(0.163, 0.033), Vector2(0.157, 0.035)], copper, 40), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.157, 0.035), Vector2(0.134, 0.006), Vector2(0, 0.0045)], Blocks.material("#c08a62 r0.24 m0.85"), 40), Vector3.ZERO],
		[Shapes.tube(RestCartsKit.bend([Vector3(-0.11, 0.027, 0.108), Vector3(-0.14, 0.04, 0.138), Vector3(-0.18, 0.052, 0.178), Vector3(-0.23, 0.05, 0.225)] as Array[Vector3], 4), 0.008, Blocks.material("#5d4a30 r0.45 m0.8"), 8), Vector3.ZERO]]), Vector3.ZERO, _pan)
	_sauce = RestCartsKit.sauce(0.14)
	_sauce.position.y = 0.011
	_paint = (_sauce.mesh as ArrayMesh).surface_get_material(0) as ShaderMaterial
	_pan.add_child(_sauce)
	_grains = pivot(Vector3(0, 0.006, 0), _pan)
	part(RestCartsKit.turned([Vector2(0.085, 0), Vector2(0.06, 0.006), Vector2(0.025, 0.013), Vector2(0, 0.016)], RestCartsKit.food("sugar"), 24), Vector3.ZERO, _grains)
	_curl = pivot(Vector3(0.03, 0.012, 0.02), _pan)
	part(Blocks.rounded_mesh(Vector3(0.045, 0.02, 0.032), 0.006, RestCartsKit.CHINA), Vector3.ZERO, _curl)
	(_curl.get_child(0) as MeshInstance3D).material_override = RestCartsKit.food("butter")
	for i: int in MOST:
		var crepe := _crepe()
		_pan.add_child(crepe)
		_folded.append(crepe)
	var fire := pivot(Vector3(PAN.x, TOP + 0.066, PAN.z))
	_flame = RestCartsKit.flame(0.016, 0.034, 0.062, 4.0, 0.12)
	fire.add_child(_flame)
	for i: int in 4: # Rings of blue fire, one inside another.
		var ring := RestCartsKit.flame([0.132, 0.105, 0.07, 0.032][i], [0.112, 0.08, 0.045, 0.01][i], [0.12, 0.16, 0.2, 0.22][i], [9.0, 7.0, 5.0, 3.0][i], [0.12, 0.2, 0.3, 0.45][i])
		ring.position.y = 0.012
		ring.hide()
		_pan.add_child(ring)
		_fires.append(ring)
	_light = lamp(PAN + Vector3(0, 0.22, 0.04), Color("6f8cff"), 0.0, 3.2)
	_light.hide()
	_steam = RestCartsKit.steam(self, PAN + Vector3(0, 0.02, 0), 0.3, 0.36)
	_simmer = loop("loop_restaurant_carts_simmer", PAN, -12.0, 9.0)
	_rubbing = loop("loop_restaurant_carts_rub", ORANGES, -10.0, 8.0)
	_burning = loop("loop_restaurant_carts_flame", PAN, -5.0, 12.0)


## One crêpe that folds in half and in half again. Its first two hinges are its first
## children, and the last is the parent of one of them.
func _crepe() -> Node3D:
	var crepe := Node3D.new()
	var quarter := RestCartsKit.cached("crepe quarter", _quarter)
	var half := pivot(Vector3(0, 0.0012, 0), crepe) # Folds over x.
	var fixed := pivot(Vector3.ZERO, crepe)
	for pair: Array in [[fixed, 0.0], [half, -90.0]]:
		var home: Node3D = pair[0]
		part(quarter, Vector3.ZERO, home).rotation.y = deg_to_rad(pair[1])
		var hinge := pivot(Vector3(0, 0.0008, 0), home) # Folds over z.
		part(quarter, Vector3.ZERO, hinge).rotation.y = deg_to_rad(90.0 if pair[1] == 0.0 else 180.0)
	return crepe


static func _quarter() -> Mesh:
	var outline := PackedVector2Array([Vector2.ZERO])
	for i: int in 10:
		var angle := PI / 2.0 * i / 9.0
		outline.append(Vector2(cos(angle), sin(angle)) * (0.098 + 0.0025 * sin(i * 2.3)))
	# Drawn upright, then laid down over +x and +z.
	return RestCartsKit.gather([[Shapes.prism(outline, 0.0018, RestCartsKit.food("crepe")), RestCartsKit.set_at(Vector3(0, 0.001, 0), Vector3(90, 0, 0))]])


## How far a crêpe is folded: 0 is flat, 1 is half, 2 is a quarter.
func _fold(crepe: Node3D, amount: float) -> void:
	var half := crepe.get_child(0) as Node3D
	var fixed := crepe.get_child(1) as Node3D
	for home: Node3D in [half, fixed]:
		(home.get_child(1) as Node3D).rotation.x = clampf(amount, 0.0, 1.0) * PI * 0.97
	half.rotation.z = -clampf(amount - 1.0, 0.0, 1.0) * PI * 0.96


func _build_things() -> void:
	var china := Blocks.material(RestCartsKit.CHINA)
	var silver := Blocks.material(RestCartsKit.SILVER)
	var gilt := Blocks.material(RestCartsKit.GILT)
	var bowl := pivot(SUGAR)
	bowl.name = "SugarBowl"
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.005), Vector2(0.02, 0.014), Vector2(0.045, 0.03), Vector2(0.06, 0.06), Vector2(0.063, 0.063), Vector2(0.057, 0.06), Vector2(0.042, 0.034), Vector2(0, 0.03)], silver, 26), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.053, 0.05), Vector2(0.03, 0.062), Vector2(0, 0.068)], RestCartsKit.food("sugar"), 20), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(0.0, 0.06, 0), Vector3(0.05, 0.1, 0.02), Vector3(0.07, 0.112, 0.03)]), 0.003, silver, 6), Vector3.ZERO]]), Vector3.ZERO, bowl)
	var dish := pivot(BUTTER)
	dish.name = "ButterDish"
	var pats: Array = [[RestCartsKit.turned([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.07, 0.01), Vector2(0.069, 0.013), Vector2(0.044, 0.005), Vector2(0, 0.005)], china, 26), Vector3.ZERO], [RestCartsKit.turned([Vector2(0.062, 0.0085), Vector2(0.068, 0.0125)], Blocks.material("#1f6468 r0.35"), 26), Vector3(0, 0.0006, 0)]]
	for i: int in 5: # Rolled into shells.
		pats.append([RestCartsKit.orb(Vector3(0.03, 0.017, 0.02), RestCartsKit.food("butter"), 12), RestCartsKit.set_at(Vector3(cos(i * 1.257) * 0.026, 0.014 + (0.012 if i == 4 else 0.0), sin(i * 1.257) * 0.026) if i < 4 else Vector3(0, 0.024, 0), Vector3(0, i * 70, 0))])
	part(RestCartsKit.gather(pats), Vector3.ZERO, dish)
	# A silver basket of oranges. The one in front is for rubbing.
	var basket := pivot(ORANGES)
	var weave: Array = [[RestCartsKit.turned([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.105, 0.035), Vector2(0.108, 0.04), Vector2(0.103, 0.038), Vector2(0.058, 0.005), Vector2(0, 0.005)], silver, 30), Vector3.ZERO],
		[Shapes.tube(RestCartsKit.bend([Vector3(-0.105, 0.037, 0), Vector3(-0.1, 0.11, 0), Vector3(-0.05, 0.165, 0), Vector3(0.0, 0.178, 0), Vector3(0.05, 0.165, 0), Vector3(0.1, 0.11, 0), Vector3(0.105, 0.037, 0)] as Array[Vector3], 4), 0.004, gilt, 7), Vector3.ZERO]]
	for i: int in 4:
		weave.append([_orange_mesh(), RestCartsKit.set_at([Vector3(-0.045, 0.045, -0.03), Vector3(0.045, 0.045, -0.03), Vector3(0, 0.05, 0.038), Vector3(0, 0.093, -0.005)][i], Vector3(i * 40, i * 70, 0))])
	part(RestCartsKit.gather(weave), Vector3.ZERO, basket)
	_orange = pivot(Vector3(-0.32, TOP, -0.02))
	part(_orange_mesh(), Vector3(0, 0.034, 0), _orange)
	_lump = pivot(Vector3(-0.255, TOP + 0.009, 0.05))
	_lump_paint = StandardMaterial3D.new()
	_lump_paint.albedo_color = Color("f6f2ea")
	_lump_paint.roughness = 0.75
	part(Blocks.rounded_mesh(Vector3(0.024, 0.017, 0.017), 0.002, RestCartsKit.CHINA), Vector3.ZERO, _lump).material_override = _lump_paint
	var plate := pivot(STACK)
	plate.name = "CrepePlate"
	RestDish._turned(plate, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.132, 0.014), Vector2(0.133, 0.017), Vector2(0.088, 0.009), Vector2(0, 0.009)], RestDish.PLATE)
	for i: int in 9:
		var one := pivot(Vector3(sin(i * 2.1) * 0.004, 0.0105 + i * 0.0026, cos(i * 1.7) * 0.004), plate)
		one.rotation.y = i * 1.3
		part(RestCartsKit.cached("crepe whole", _whole), Vector3.ZERO, one)
		_stack.append(one)
	_bottle = pivot(LIQUEUR)
	part(RestCartsKit.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.048, 0), Vector2(0.05, 0.005), Vector2(0.05, 0.1), Vector2(0.036, 0.135), Vector2(0.015, 0.16), Vector2(0.0145, 0.225), Vector2(0.018, 0.228), Vector2(0.018, 0.238), Vector2(0, 0.24)]), Blocks.material("#5a2408 r0.06 g0.12"), 4 * 7), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.0505, 0.028), Vector2(0.0505, 0.088)], Blocks.material("#efe3c4 r0.8"), 28), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0.0155, 0.17), Vector2(0.0155, 0.2)], Blocks.material("#a2401c r0.6"), 16), Vector3.ZERO],
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.014), Vector2(0, 0.015)], Blocks.material("#7a5a3a r0.9"), 12), Vector3(0, 0.239, 0)]]), Vector3.ZERO, _bottle)
	words("Orange", 0.017, Vector3(0, 0.068, 0.0512), Color("a2401c"), "script", _bottle)
	words("LIQUEUR", 0.0085, Vector3(0, 0.048, 0.0512), Color("4b2440"), "deco", _bottle)
	_ladle = pivot(LADLE)
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.033, 0.006), Vector2(0.035, 0.032), Vector2(0.037, 0.034), Vector2(0.0335, 0.034), Vector2(0.031, 0.007), Vector2(0, 0.003)], Blocks.material(RestCartsKit.COPPER), 24), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(0.034, 0.028, 0), Vector3(0.08, 0.04, 0.006), Vector3(0.13, 0.044, 0.012)]), 0.0038, Blocks.material("#5d4a30 r0.45 m0.8"), 7), Vector3.ZERO]]), Vector3.ZERO, _ladle)
	_ladle_fill = part(RestCartsKit.turned([Vector2(0.0325, 0), Vector2(0, 0.0004)], Blocks.material("#b5601a r0.06"), 20), Vector3(0, 0.02, 0), _ladle)
	var rest := pivot(Vector3(LADLE.x, TOP, LADLE.z))
	part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.04, 0.011), Vector2(0.034, 0.011), Vector2(0, 0.009)], gilt, 18), Vector3.ZERO, rest)
	var place := pivot(DISH)
	place.name = "Dish"
	RestDish._turned(place, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.129, 0.018), Vector2(0.13, 0.021), Vector2(0.088, 0.011), Vector2(0, 0.009)], RestDish.PLATE)
	RestDish._turned(place, [Vector2(0.115, 0.0172), Vector2(0.125, 0.0205)], RestDish.RIM)


static func _whole() -> Mesh:
	return RestCartsKit.turned([Vector2(0, 0), Vector2(0.098, 0), Vector2(0.1, 0.0014), Vector2(0.097, 0.0026), Vector2(0, 0.0028)], RestCartsKit.food("crepe"), 28)


static func _orange_mesh() -> Mesh:
	return RestCartsKit.gather([[RestCartsKit.orb(Vector3(0.072, 0.068, 0.072), RestCartsKit.food("orange"), 20), Vector3.ZERO], [RestCartsKit.orb(Vector3(0.009, 0.005, 0.009), Blocks.material("#5a7a34 r0.7"), 6), Vector3(0, 0.0335, 0)]])


# --- What it remembers


func _state() -> Dictionary:
	return {"sugar": sugar, "caramel": caramel, "butter": butter, "zest": zest, "crepes": crepes, "spirit": spirit, "warm": warm, "flamed": flamed}


func _take_state(saved: Dictionary) -> void:
	sugar = bool(saved.get("sugar", false))
	caramel = float(saved.get("caramel", 0.0))
	butter = bool(saved.get("butter", false))
	zest = float(saved.get("zest", 0.0))
	crepes = clampi(int(saved.get("crepes", 0)), 0, MOST)
	spirit = int(saved.get("spirit", 0))
	warm = float(saved.get("warm", 0.0))
	flamed = bool(saved.get("flamed", false))
	lit = false
	_burn = 0.0
	_refresh()


# --- Using it


## Leans in while the pan is worth watching.
func _look_where() -> void:
	if spirit == 2 or _burn > 0.0 or sugar and not butter:
		_look(Vector3(0.0, 1.42, 0.62), Vector3(0.0, 0.99, 0.0))
	else:
		_eye_at = _eye


func _started() -> void:
	_look_where()
	_station.say_hint("Sugar, butter, orange, crêpes, liqueur, fire.   [Q]  Step back")


func _stopped() -> void:
	if _burn > 0.0:
		flamed = true
	lit = false
	_burn = 0.0
	_tilt = 0.0
	_refresh()


func is_burning() -> bool:
	return _burn > 0.0


func _action_of(which: Thing) -> String:
	match which.id:
		"burner":
			return "Put it out" if lit else "Light it"
		"sugar":
			return "Into the pan" if not sugar else ""
		"butter":
			return "" if butter or not sugar else "Into the pan" if caramel > 0.55 else "Wait for the sugar to turn amber"
		"orange":
			return "" if zest >= 1.0 else "Hold to rub the sugar on the peel"
		"crepes":
			return "Lay one in the pan" if crepes < MOST and not flamed and butter else ""
		"bottle":
			return "Pour some into the little pan" if spirit == 0 and not flamed else ""
		"ladle":
			return "" if spirit != 1 else "Hold it over the flame" if warm < 0.7 else "Pour it over the crêpes"
		"pan":
			if spirit == 2 and not flamed:
				return "Hold to tilt it to the flame" if _burn <= 0.0 else "Hold to swirl it"
			if sugar and not butter:
				return "White" if caramel < 0.3 else "Straw" if caramel < 0.62 else "Amber. Now the butter" if caramel < 1.2 else "Very brown" if caramel < 1.7 else "Black, nearly"
			return "Empty and clean" if not sugar else "It smells like a good mistake"
		"dish":
			return "Serve them" if crepes > 0 and _burn <= 0.0 else ""
	return ""


func _press(which: Thing) -> void:
	match which.id:
		"burner":
			lit = not lit
			if lit:
				sound("hotel_match", PAN, -10.0)
			_refresh()
		"sugar":
			if not sugar:
				sugar = true
				caramel = 0.0
				sound("penthouse_kitchen_pour", PAN, -18.0, 1.5)
				_refresh()
				if not lit:
					Captions.say(self, "Now some heat under it.")
		"butter":
			_add_butter()
		"orange":
			if zest >= 1.0:
				Captions.say(self, "That one has given everything.")
		"crepes":
			_add_crepe()
		"bottle":
			_fill_ladle()
		"ladle":
			if spirit == 1 and warm >= 0.7:
				_busy = null
				_pour_ladle()
		"dish":
			if crepes > 0 and _burn <= 0.0:
				_serve()


func _add_butter() -> void:
	if not sugar:
		Captions.say(self, "Sugar first. Butter is patient.")
	elif not butter and caramel < 0.55:
		Captions.say(self, "The sugar is still white. Let it color.")
	elif not butter:
		butter = true
		sound("restaurant_carts_plop", PAN, -8.0)
		sound("mall_v_sizzle", PAN, -10.0)
		_refresh()
		_curl.show()
		_curl.scale = Vector3.ONE
		create_tween().tween_property(_curl, "scale", Vector3(1.8, 0.05, 1.8), 2.2).set_delay(0.2)
		get_tree().create_timer(2.4, false).timeout.connect(_curl.hide)


func _add_crepe() -> void:
	if not butter:
		Captions.say(self, "They want something to swim in first.")
		return
	if crepes >= MOST or flamed:
		Captions.say(self, "Four is a portion. Five is a confession." if not flamed else "Not after the fire.")
		return
	var crepe := _folded[crepes]
	var end := _resting(crepes)
	crepes += 1
	_refresh()
	crepe.position = _pan.transform.affine_inverse() * (STACK + Vector3(0, 0.05, 0))
	crepe.rotation = Vector3.ZERO
	_fold(crepe, 0.0)
	_pause = 1.5
	var tween := create_tween()
	var up := crepe.position
	var flat := Vector3(0, 0.016, 0)
	tween.tween_method(func(t: float) -> void: crepe.position = up.lerp(flat, t) + Vector3(0, sin(t * PI) * 0.1, 0), 0.0, 1.0, 0.45)
	tween.tween_callback(sound.bind("restaurant_carts_plop", PAN, -14.0, 1.4))
	tween.tween_method(func(t: float) -> void: _fold(crepe, t), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(t: float) -> void: _fold(crepe, t), 1.0, 2.0, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(crepe, "transform", end, 0.25)


## Where a folded crêpe lies: points together, like a clover.
func _resting(i: int) -> Transform3D:
	var way := deg_to_rad(90.0 * i + 10.0)
	return Transform3D(Basis(Vector3.UP, way), Basis(Vector3.UP, way) * Vector3(0.014, 0, 0.014) + Vector3(0, 0.0125 + i * 0.0006, 0))


func _fill_ladle() -> void:
	if spirit > 0:
		Captions.say(self, "One measure. The other is for the cook.")
		return
	spirit = 1
	warm = 0.0
	fly(_bottle, RestCartsKit.set_at(LADLE + Vector3(0.21, 0.12, 0), Vector3(0, 0, 108)), 0.5, 0.1, func() -> void:
		sound("hotel_pour", LADLE, -14.0, 1.4)
		_refresh()
		get_tree().create_timer(0.5, false).timeout.connect(func() -> void: fly(_bottle, Transform3D(Basis.IDENTITY, LIQUEUR), 0.5, 0.1)))


func _pour_ladle() -> void:
	if crepes == 0 or not butter:
		Captions.say(self, "There is nothing under it yet but copper.")
		return
	spirit = 2
	fly(_ladle, RestCartsKit.set_at(PAN + Vector3(0.05, 0.12, 0.02), Vector3(0, 0, 70)), 0.45, 0.08, func() -> void:
		_ladle_fill.hide()
		sound("hotel_pour", PAN, -12.0, 1.2)
		get_tree().create_timer(0.4, false).timeout.connect(func() -> void: fly(_ladle, Transform3D(Basis.IDENTITY, LADLE), 0.5, 0.08)))
	_point_at(find("pan"))


func _hold(which: Thing, delta: float) -> void:
	_clock += delta
	match which.id:
		"orange":
			_rub(delta)
		"ladle":
			if spirit == 1:
				var over := Transform3D(Basis.IDENTITY, Vector3(0.155 + sin(_clock * 3.0) * 0.008, TOP + 0.075, 0.12))
				_ladle.transform = _ladle.transform.interpolate_with(over, 1.0 - exp(-8.0 * delta))
				if lit:
					warm = minf(warm + delta / 3.0, 1.0)
		"pan":
			if spirit == 2 or _burn > 0.0:
				_tilt = move_toward(_tilt, 1.0, delta * 2.0)
				_way += delta * 2.6
				if _tilt >= 0.95 and spirit == 2 and not flamed and _burn <= 0.0:
					_try_to_light()


func _let_go(which: Thing) -> void:
	_rubbing.stop()
	match which.id:
		"ladle":
			fly(_ladle, Transform3D(Basis.IDENTITY, LADLE), 0.35, 0.03)
			if spirit == 1:
				Captions.say(self, "Warm. It will catch now." if warm >= 0.7 else "There is no flame under it." if not lit else "Barely warm. A little longer.")
		"orange":
			var home := find("orange").home
			if zest < 1.0:
				fly(_orange, home, 0.3, 0.02)
				fly(_lump, Transform3D(Basis.IDENTITY, Vector3(-0.255, TOP + 0.009, 0.05)), 0.3, 0.02)


func _rub(delta: float) -> void:
	if zest >= 1.0:
		_play(_rubbing, false)
		return
	zest = minf(zest + delta / 3.2, 1.0)
	_play(_rubbing, true)
	var up := Vector3(-0.27, TOP + 0.13, 0.14)
	_orange.transform = _orange.transform.interpolate_with(Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), _clock * 1.4), up), 1.0 - exp(-10.0 * delta))
	_lump.position = _lump.position.lerp(up + Vector3(0.042, 0.036 + sin(_clock * 16.0) * 0.016, 0.02), 1.0 - exp(-14.0 * delta))
	_lump_paint.albedo_color = Color("f6f2ea").lerp(Color("f09a34"), zest)
	if zest >= 1.0:
		_rubbing.stop()
		sound("restaurant_carts_plop", PAN, -10.0, 1.2)
		fly(_lump, Transform3D(Basis.IDENTITY, PAN + Vector3(-0.03, 0.015, 0.04)), 0.45, 0.1, _refresh)
		fly(_orange, find("orange").home, 0.5, 0.05)
		Captions.say(self, "The sugar has taken all the perfume." if butter else "Orange sugar. It goes in with the butter.")


func _try_to_light() -> void:
	if not lit:
		if fmod(_clock, 2.5) < 0.05:
			Captions.say(self, "There is no flame to tilt it to.")
		return
	if warm < 0.6:
		return # The pan is warming it. See _work.
	_burn = 1.0
	_caught = 0.0
	_way = 0.6
	sound("restaurant_carts_ignite", PAN, 0.0)
	fact("suzette_lit")
	_refresh()


func _work(delta: float) -> void:
	_clock += delta
	_look_where()
	if lit and sugar and not butter:
		caramel = minf(caramel + delta / 9.0, 2.0)
	if lit and spirit == 2 and not flamed:
		warm = minf(warm + delta / 5.0, 1.0)
	if _busy == null or _busy.id != "pan":
		_tilt = move_toward(_tilt, 0.0, delta * 2.0)
	var swirl := Basis(Vector3(cos(_way), 0, sin(_way)), 0.09 * _tilt) if _burn > 0.0 else Basis(Vector3.RIGHT, -0.24 * _tilt)
	_pan.basis = _pan.basis.slerp(swirl, 1.0 - exp(-9.0 * delta))
	if _burn > 0.0:
		_caught = minf(_caught + delta * 0.9, 1.0)
		_burn = maxf(_burn - delta / BURNS, 0.0)
		if _burn <= 0.0:
			flamed = true
			lit = false
			_refresh()
			Captions.say(self, "Out by itself. That was the whole trick.")
	_show_fire()
	_show_sauce()


func _show_fire() -> void:
	var burns := _burn > 0.0
	_play(_burning, burns)
	_light.visible = burns
	for i: int in _fires.size():
		_fires[i].visible = burns
		if burns:
			var strong := smoothstep(0.0, 0.35, _burn) * (0.85 + 0.35 * _tilt)
			RestCartsKit.heat(_fires[i], &"strength", strong)
			RestCartsKit.heat(_fires[i], &"spread", smoothstep(i * 0.12, 0.55 + i * 0.12, _caught))
			RestCartsKit.heat(_fires[i], &"turned", _way)
	if burns:
		var flicker := 0.82 + 0.12 * sin(_clock * 13.0) + 0.08 * sin(_clock * 31.0 + 1.0)
		_light.light_energy = 0.75 * _caught * smoothstep(0.0, 0.4, _burn) * flicker
		_light.position = PAN + Vector3(sin(_way) * 0.05, 0.2, cos(_way) * 0.05 + 0.03)


func _show_sauce() -> void:
	var melted := sugar and caramel > 0.12
	_sauce.visible = melted
	_grains.visible = sugar and caramel < 0.5
	_grains.scale = Vector3(1.0 + caramel, maxf(1.0 - caramel * 1.9, 0.05), 1.0 + caramel)
	var bubbling := lit and sugar and (caramel > 0.3 or butter)
	_steam.visible = bubbling
	_play(_simmer, bubbling)
	if not melted:
		return
	var tint := Color("e9d08c").lerp(Color("c06a1a"), smoothstep(0.2, 1.0, caramel)).lerp(Color("2c1006"), smoothstep(1.25, 2.0, caramel))
	if butter:
		tint = tint.lerp(Color("d99a38"), 0.45)
	if butter and zest >= 1.0:
		tint = tint.lerp(Color("e07c1c"), 0.4)
	_paint.set_shader_parameter(&"color", tint)
	_paint.set_shader_parameter(&"froth", tint.lerp(Color("ffe9b8"), 0.55))
	_paint.set_shader_parameter(&"boil", 0.0 if not bubbling else 0.75 if butter else clampf(caramel, 0.2, 0.6))
	_paint.set_shader_parameter(&"thick", 0.25 if butter else 0.6)
	_sauce.scale = Vector3.ONE * (0.965 if butter else 0.86)
	_sauce.position.y = 0.0115 if butter else 0.0075


func _refresh() -> void:
	_flame.visible = lit
	_curl.visible = false
	for i: int in MOST:
		_folded[i].visible = i < crepes
		if i < crepes:
			_folded[i].transform = _resting(i)
			_fold(_folded[i], 2.0)
	for i: int in _stack.size():
		_stack[i].visible = i < _stack.size() - crepes
	_lump.visible = zest < 1.0
	_lump_paint.albedo_color = Color("f6f2ea").lerp(Color("f09a34"), zest)
	_ladle_fill.visible = spirit == 1
	_show_sauce()
	_show_fire()


func quality() -> float:
	var brown := 1.0 - clampf(absf(caramel - 0.95) - 0.2, 0.0, 0.8) / 0.8
	return clampf(0.35 * brown + 0.2 * zest + (0.35 if flamed else 0.0) + 0.025 * crepes, 0.0, 1.0)


func _serve() -> void:
	var player := _station.player
	var made := held({"count": crepes, "quality": quality(), "caramel": caramel, "zest": zest, "flamed": flamed, "left": 1.0})
	sugar = false
	caramel = 0.0
	butter = false
	zest = 0.0
	crepes = 0
	spirit = 0
	warm = 0.0
	flamed = false
	lit = false
	_lump.position = Vector3(-0.255, TOP + 0.009, 0.05)
	sound("hotel_china", DISH, -8.0)
	_refresh()
	if player != null:
		_station.leave()
		Hands.of(player).take(made)
	else:
		made.free()


## A plate of them, to eat in three bites. They are not one of the seven courses.
static func held(data: Dictionary) -> Held:
	var made := Held.new(&"crepes_suzette", "Crêpes Suzette", Vector3(0.28, 0.08, 0.28))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.34, -0.55))
	made.data = data.duplicate()
	made.verb = "Taste"
	draw(made)
	made.on_use = func(player: Player) -> void:
		made.data["left"] = float(made.data.left) - 0.34
		Sounds.play(made, "bite", Vector3.ZERO, -8.0)
		Captions.say(made, taste(made.data))
		if float(made.data.left) > 0.05:
			draw(made)
			return
		Hands.of(player).discard()
		var plate := Held.new(&"dirty_plate", "Empty plate", Vector3(0.28, 0.05, 0.28))
		plate.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.34, -0.55))
		plate.data = {"course": "crepes", "left": 0.0}
		draw(plate)
		Hands.of(player).take(plate)
	return made


static func draw(on: Held) -> void:
	for old: Node in on.get_children():
		old.free()
	RestDish._turned(on, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.136, 0.02), Vector2(0.137, 0.023), Vector2(0.088, 0.011), Vector2(0, 0.009)], RestDish.PLATE)
	RestDish._turned(on, [Vector2(0.121, 0.0195), Vector2(0.131, 0.0228)], RestDish.RIM)
	var left := ceili(int(on.data.get("count", 0)) * clampf(float(on.data.get("left", 0.0)), 0.0, 1.0))
	if left > 0:
		var gloss := MeshInstance3D.new()
		gloss.mesh = RestCartsKit.orb(Vector3(0.17, 0.009, 0.16), Blocks.material("#c8701c r0.1"), 24)
		gloss.position.y = 0.0125
		on.add_child(gloss)
	for i: int in left:
		var node := MeshInstance3D.new()
		node.mesh = RestCartsKit.cached("crepe folded", func() -> Mesh:
			var quarter := RestCartsKit.cached("crepe quarter", _quarter)
			var parts: Array = []
			for j: int in 4:
				parts.append([quarter, RestCartsKit.set_at(Vector3(0, j * 0.0026, 0), Vector3(0, j * 1.5, j * 0.8), Vector3.ONE * (0.98 - j * 0.012))])
			return RestCartsKit.gather(parts))
		node.transform = RestCartsKit.set_at(Vector3(-0.055 + i * 0.022, 0.0145 + i * 0.004, -0.045 + i * 0.006), Vector3(0, -18 + i * 13, 4))
		on.add_child(node)
	Blocks.light_from_probes(on)


static func taste(data: Dictionary) -> String:
	var brown := float(data.get("caramel", 1.0))
	if brown > 1.55:
		return "Bitter, in a grown-up way."
	if not bool(data.get("flamed", false)):
		return "Lovely, and quite drunk. The fire would have helped."
	if float(data.get("zest", 0.0)) < 1.0:
		return "Butter, sugar, smoke. The orange was only watching."
	if float(data.get("quality", 0.0)) > 0.85:
		return "Orange, butter and a little smoke. Suzette was lucky."
	return "Sweet and warm, and gone too soon."


## Goes to a moment of the work, for pictures. See data/views.json.
func moment(which: String) -> void:
	_put_down()
	sugar = which != "start"
	caramel = 0.7 if which == "caramel" else 0.95
	butter = which in ["folded", "flames"]
	zest = 1.0 if butter else 0.0
	crepes = 4 if which == "flames" else 3 if butter else 0
	lit = which != "start"
	spirit = 2 if which == "flames" else 0
	_burn = 0.75 if which == "flames" else 0.0
	_caught = 0.8
	_refresh()
	_look_where()
	_station.view.transform = _eye_at
	_point_at(null)
