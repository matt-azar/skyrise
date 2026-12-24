class_name MoonLivingFood
extends Held
## Something from the galley to carry and eat. A pouch wants water and kneading first, a frozen
## dinner wants the oven, and a cup is only drunk.

enum Kind { POUCH, TUBE, DINNER, CUP, LEAF, CAKE }

## id: title, kind, the water it wants, color of the food, what is said at the end of it.
const FOODS: Dictionary[String, Array] = {
	"chicken": ["Chicken à la king", Kind.POUCH, "hot", "#d9b778", "Chicken à la king. The king was not consulted."],
	"soup": ["Pea soup", Kind.POUCH, "hot", "#8a9a44", "Pea soup. It holds the shape of the spoon."],
	"hash": ["Beef hash", Kind.POUCH, "hot", "#8a5a38", "Beef hash. It tastes of a Tuesday in Ohio."],
	"shrimp": ["Shrimp cocktail", Kind.POUCH, "cold", "#d8785a", "Shrimp cocktail. Really good. Nobody can explain it."],
	"potato": ["Potato salad", Kind.POUCH, "cold", "#e2d49a", "Potato salad. Somebody's picnic, a long way off."],
	"peaches": ["Peaches", Kind.POUCH, "cold", "#e09a3c", "Peaches. You drink the last of it from the corner."],
	"applesauce": ["Applesauce", Kind.TUBE, "", "#d6b25c", "Applesauce. You have rolled the tube up like toothpaste."],
	"dinner": ["Frozen dinner", Kind.DINNER, "", "#7a4a30", "Salisbury steak. The peas stayed put. Mostly."],
}

var food := ""
var kind := Kind.POUCH
var water := ""
var kneads := 0
var cooked := false
var bites := 0

var _inside: MeshInstance3D
var _said_dry := false


## A cup has a `tint` for what is in it and says a line for each sip. Leaves and cake
## say the last of `lines` when they are gone.
func _init(new_food: String, new_kind := Kind.POUCH, new_title := "", tint := "", lines: Array[String] = []) -> void:
	food = new_food
	kind = FOODS[food][1] if FOODS.has(food) else new_kind
	super(StringName("moon_food:" + food), String(FOODS[food][0]) if FOODS.has(food) else new_title, Vector3(0.12, 0.05, 0.12))
	mass = 0.1
	on_use = _use
	if not lines.is_empty():
		data = {"tastes": lines, "last": lines[-1]}
	_make(tint)
	_describe()


