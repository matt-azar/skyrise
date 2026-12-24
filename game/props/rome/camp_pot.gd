class_name RomeCampPot
extends Prop
## The mess's supper, over the fire. Season it, stir it, and eat what you have made.

const FULL := 9
const BOWL := &"rome_supper"
const COLORS: Dictionary[String, Color] = {"lentils": Color("5a3d1e"), "onion": Color("a8925c"), "bacon": Color("6e3c2a"), "salt": Color("8d8a80"), "vinegar": Color("4a2320"), "fish sauce": Color("4b3216")}

## How many handfuls of each are in it.
var inside: Dictionary[String, int] = {}
var stirred := false

var _handle: Interactable
var _soup: MeshInstance3D
var _paint: StandardMaterial3D
var _simmer: AudioStreamPlayer3D
var _ladle: Node3D


func _ready() -> void:
	add_to_group(&"rome_camp_pot")
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.25
	_soup = cylinder(0.198, 0.004, Vector3(0, 0.8, 0), RomeCampKit.IRON)
	_soup.material_override = _paint
	_ladle = pivot(Vector3(0.05, 0.8, 0.02))
	tube([Vector3(0, -0.05, 0), Vector3(0.1, 0.26, 0.04), Vector3(0.12, 0.34, 0.05)], 0.008, RomeCampKit.WOOD, _ladle)
	var steam := QuadMesh.new()
	steam.size = Vector2(0.45, 0.8)
	steam.center_offset = Vector3(0, 0.4, 0)
	var vapor := ShaderMaterial.new()
	vapor.shader = load("res://game/props/pier/food_steam.gdshader") as Shader
	steam.material = vapor
	part(steam, Vector3(0, 0.84, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 3:
		RomeFlame.add(self, Vector3([-0.12, 0.13, 0.01][i], 0.08, [0.06, 0.02, -0.12][i]), [0.4, 0.34, 0.46][i])
	_simmer = loop("loop_rome_camp_simmer", Vector3(0, 0.8, 0), -14.0, 7.0)
	_simmer.autoplay = true
	_simmer.play()
	var fire := loop("loop_rome_fire", Vector3(0, 0.3, 0), -9.0, 12.0)
	fire.autoplay = true
	fire.play()
	_handle = handle("", Vector3(0.52, 0.42, 0.52), Vector3(0, 0.86, 0), _use)
	remember()
	_show()


func total() -> int:
	var sum := 0
	for many: int in inside.values():
		sum += many
	return sum


func add(what: String) -> void:
	if total() >= FULL:
		Captions.say(self, "It is as full as a pot can be. Ladle some out.")
		return
	inside[what] = inside.get(what, 0) + 1
	stirred = false
	sound("rome_camp_drop", Vector3(0, 0.8, 0), -2.0, randf_range(0.9, 1.1))
	Captions.say(self, "In go%s the %s." % ["" if what in ["lentils"] else "es", what])
	_show()


func _use(player: Player) -> void:
	if inside.is_empty():
		sound("rome_camp_stir", Vector3(0, 0.8, 0), -6.0)
		Captions.say(self, "Hot water. The makings are on the plank.")
	elif not stirred:
		stirred = true
		sound("rome_camp_stir", Vector3(0, 0.8, 0), -2.0)
		var round_it := create_tween()
		round_it.tween_property(_ladle, ^"rotation:y", _ladle.rotation.y + TAU, 1.0)
		_show()
	else:
		_ladle_out(player)


func _ladle_out(player: Player) -> void:
	var held := Held.new(BOWL, "Bowl of supper", Vector3(0.18, 0.08, 0.18))
	var bowl := MeshInstance3D.new()
	bowl.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.085, 0.045), Vector2(0.09, 0.07), Vector2(0.083, 0.07), Vector2(0.0, 0.03)]), Blocks.material(RomeCampKit.WOOD))
	held.add_child(bowl)
	var soup := MeshInstance3D.new()
	soup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.081, 0), Vector2(0, 0.001)]), Blocks.material("#ffffff"), 18)
	soup.material_override = _paint.duplicate() as Material
	soup.position.y = 0.06
	held.add_child(soup)
	held.verb = "Eat"
	held.data = {"bites": 4, "taste": verdict()}
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.14, -0.24, -0.42))
	held.on_use = func(eater: Player) -> void:
		held.data.bites = int(held.data.bites) - 1
		var left := int(held.data.bites)
		Sounds.play(eater, "rome_camp_slurp", Vector3(0, 1.5, 0), -8.0, randf_range(0.95, 1.05))
		soup.position.y = 0.034 + 0.0065 * left
		soup.scale = Vector3.ONE * (0.35 + 0.1625 * left)
		if left == 3:
			Captions.say(eater, held.data.taste)
		elif left <= 0:
			Hands.of(eater).discard()
			Captions.say(eater, "Gone. You feel like marching, or lying down.")
	Hands.of(player).take(held)
	sound("rome_camp_stir", Vector3(0, 0.8, 0), -6.0, 1.2)
	for what: String in inside.keys(): # One bowl less.
		inside[what] -= 1
		if inside[what] <= 0:
			inside.erase(what)
	stirred = not inside.is_empty()
	_show()


func verdict() -> String:
	var has := func(what: String) -> int: return inside.get(what, 0)
	if has.call("salt") >= 3:
		return "Salt, with something in it. They used to pay men in this."
	if has.call("vinegar") >= 3:
		return "It takes the bronze off the spoon."
	if has.call("fish sauce") >= 2:
		return "Fish sauce. You will be known by it until Philippi."
	if has.call("lentils") and has.call("onion") and has.call("bacon"):
		if has.call("salt") and (has.call("vinegar") or has.call("fish sauce")):
			return "That is good. That is really good. Men would march for that."
		return "Honest food. It wants salt, and a little of something sharp."
	if has.call("lentils"):
		return "Lentils. An army marches on them, and regrets it by evening."
	if has.call("bacon"):
		return "Mostly bacon. Nobody at this fire will complain."
	if has.call("onion"):
		return "Onion, in hot water. It is not even crying weather."
	return "Seasoning, in search of a supper."


func _show() -> void:
	_handle.prompt = "Stir the pot" if not stirred or inside.is_empty() else "Ladle out a bowl"
	var mixed := Color("20303a")
	var weight := 1.0
	for what: String in inside:
		var many := float(inside[what]) * (1.0 if what in ["lentils", "bacon"] else 0.5)
		mixed = mixed.lerp(COLORS[what], many * 1.5 / (weight + many * 1.5))
		weight += many
	_paint.albedo_color = mixed
	_soup.position.y = 0.755 + 0.055 * minf(total() / float(FULL), 1.0)


func capture() -> Dictionary:
	return {"inside": inside, "stirred": stirred}


func restore(state: Dictionary) -> void:
	inside.clear()
	var saved: Dictionary = state.get("inside", {})
	for what: String in saved:
		if COLORS.has(what):
			inside[what] = int(saved[what])
	stirred = bool(state.get("stirred", false))
	_show()
