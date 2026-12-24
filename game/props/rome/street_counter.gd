class_name RomeStreetCounter
extends Prop
## The cookshop's counter, with jars sunk in it to their necks. The ladle works for
## anyone: it finds a clean bowl by itself. The keeper's side is -Z.

const JARS: Array[float] = [-1.15, -0.45, 0.25]
const TOP := 0.95

var served := 0

var _ladle: Node3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 3:
		handle(["Ladle out some stew", "Pour a cup of wine", "Take a dish of olives"][i], Vector3(0.42, 0.24, 0.5), Vector3(JARS[i], TOP + 0.06, 0), func(player: Player) -> void: serve(i, player))
	var lid := BowlingAssembly.new()
	lid.lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.14, 0.012), Vector2(0.12, 0.024), Vector2(0.03, 0.03), Vector2(0.02, 0.045), Vector2(0.03, 0.06), Vector2(0, 0.066)], Vector3((JARS[0] + JARS[1]) / 2.0, TOP, 0.2), "#8a6238 r0.75", Vector3.ZERO, 20)
	part(lid.build(), Vector3.ZERO)
	_ladle = pivot(_rest())
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.03, 0.008), Vector2(0.042, 0.035), Vector2(0.038, 0.034), Vector2(0.026, 0.012), Vector2(0, 0.006)], Vector3.ZERO, "#7a5a30 r0.4 m0.8", Vector3.ZERO, 16)
	made.tube([Vector3(0.04, 0.034, 0), Vector3(0.05, 0.2, 0), Vector3(0.05, 0.34, 0), Vector3(0.03, 0.37, 0), Vector3(0.015, 0.35, 0)], 0.0055, "#7a5a30 r0.4 m0.8")
	part(made.build(), Vector3.ZERO, _ladle)
	handle("Leave the dish to be washed", Vector3(0.4, 0.24, 0.5), Vector3(1.32, TOP + 0.08, 0), _wash)
	RomeStreet.steam(self, Vector3(JARS[0], TOP + 0.02, 0), 0.12)


func _rest() -> Vector3:
	return Vector3(JARS[0] - 0.05, TOP - 0.13, -0.03)


func serve(jar: int, player: Player) -> void:
	if _busy:
		return
	var hands := Hands.of(player)
	var wanted: StringName = [&"rome_bowl", &"rome_cup", &"rome_dish"][jar]
	var item := hands.item
	if item == null or item.id != wanted:
		item = [RomeStreetVessel.bowl, RomeStreetVessel.cup, RomeStreetVessel.dish][jar].call()
		hands.take(item)
		sound("rome_street_clay", Vector3(JARS[jar], TOP, 0), -10.0)
	served += 1
	if jar == 2:
		RomeStreetVessel.serve(item, "Olives", "", [], ["Green, black, and one opinion.", "Olives. The pits are for making a point."])
		sound("rome_street_clay", Vector3(JARS[jar], TOP, 0), -14.0, 1.3)
		hands.describe()
		return
	_busy = true
	if jar == 0: # Down into the jar and up again.
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_ladle, "position:y", TOP - 0.3, 0.22)
		tween.tween_property(_ladle, "position", Vector3(JARS[0], TOP + 0.12, 0.05), 0.4)
		tween.tween_property(_ladle, "rotation:z", 0.9, 0.25)
		tween.tween_property(_ladle, "rotation:z", 0.0, 0.2)
		tween.tween_property(_ladle, "position", _rest(), 0.35)
	sound("rome_street_ladle" if jar == 0 else "rome_street_pour", Vector3(JARS[jar], TOP, 0), -8.0)
	await get_tree().create_timer(0.75, false).timeout
	_busy = false
	if not is_instance_valid(item) or hands.item != item:
		return
	if jar == 0:
		var pot := RomeStreetPot.of(self)
		var recipe: Dictionary = pot.recipe() if pot != null else {"title": "Bowl of stew", "paint": "#7a4a22 r0.35", "bits": ["#a07a3a r0.5"], "lines": ["Hot."]}
		RomeStreetVessel.serve(item, recipe.title, recipe.paint, recipe.bits, recipe.lines, true)
	else:
		RomeStreetVessel.serve(item, "Cup of wine", "#3c0a14 r0.12", [], ["Thin, warm and proud of itself.", "It is better sitting down. Most of Rome is."])
	hands.describe()


func _wash(player: Player) -> void:
	var item := Hands.of(player).item
	if item != null and item.id in [&"rome_bowl", &"rome_cup", &"rome_dish"]:
		Hands.of(player).discard()
		sound("rome_street_clay", Vector3(1.32, TOP, 0), -8.0)
	else:
		Captions.say(self, "Dirty dishes go here. Nobody washes them. They are always clean.")


func capture() -> Variant:
	return served


func restore(state: Variant) -> void:
	served = int(state)
