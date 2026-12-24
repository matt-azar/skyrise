extends Prop
## Something that hangs from the iron rail: a ham, a sausage or a bunch of herbs. A push
## sets it swinging, and herbs can be smelled.

@export_enum("ham", "sausage", "thyme", "lavender", "bay", "garlic") var what := "ham"

const SMELLS: Dictionary[String, String] = {
	"ham": "Two years in the smoke, and a little sorry to have left it.", "sausage": "Pepper, garlic, and something Gaspard will not discuss.",
	"thyme": "Thyme. A dry hill, and bees.", "lavender": "Lavender. It is here against the moths. There are no moths.",
	"bay": "Bay. Somebody won something once.", "garlic": "Garlic. No visitors of a certain kind, ever.",
}

var _hung: Node3D
var _swing: Tween
var _mesh: ArrayMesh


func prepare() -> void:
	_mesh = _build()


func _ready() -> void:
	if _mesh == null:
		prepare()
	_hung = pivot(Vector3.ZERO)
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
	Captions.say(self, SMELLS[what])


func _build() -> ArrayMesh:
	var mold := RestLarderMold.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = hash(what)
	var string := Color("cbb88e")
	mold.add(Shapes.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(0.012, 0.035, 0), Vector3(0.016, 0.02, 0), Vector3(0, 0, 0), Vector3(0, -0.05, 0)]), 0.0035, null, 5), Transform3D.IDENTITY, Color("6a6c6e"))
	match what:
		"ham":
			mold.grid(13, 17, Transform3D.IDENTITY, func(i: int, j: int) -> Vector3:
					var t := i / 12.0 # From the shank down.
					var a := TAU * (j % 16) / 16.0
					var r := lerpf(0.02, 0.115, smoothstep(0.1, 0.72, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.281, 2.0), 0.0))
					return Vector3(sin(a) * r * (1.0 + 0.15 * sin(a)) + 0.025 * sin(t * 2.5), -0.07 - t * 0.55, cos(a) * r * 0.78), func(i: int, j: int) -> Color:
					return Color("7a3f24").lerp(Color("c08a52"), clampf(0.35 + 0.3 * sin(j * 1.1 + i * 0.4) + 0.25 * sin(i * 1.9), 0.0, 1.0)))
			for k: int in 4: # The net.
				var ring := PackedVector3Array()
				var t := 0.35 + 0.15 * k
				var r := lerpf(0.02, 0.115, smoothstep(0.1, 0.72, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.72, 0.0) / 0.281, 2.0), 0.0)) + 0.002
				for i: int in 17:
					var a := TAU * i / 16.0
					ring.append(Vector3(sin(a) * r * (1.0 + 0.15 * sin(a)) + 0.025 * sin(t * 2.5), -0.07 - t * 0.55, cos(a) * r * 0.78))
				mold.add(Shapes.tube(ring, 0.0028, null, 4), Transform3D.IDENTITY, string)
		"sausage":
			for k: int in 5:
				var lean := 0.3 * (1.0 if k % 2 == 0 else -1.0)
				mold.add(Shapes.sphere(Vector3(0.05, 0.13, 0.05), null, 12), Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.UP, k), Vector3(0.014 * signf(lean), -0.1 - k * 0.092, 0)), Color("6d2a22").lerp(Color("8f4a34"), chance.randf()))
				mold.add(Shapes.sphere(Vector3.ONE * 0.016, null, 6), Transform3D(Basis.IDENTITY, Vector3(0, -0.055 - k * 0.092, 0)), string)
		"garlic":
			for k: int in 13:
				var a := k * 2.4
				mold.add(Shapes.lathe(PackedVector2Array([Vector2(0, -0.022), Vector2(0.018, -0.02), Vector2(0.026, -0.004), Vector2(0.017, 0.014), Vector2(0.005, 0.026), Vector2(0, 0.045)]), null, 9), Transform3D(Basis.from_euler(Vector3(sin(a) * 0.9, 0, cos(a) * 0.9)), Vector3(cos(a) * 0.032, -0.09 - k * 0.023, sin(a) * 0.032)), Color("efe6d6").lerp(Color("cdb0b8"), chance.randf() * 0.7))
			mold.add(Shapes.tube(PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0.006, -0.2, 0), Vector3(0, -0.38, 0)]), 0.011, null, 6), Transform3D.IDENTITY, Color("c9b48a"))
		_:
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