func _add(to: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(node)
	return node


func needs_water() -> bool:
	return kind == Kind.POUCH and water.is_empty()


func add_water(temperature: String) -> void:
	water = temperature
	(_inside.mesh as Mesh).surface_set_material(0, Blocks.material(String(FOODS[food][3]) + " r0.35"))
	_inside.scale = Vector3(1, 1.9, 1)
	_describe()


func cook() -> void:
	cooked = true
	title = "Hot dinner"
	_describe()
	verb = "Eat"


func _describe() -> void:
	match kind:
		Kind.POUCH:
			if water.is_empty():
				title = "%s, dry" % FOODS[food][0]
				verb = "Eat it dry"
			else:
				title = String(FOODS[food][0])
				verb = "Knead" if kneads < 3 else "Eat"
		Kind.TUBE:
			verb = "Squeeze"
		Kind.DINNER:
			verb = "Eat it frozen" if not cooked else "Eat"
		Kind.LEAF, Kind.CAKE:
			verb = "Eat"
		_:
			verb = "Drink"
	if is_inside_tree() and get_parent() is Hands:
		(get_parent() as Hands).describe()


func _use(player: Player) -> void:
	match kind:
		Kind.CUP:
			_sip()
			return
		Kind.POUCH:
			if water.is_empty() and not _said_dry:
				_said_dry = true
				Sounds.play(self, "crunch", Vector3.ZERO, -6.0)
				Captions.say(self, "Like biting a sponge. The label says to add %s water." % FOODS[food][2])
				return
			if not water.is_empty() and kneads < 3:
				kneads += 1
				Sounds.play(self, "moon_living_squish", Vector3.ZERO, -6.0, randf_range(0.9, 1.15))
				var press := create_tween()
				press.tween_property(self, "scale", Vector3(1.15, 0.75, 1.1), 0.12)
				press.tween_property(self, "scale", Vector3.ONE, 0.25)
				_describe()
				return
		Kind.DINNER:
			if not cooked and not _said_dry:
				_said_dry = true
				Sounds.play(self, "clink", Vector3.ZERO, -6.0)
				Captions.say(self, "It rings like a bell. There's an oven.")
				return
	bites += 1
	Sounds.play(self, "moon_living_squeeze" if kind == Kind.TUBE else "crunch" if kind == Kind.LEAF else "bite", Vector3.ZERO, -5.0, randf_range(0.92, 1.08))
	if kind == Kind.TUBE or kind == Kind.POUCH:
		scale.y *= 0.8
	else:
		scale *= 0.9
	if bites >= 3:
		_finish(player)


func _finish(player: Player) -> void:
	var last := String(data.get("last", FOODS[food][4] if FOODS.has(food) else ""))
	if kind == Kind.POUCH and not water.is_empty() and water != String(FOODS[food][2]):
		last = "%s, %s. It isn't wrong, exactly." % [FOODS[food][0], "hot" if water == "hot" else "stone cold"]
	elif (kind == Kind.POUCH and water.is_empty()) or (kind == Kind.DINNER and not cooked):
		last = "You ate it anyway. Nobody saw."
	Captions.say(player, last)
	if kind != Kind.LEAF:
		MoonBase.enter(player, "supper")
	Hands.of(player).discard()


func _sip() -> void:
	var tastes: Array = data.tastes
	Sounds.play(self, "moon_living_sip", Vector3.ZERO, -6.0)
	Captions.say(self, String(tastes[mini(bites, tastes.size() - 1)]))
	bites += 1
	_inside.position.y -= 0.02
	_inside.scale *= 0.94
	if bites >= tastes.size():
		_inside.hide()
		title = "Empty cup"
		verb = ""
		id = &"moon_dish"
		(get_parent() as Hands).describe()


func _make(tint: String) -> void:
	if FOODS.has(food):
		tint = String(FOODS[food][3])
	match kind:
		Kind.CUP:
			_add(self, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.037, 0.085), Vector2(0.039, 0.087), Vector2(0.036, 0.088), Vector2(0.03, 0.01), Vector2(0, 0.008)]), Blocks.material("#e9ebe5 r0.4")), Vector3.ZERO)
			_inside = _add(self, Shapes.lathe(PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.02, 0.003), Vector2(0, 0.005)]), Blocks.material(tint + " r0.12")), Vector3(0, 0.074, 0))
			size = Vector3(0.08, 0.09, 0.08)
			pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0)), Vector3(0.18, -0.26, -0.42))
		Kind.LEAF:
			var leaf := MeshInstance3D.new()
			leaf.mesh = MoonLivingKit.lettuce()
			leaf.material_override = MoonLivingKit.thin(tint, 0.6)
			add_child(leaf)
			pose = Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Vector3(0.17, -0.24, -0.42))
		Kind.CAKE:
			_add(self, MoonLivingKit.wedge(0.13, 0.075, TAU / 8.0, tint), Vector3(0, 0.008, -0.07))
			_add(self, Blocks.cylinder_mesh(Vector3(0.16, 0.008, 0.16), "#e9ebe5 r0.4"), Vector3(0, 0.004, 0))
			pose = Transform3D(Basis.from_euler(Vector3(0.4, 0.4, 0)), Vector3(0.16, -0.25, -0.45))
		Kind.POUCH:
			# Clear plastic with the food in it, and a nozzle.
			_add(self, Blocks.rounded_mesh(Vector3(0.115, 0.022, 0.15), 0.01, "#dfe6e4 r0.12 a0.35"), Vector3(0, 0.016, 0))
			_inside = _add(self, Blocks.rounded_mesh(Vector3(0.095, 0.014, 0.1), 0.006, tint + " r0.95"), Vector3(0, 0.013, 0.012))
			_inside.mesh = _inside.mesh.duplicate() as Mesh
			_add(self, Blocks.box_mesh(Vector3(0.115, 0.004, 0.014), "#dfe2dc r0.4"), Vector3(0, 0.016, -0.08))
			_add(self, Blocks.cylinder_mesh(Vector3(0.016, 0.03, 0.016), "#d2571e r0.4"), Vector3(0, 0.016, -0.098)).rotation.x = PI / 2.0
			_label(String(FOODS[food][0]).to_upper(), Vector3(0, 0.029, 0.035), 0.0085)
			_label("ADD %s WATER" % String(FOODS[food][2]).to_upper(), Vector3(0, 0.029, 0.052), 0.006)
			pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.15, 0)), Vector3(0.17, -0.2, -0.42))
		Kind.TUBE:
			_add(self, Blocks.rounded_mesh(Vector3(0.045, 0.026, 0.13), 0.01, "#b4b9bb r0.3 m0.7"), Vector3(0, 0.014, 0))
			_add(self, Blocks.cylinder_mesh(Vector3(0.02, 0.022, 0.02), "#d2571e r0.4"), Vector3(0, 0.014, -0.075)).rotation.x = PI / 2.0
			_label("APPLESAUCE", Vector3(0, 0.029, 0.0), 0.009, PI / 2.0)
			pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.17, -0.2, -0.42))
		Kind.DINNER:
			_add(self, Blocks.rounded_mesh(Vector3(0.23, 0.018, 0.17), 0.008, "#c9cdd0 r0.25 m0.8"), Vector3(0, 0.01, 0))
			_add(self, Blocks.rounded_mesh(Vector3(0.1, 0.014, 0.075), 0.006, tint + " r0.6"), Vector3(-0.045, 0.022, 0.03))
			_add(self, Blocks.rounded_mesh(Vector3(0.075, 0.012, 0.075), 0.005, "#7d9a3e r0.6"), Vector3(0.06, 0.021, 0.03))
			_add(self, Blocks.rounded_mesh(Vector3(0.19, 0.014, 0.05), 0.006, "#ece2c4 r0.7"), Vector3(0, 0.022, -0.045))
			size = Vector3(0.23, 0.04, 0.17)
			pose = Transform3D(Basis.from_euler(Vector3(0.45, 0.1, 0)), Vector3(0.14, -0.26, -0.5))


func _label(text: String, at: Vector3, height: float, turn := 0.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("typed")
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.modulate = Color("22262a")
	label.position = at
	label.rotation = Vector3(-PI / 2.0, turn, 0)
	add_child(label)

