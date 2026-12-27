class_name LabTalksFood
extends Held
## Something to eat or drink from Sgt. Dell's canteen. Taken with a tray in the hands, it
## goes on the tray. What it came in can be washed up.

const FOODS: Dictionary[String, Dictionary] = {
	"coffee": {"name": "Coffee", "bites": 4, "drink": true, "dish": "mug", "taste": "The coffee is hot and strong."},
	"soup": {"name": "Tomato soup", "bites": 4, "drink": true, "dish": "bowl", "taste": "Tomato soup with a little celery."},
	"water": {"name": "Glass of water", "bites": 3, "drink": true, "dish": "glass", "taste": "Cold tap water."},
	"milk": {"name": "Milk", "bites": 3, "drink": true, "dish": "bottle", "taste": "Cold milk."},
	"jelly": {"name": "Lime gelatin", "bites": 3, "dish": "cup", "taste": "Lime gelatin."},
	"cherry": {"name": "Cherry pie", "bites": 4, "dish": "plate", "taste": "Cherry pie. The cherries are tart."},
	"apple": {"name": "Apple pie", "bites": 4, "dish": "plate", "taste": "Apple pie with cinnamon."},
	"lemon": {"name": "Lemon pie", "bites": 4, "dish": "plate", "taste": "Lemon pie with meringue on top."},
	"toast": {"name": "Toast", "bites": 3, "taste": "Plain toast."},
	"sandwich": {"name": "Grilled cheese", "bites": 4, "dish": "plate", "taste": "The bread is crisp and the cheese has melted."},
	"moon": {"name": "Moon Mallow", "bites": 3, "wrap": "w_moon", "taste": "Marshmallow with a thin sugar coat."},
	"choc": {"name": "Cocoa bar", "bites": 4, "wrap": "w_choc", "taste": "Milk chocolate."},
	"nut": {"name": "Peanuts", "bites": 3, "wrap": "w_nut", "taste": "Salted peanuts."},
	"mint": {"name": "Peppermints", "bites": 4, "wrap": "w_mint", "taste": "Strong peppermint."},
	"gum": {"name": "Gum", "bites": 1, "wrap": "w_gum", "taste": "Sweet pink bubble gum."},
}
const TOASTED: Array[Color] = [Color("e9d7b0"), Color("c98f4a"), Color("6b3a1c"), Color("231710")]

const PIES: Dictionary[String, String] = {
	"cherry": "res://art/models/food_pie/food_pie.gltf", "apple": "res://art/models/food_pie/food_pie.gltf",
	"lemon": "res://art/models/food_pie_lemon/food_pie_lemon.gltf"}

static var _slices: Dictionary[String, ArrayMesh] = {}

var kind := ""


func _init(what := "coffee", brown := 1.0) -> void:
	kind = what
	var about: Dictionary = FOODS[what]
	super(StringName("lab_talks_food:" + what), about.name, Vector3(0.1, 0.11, 0.1) if about.get("drink", false) else Vector3(0.15, 0.05, 0.15))
	data = {"bites": int(about.bites), "brown": brown}
	pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.19, -0.27, -0.46))
	on_use = func(player: Player) -> void: bite(player)
	_show()


## Gives food to the player: onto their tray if they carry one with room on it.
static func serve(player: Player, food: Held) -> void:
	var hands := Hands.of(player)
	var tray := hands.item as LabTalksTray
	if tray != null and tray.add(food):
		hands.describe()
		return
	hands.take(food)


## True for a dish with nothing left in it.
func is_empty() -> bool:
	return data.bites <= 0


## Where it is on somebody's tray, the hands hold the tray.
func bite(player: Player) -> void:
	if is_empty():
		return
	var about: Dictionary = FOODS[kind]
	var full: int = about.bites
	if data.bites == full:
		if about.has("wrap"):
			Sounds.play(player.camera, "lab_talks_wrapper", Vector3(0, -0.15, -0.35), -8.0)
		Captions.say(player, _taste())
	data.bites = int(data.bites) - 1
	Sounds.play(player.camera, "slurp" if about.get("drink", false) else "bite", Vector3(0, -0.1, -0.3), -9.0, randf_range(0.92, 1.08))
	if data.bites == 0:
		Facts.announce(&"device_used", "lab_talks.pie" if kind in ["cherry", "apple", "lemon"] else "lab_talks.ate." + kind)
		if not about.has("dish") and get_parent() is Hands:
			Hands.of(player).discard()
			return
	_show()
	Hands.of(player).describe()


