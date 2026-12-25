extends Prop
## Something that hangs from the iron rail: a ham, a sausage or a bunch of herbs. A push
## sets it swinging, and herbs can be smelled.

@export_enum("ham", "sausage", "thyme", "lavender", "bay", "garlic") var what := "ham"

## Those that are models. Herbs are built here.
const MODELS: Dictionary[String, String] = {"ham": "food_ham", "sausage": "food_sausages", "garlic": "food_garlic_braid"}
const SMELLS: Dictionary[String, String] = {
	"thyme": "The thyme smells of dry grass and earth.", "lavender": "The lavender keeps moths away.",
	"bay": "The bay leaves smell dry and a little sharp.", "garlic": "The garlic is this year's.",
}

var _hung: Node3D
var _swing: Tween
var _mesh: ArrayMesh


func prepare() -> void:
	if MODELS.has(what):
		load("res://art/models/%s/%s.gltf" % [MODELS[what], MODELS[what]])
	else:
		_mesh = _build()


func _ready() -> void:
	_hung = pivot(Vector3.ZERO)
	if MODELS.has(what):
		var model := (load("res://art/models/%s/%s.gltf" % [MODELS[what], MODELS[what]]) as PackedScene).instantiate() as Node3D
		_hung.add_child(model)
		for shape: Node in model.find_children("*", "MeshInstance3D", true, false):
			(shape as MeshInstance3D).visibility_range_end = 20.0
	else:
		if _mesh == null:
			prepare()
		part(_mesh, Vector3.ZERO, _hung).visibility_range_end = 20.0
	var long := {"ham": 0.62, "sausage": 0.5}.get(what, 0.42) as float
	handle("Push the ham" if what == "ham" else "Push the sausages" if what == "sausage" else "Smell the " + what, Vector3(0.24, long, 0.24), Vector3(0, -long / 2.0 - 0.04, 0), func(player: Player) -> void: push(player))
	Blocks.light_from_probes(self)


func push(player: Player) -> void:
	var away := (global_position - player.global_position) * Vector3(1, 0, 1)
	var way := global_basis.inverse() * (away.normalized() if away.length() > 0.05 else Vector3.FORWARD)
	var axis := Vector3.UP.cross(way).normalized()
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(func(t: float) -> void:
		_hung.basis = Basis(axis, -0.34 * sin(t * 4.2) * exp(-t * 0.55)), 0.0, 8.0, 8.0)
	sound("restaurant_larder_hook" if what in ["ham", "sausage"] else "greenhouse_rustle", Vector3(0, -0.2, 0), -10.0)
	if SMELLS.has(what):
		Captions.say(self, SMELLS[what])


func _build() -> ArrayMesh:
	var mold := RestLarderMold.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(what)
	var string := Color("cbb88e")
	mold.add(Shapes.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0.012, 0.035, 0), Vector3(0.016, 0.02, 0), Vector3(0, 0, 0), Vector3(0, -0.05, 0)]), 0.0035, null, 5), Transform3D.IDENTITY, Color("6a6c6e"))
	var leaf: Color = {"thyme": Color("66734a"), "lavender": Color("6f6a4e"), "bay": Color("4c5a30")}[what]
	for k: int in 34:
		var a := k * 2.39996
		var wide := 0.02 + 0.075 * sqrt(k / 34.0)
		var tip := Vector3(cos(a) * wide, -0.4 + 0.08 * chance.randf(), sin(a) * wide)
		var hold := Vector3(cos(a) * 0.012, -0.11, sin(a) * 0.012)
		mold.add(Shapes.tube(PackedVector3Array([hold + Vector3(cos(a) * 0.02, 0.06, sin(a) * 0.02), hold, hold.lerp(tip, 0.5) + Vector3(cos(a), 0, sin(a)) * 0.008, tip]), 0.0015, null, 3), Transform3D.IDENTITY, leaf.darkened(0.2))
		for q: int in 4:
			var at := hold.lerp(tip, 0.4 + 0.18 * q)
			var size := Vector3(0.013, 0.045, 0.004) if what == "bay" else Vector3(0.008, 0.026, 0.008) if what == "lavender" else Vector3(0.012, 0.02, 0.006)
			var color := Color("6c5a94") if what == "lavender" and q > 1 else leaf.lightened(chance.randf() * 0.18)
			mold.add(Shapes.sphere(size, null, 4), Transform3D(Basis.from_euler(Vector3(chance.randf_range(-0.7, 0.7), a, chance.randf_range(-0.7, 0.7))), at), color)
	mold.add(Shapes.lathe(PackedVector2Array([Vector2(0.0185, -0.012), Vector2(0.0185, 0.012)]), null, 8), Transform3D(Basis.IDENTITY, Vector3(0, -0.11, 0)), string)
	return mold.mesh(RestLarderMold.paint(0.8))
