class_name ShopCup
extends Held
## A cafe cup. It holds tea, coffee or cocoa, or water from any tap, by the same
## rule as other cups: `data.water` is how full it is.

const DRINKS: Dictionary[String, Array] = {
	"tea": ["Cup of tea", "8a4a1c", "Strong. Somebody knows how you take it."],
	"coffee": ["Cup of coffee", "2a160c", "Hot, and a little salty."],
	"cocoa": ["Cup of cocoa", "5a3320", "It tastes like being let stay up."],
	"water": ["Cup of water", "5a8a8c", "Fresh. You checked."],
}
const STEAM := preload("res://game/props/aquarium/shop_steam.gdshader")

static var _steam_material: ShaderMaterial
static var _china: ArrayMesh

var _liquid: MeshInstance3D
var _steam: MeshInstance3D
var _shown := -1.0


func _init(drink := "") -> void:
	super(&"cup", "Cafe cup", Vector3(0.09, 0.07, 0.08))
	data = {"water": 1.0 if not drink.is_empty() else 0.0, "drink": drink}
	pose = Transform3D(Basis(Vector3.UP, -0.5), Vector3(0.17, -0.22, -0.4))
	on_use = _drink
	add_child(china())
	_liquid = MeshInstance3D.new()
	_liquid.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0, 0.0004)]), null, 20)
	add_child(_liquid)
	_steam = steam(0.07, 0.12)
	_steam.position.y = 0.055
	add_child(_steam)
	_refresh()


static func china_mesh() -> ArrayMesh:
	if _china != null:
		return _china
	var mesh := ShopMesh.rough(0.5)
	var white := Color("e9e2ce")
	mesh.turned([Vector2(0.018, 0), Vector2(0.021, 0.006), Vector2(0.032, 0.022), Vector2(0.038, 0.062), Vector2(0.0395, 0.066), Vector2(0.0365, 0.065), Vector2(0.0305, 0.024), Vector2(0.018, 0.009), Vector2(0, 0.008)], Vector3.ZERO, white, 22)
	mesh.turned([Vector2(0.0365, 0.05), Vector2(0.0382, 0.052), Vector2(0.0385, 0.0565), Vector2(0.0378, 0.058)], Vector3.ZERO, Color("1f5a52"), 22)
	mesh.rod([Vector3(0.036, 0.054, 0), Vector3(0.05, 0.056, 0), Vector3(0.058, 0.044, 0), Vector3(0.052, 0.03, 0), Vector3(0.034, 0.026, 0)], 0.0038, white, 6)
	_china = mesh.commit(ShopMesh.finish(0.22))
	return _china


static func china() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = china_mesh()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func steam(wide: float, tall: float) -> MeshInstance3D:
	if _steam_material == null:
		_steam_material = ShaderMaterial.new()
		_steam_material.shader = STEAM
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, tall)
	quad.center_offset = Vector3(0, tall / 2.0, 0)
	quad.material = _steam_material
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


func fill(drink: String) -> void:
	data["drink"] = drink
	data["water"] = 1.0
	_refresh()


func _process(_delta: float) -> void:
	if float(data.water) != _shown: # Filled at a tap.
		if String(data.drink).is_empty():
			data["drink"] = "water"
		_refresh()
		var hands := get_parent() as Hands
		if hands != null:
			hands.describe()


func _refresh() -> void:
	_shown = float(data.water)
	var drink := String(data.drink)
	var some := _shown > 0.01 and not drink.is_empty()
	title = DRINKS[drink][0] if some else "Empty cup"
	verb = "Drink" if some else ""
	_liquid.visible = some
	_steam.visible = some and drink != "water"
	if some:
		_liquid.position.y = 0.014 + 0.042 * _shown
		_liquid.scale = Vector3.ONE * lerpf(0.72, 1.02, _shown)
		_liquid.material_override = Blocks.material("#%s r0.06" % DRINKS[drink][1])


func _drink(player: Player) -> void:
	if float(data.water) <= 0.01:
		return
	var first := float(data.water) >= 0.99
	data["water"] = maxf(float(data.water) - 0.25, 0.0)
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -14.0, 0.7)
	if first:
		Captions.say(self, DRINKS[String(data.drink)][2])
	if float(data.water) <= 0.01:
		data["drink"] = ""
	_refresh()
	Hands.of(player).describe()