func _taste() -> String:
	var brown: float = data.brown
	if kind == "toast":
		return "The bread is barely toasted." if brown < 0.5 else ("The toast is golden and crisp." if brown < 1.6 else "The toast is burned.")
	if kind == "sandwich":
		return "The cheese has not melted." if brown < 0.5 else (FOODS[kind].taste if brown < 1.7 else "The bread is burned at the edges.")
	return FOODS[kind].taste


func _show() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.free()
	var about: Dictionary = FOODS[kind]
	var left: int = data.bites
	verb = "" if left <= 0 else ("Drink" if about.get("drink", false) else "Eat")
	title = String(about.name) if left > 0 else ("Empty " + String(about.get("dish", "wrapper")))
	var node := MeshInstance3D.new()
	node.mesh = shape(kind, float(left) / float(about.bites), data.brown)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


## Bread from pale to black, for 0 to 3.
static func toasted(brown: float) -> Color:
	var from := clampi(int(brown), 0, 2)
	return TOASTED[from].lerp(TOASTED[from + 1], clampf(brown - from, 0.0, 1.0))


static func slice(brown: float) -> Mesh:
	var outline := PackedVector2Array([Vector2(-0.046, -0.05), Vector2(0.046, -0.05), Vector2(0.048, 0.02), Vector2(0.056, 0.034), Vector2(0.044, 0.05), Vector2(0, 0.056), Vector2(-0.044, 0.05), Vector2(-0.056, 0.034), Vector2(-0.048, 0.02)])
	return Shapes.prism(outline, 0.013, Blocks.material("#%s r0.95" % toasted(snappedf(brown, 0.1)).to_html(false)))


## A slice of pie with its point toward the eater, smaller once some of it is eaten.
static func wedge(what: String, share := 1.0) -> ArrayMesh:
	var long := 0.1 * lerpf(0.35, 1.0, share) / 0.15
	var turn := Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(long, 0.95, long * 0.84))
	return LabTalksKit.join([[_slice_of(what), Transform3D(turn, Vector3(0, 0, 0.05 - long * 0.073))]])


## The model of a slice in two finishes, crust and filling, so that a pie of them costs little to draw.
static func _slice_of(what: String) -> ArrayMesh:
	if _slices.has(what):
		return _slices[what]
	var scene := (load(PIES[what]) as PackedScene).instantiate()
	var from := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var finishes: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	for i: int in 2:
		finishes[i].begin(Mesh.PRIMITIVE_TRIANGLES)
		finishes[i].set_material(from.surface_get_material(i))
	for surface: int in from.get_surface_count():
		var arrays := Shapes.arrays_of(from, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var is_wet := (from.surface_get_material(surface) as BaseMaterial3D).roughness < 0.4
		var tool := finishes[1 if is_wet else 0]
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			var color := colors[i]
			if what == "apple" and is_wet: # The slice of cherry pie with another filling.
				color = Color(0.62, 0.33, 0.09) * lerpf(0.55, 1.1, clampf(color.r * 2.0, 0.0, 1.0))
				color.a = 1.0
			tool.set_color(color)
			tool.set_normal(normals[i])
			tool.add_vertex(points[i])
	scene.free()
	var made := ArrayMesh.new()
	for tool: SurfaceTool in finishes:
		tool.index()
		tool.commit(made)
	_slices[what] = made
	return made


static func plate(across := 0.17) -> Array:
	var r := across / 2.0
	return [LabTalksKit.lathe([[0, 0], [r * 0.55, 0], [r * 0.62, 0.004], [r, 0.014], [r, 0.017], [r * 0.6, 0.0075], [0, 0.006]], LabTalksKit.CHINA, 24), Vector3.ZERO]


static func mug() -> Array:
	return [LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.034, 0], [0.038, 0.006], [0.04, 0.088], [0.037, 0.09], [0.035, 0.086], [0.033, 0.01], [0, 0.008]], LabTalksKit.CHINA, 20), Vector3.ZERO],
		[LabTalksKit.tube([Vector3(0.037, 0.072, 0), Vector3(0.062, 0.068, 0), Vector3(0.066, 0.042, 0), Vector3(0.037, 0.022, 0)], 0.0055, LabTalksKit.CHINA, 8), Transform3D.IDENTITY],
		[LabTalksKit.lathe([[0.0395, 0.066], [0.0403, 0.066], [0.0405, 0.071], [0.0398, 0.071]], "#5a6b52 r0.3", 20), Vector3.ZERO]]), Vector3.ZERO]


