class_name RestCartsTube
extends Prop
## A speaking tube to the kitchen, with a whistle in its mouth. Odile Marchand answers, and
## knows how far the duck has come.

const NEAR := 6.0

var _whistle: Node3D
var _voice: Voice
var _busy := false
var _heard := 0


func _ready() -> void:
	_whistle = pivot(Vector3(0, 0.075, 0.14))
	_whistle.rotation.x = 0.5
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0.013, -0.012), Vector2(0.016, 0), Vector2(0.024, 0.02), Vector2(0.04, 0.036), Vector2(0.043, 0.037), Vector2(0.037, 0.035), Vector2(0.018, 0.016), Vector2(0, 0.01)], Blocks.material(RestCartsKit.GILT), 22), Vector3.ZERO]]), Vector3.ZERO, _whistle)
	var plug := pivot(Vector3(0, 0.03, 0), _whistle)
	part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.01), Vector2(0.012, 0.014), Vector2(0.009, 0.026), Vector2(0, 0.028)], Blocks.material("#efeadd r0.22"), 18), Vector3.ZERO, plug)
	tube([Vector3(0, 0.052, 0), Vector3(0.012, 0.03, 0.03), Vector3(0.03, -0.03, 0.035), Vector3(0.02, -0.07, 0.0)], 0.0014, RestCartsKit.GILT, _whistle)
	words("KITCHEN", 0.015, Vector3(0, -0.052, 0.018), Color("b08a45"), "deco")
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.18), -2.0)
	handle("Speak to the kitchen", Vector3(0.17, 0.26, 0.24), Vector3(0, 0.04, 0.1), func(_player: Player) -> void: call_down(plug))
	Blocks.light_from_probes(self)


## Blows the whistle at the other end, and waits for the chef.
func call_down(plug: Node3D) -> void:
	if _busy or _voice.is_speaking():
		return
	_busy = true
	sound("penthouse_kitchen_steam", Vector3(0, 0.1, 0.15), -20.0, 1.8)
	var tween := create_tween()
	tween.tween_property(plug, "position", Vector3(0.04, 0.0, 0.05), 0.25)
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		_voice.speak("restaurant_carts/" + answer()))
	tween.tween_interval(5.0)
	tween.tween_property(plug, "position", Vector3(0, 0.03, 0), 0.25)
	tween.tween_callback(func() -> void:
		_busy = false)


## What she would say now.
func answer() -> String:
	var floors := FloorManager.containing(self)
	var press := floors.floor_root.find_child("CartsDuck", true, false) as RestCartsDuck if floors != null else null
	_heard += 1
	if press != null:
		if press.step in [RestCartsDuck.WHOLE, RestCartsDuck.CARVED, RestCartsDuck.LOADED]:
			return "press"
		if press.step == RestCartsDuck.SAUCE:
			return "sauce" if press.sauce < 1.3 else "burning"
	var restaurant := Personne.of(self)
	if restaurant != null and restaurant.has_served("duck"):
		return ["eaten", "nobody"][_heard % 2]
	return ["duck", "nobody"][(_heard + 1) % 2]