static func bowl() -> Array:
	return [LabTalksKit.lathe([[0, 0], [0.034, 0], [0.036, 0.008], [0.068, 0.034], [0.074, 0.052], [0.071, 0.053], [0.062, 0.034], [0.03, 0.012], [0, 0.01]], LabTalksKit.CHINA, 22), Vector3.ZERO]


## How a food looks with this share of it left.
static func shape(what: String, share: float, brown := 1.0) -> ArrayMesh:
	var parts: Array = []
	match what:
		"coffee":
			parts.append(mug())
			if share > 0.0:
				parts.append([LabTalksKit.pipe(0.068, 0.003, "#2a160c r0.1"), Vector3(0, 0.012 + 0.064 * share, 0)])
		"soup":
			parts.append(bowl())
			if share > 0.0:
				parts.append([LabTalksKit.pipe(lerpf(0.09, 0.128, share), 0.003, "#b8401e r0.25", 20), Vector3(0, 0.022 + 0.018 * share, 0)])
			parts.append([LabTalksKit.tube([Vector3(0.0, 0.03, 0.01), Vector3(0.05, 0.058, 0.02), Vector3(0.11, 0.075, 0.03)], 0.003, "chrome", 6), Transform3D.IDENTITY])
		"water":
			parts.append([LabTalksKit.lathe([[0, 0], [0.027, 0], [0.034, 0.1]], LabTalksKit.GLASS, 16), Vector3.ZERO])
			if share > 0.0:
				parts.append([LabTalksKit.pipe(0.057, 0.075 * share, "#c9dcda r0.05 a0.4"), Vector3(0, 0.006 + 0.0375 * share, 0)])
		"milk":
			parts.append([LabTalksKit.lathe([[0, 0], [0.032, 0], [0.034, 0.01], [0.034, 0.075], [0.018, 0.115], [0.018, 0.14], [0.021, 0.146]], "#e6eae4 r0.1 a0.35", 16), Vector3.ZERO])
			if share > 0.0:
				parts.append([LabTalksKit.lathe([[0, 0.004], [0.031, 0.004], [0.031, 0.075 * share], [0, 0.075 * share + 0.001]] if share < 0.99 else [[0, 0.004], [0.031, 0.004], [0.031, 0.075], [0.016, 0.112], [0, 0.113]], "#f4f0e4 r0.4", 14), Vector3.ZERO])
				if share > 0.99:
					parts.append([LabTalksKit.printed("milk", 0.036), LabTalksKit.at(0, 0.1475, 0, Vector3(-PI / 2.0, 0, 0))])
		"jelly":
			parts.append([LabTalksKit.lathe([[0, 0], [0.028, 0], [0.01, 0.006], [0.01, 0.018], [0.042, 0.05], [0.046, 0.07]], LabTalksKit.GLASS, 18), Vector3.ZERO])
			if share > 0.0:
				parts.append([LabTalksKit.lathe([[0, 0.022], [0.012, 0.022], [0.036 * lerpf(0.6, 1.0, share), 0.05], [0.03 * share, 0.055 + 0.024 * share], [0, 0.056 + 0.028 * share]], "#6fae3a r0.08 a0.8", 14), Vector3.ZERO])
		"toast":
			if share > 0.0:
				parts.append([slice(brown), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(1, 1, lerpf(0.4, 1.0, share))), Vector3(0, 0.0065, 0))])
		"sandwich":
			parts.append(plate())
			if share > 0.0:
				var lie := Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(lerpf(0.45, 1.0, share), 1, 1))
				parts.append([slice(brown), Transform3D(lie, Vector3(0, 0.014, 0))])
				parts.append([LabTalksKit.soft(Vector3(0.1 * share + 0.004, 0.006, 0.104), 0.002, "#eba63a r0.4"), Vector3(0, 0.0225, 0)])
				parts.append([slice(brown), Transform3D(lie, Vector3(0, 0.031, 0))])
		"cherry", "apple", "lemon":
			parts.append(plate())
			if share > 0.0:
				parts.append([wedge(what, share), Vector3(0, 0.007, 0)])
		_:
			parts.append([LabTalksKit.soft(Vector3(0.12, 0.02 if share > 0.0 else 0.006, 0.044), 0.006 if share > 0.0 else 0.002, "#8d8a84 r0.4 m0.5"), Vector3(0, 0.011, 0)])
			parts.append([LabTalksKit.printed(FOODS[what].wrap, 0.0405), LabTalksKit.at(0, 0.0214 if share > 0.0 else 0.0145, 0, Vector3(-PI / 2.0, 0, 0))])
	return LabTalksKit.join(parts)
