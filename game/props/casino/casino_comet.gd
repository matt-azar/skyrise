class_name CasinoComet
extends Prop
## The comet that hangs in the well between levels 61 and 62: a brass head, a long tail of
## rods, and a star for each thing in the casino that can be won. A star comes on for good
## when its game is beaten. When all of them are lit the comet burns for a while, and
## `Casino` tells everybody else.
##
## The origin is on the floor of 61, under the middle of the well.

const HEAD := Vector3(2.9, 4.6, 0.6)
const TAIL := Vector3(-4.3, 6.5, -1.6)
const BRASS := "pent_brass"
const DARK := "#5b4a30 r0.5 m0.5"
const BURN := 40.0 # Seconds.

var burning := 0.0

var _stars: Dictionary[String, MeshInstance3D] = {}
var _glows: Dictionary[String, CasinoBulbs] = {}
var _tail: CasinoBulbs
var _core: MeshInstance3D
var _sparks: GPUParticles3D


func _ready() -> void:
	var rods := SurfaceTool.new()
	rods.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luck := RandomNumberGenerator.new()
	luck.seed = 1962
	var tips := PackedVector3Array()
	for i: int in 34:
		var spread := Vector3(0, luck.randf_range(-0.75, 0.75), luck.randf_range(-1.5, 1.5))
		var to := HEAD.lerp(TAIL, luck.randf_range(0.45, 1.0)) + spread * luck.randf_range(0.4, 1.0)
		rods.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([HEAD, to]), 0.009, null, 5)), 0, Transform3D.IDENTITY)
		tips.append(to)
	for i: int in 3: # What it hangs from.
		var hook: Vector3 = [HEAD, HEAD.lerp(TAIL, 0.5), TAIL][i]
		rods.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([hook, Vector3(hook.x, 7.72, hook.z)]), 0.006, null, 5)), 0, Transform3D.IDENTITY)
	rods.set_material(Blocks.material(BRASS))
	part(rods.commit(), Vector3.ZERO)
	_tail = CasinoBulbs.at(self, tips, CasinoBulbs.AMBER, 0.0, 0.028)
	_tail.visibility_range_end = 0.0
	_core = ball(0.34, HEAD, "#ffd9a0 g1.3")
	for i: int in 3:
		var ring := part(_star_mesh(0.95 - i * 0.12, 0.012, 12), HEAD)
		ring.rotation = Vector3(i * 1.05, i * 0.7, 0.3 * i)
	var ids := Casino.STARS.keys()
	for i: int in ids.size():
		var share := (i + 0.6) / ids.size()
		var turn := i * 2.4
		var at := HEAD.lerp(TAIL, 0.16 + share * 0.84) + Vector3(0, cos(turn) * 0.75, sin(turn) * (0.7 + share * 1.1))
		var star := part(_star_mesh(0.26, 0.02, 8), at)
		star.rotation = Vector3(0, turn, 0.2)
		_stars[ids[i]] = star
		var bulb := CasinoBulbs.at(self, PackedVector3Array([at + Vector3(0, 0, 0.03).rotated(Vector3.UP, turn), at - Vector3(0, 0, 0.03).rotated(Vector3.UP, turn)]), Color("fff0c8"), 0.0, 0.055)
		bulb.visibility_range_end = 0.0
		_glows[ids[i]] = bulb
	var spark := QuadMesh.new()
	spark.size = Vector2.ONE * 0.05
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(2.4, 1.6, 0.7)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark.material = paint
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(3.8, 0.8, 1.8)
	fall.gravity = Vector3(0, -0.9, 0)
	fall.initial_velocity_max = 0.3
	fall.scale_min = 0.4
	_sparks = GPUParticles3D.new()
	_sparks.amount = 220
	_sparks.lifetime = 3.2
	_sparks.process_material = fall
	_sparks.draw_pass_1 = spark
	_sparks.position = (HEAD + TAIL) / 2.0
	_sparks.visibility_aabb = AABB(Vector3(-5, -7, -4), Vector3(10, 9, 8))
	_sparks.emitting = false
	add_child(_sparks)
	handle("Read the plate", Vector3(0.7, 0.5, 0.3), Vector3(0, 1.0, 4.1), _read)
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino == null:
		return
	casino.changed.connect(show_stars)
	casino.restored.connect(show_stars)
	casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"star":
			sound("casino_star", HEAD, -4.0)
		elif what == &"comet":
			burn())
	show_stars()


func show_stars() -> void:
	for id: String in _stars:
		var lit := Casino.has_star(self, id)
		_stars[id].material_override = Blocks.material("#ffd68a g1.8" if lit else DARK)
		_glows[id].visible = lit


## The night the comet comes back.
func burn() -> void:
	burning = BURN
	_sparks.emitting = true
	_tail.chase(5.0)
	sound("casino_comet", HEAD, 2.0)
	Captions.say(self, "It's back.", 6.0)
	set_process(true)


func _process(delta: float) -> void:
	burning -= delta
	_core.scale = Vector3.ONE * (1.0 + 0.12 * sin(burning * 7.0))
	if burning <= 0.0:
		_core.scale = Vector3.ONE
		_sparks.emitting = false
		_tail.chase(0.0)
		set_process(false)


## The stars still dark, a few at a time.
func _read(_player: Player) -> void:
	var left: Array[String] = []
	for id: String in Casino.STARS:
		if not Casino.has_star(self, id):
			left.append(Casino.STARS[id])
	if left.is_empty():
		Captions.say(self, "Sixteen stars, all lit. Under them: \"House beaten in full.\"", 6.0)
		if burning <= 0.0:
			burn()
		return
	Captions.say(self, "%d of %d stars are lit. Still dark: %s." % [Casino.STARS.size() - left.size(), Casino.STARS.size(), "; ".join(left.slice(0, 4)).to_lower()], 9.0)


static func _star_mesh(radius: float, depth: float, points: int) -> ArrayMesh:
	var outline := PackedVector2Array()
	for i: int in points * 2:
		var far := (radius if i % 4 == 0 else radius * 0.58) if i % 2 == 0 else radius * 0.13
		outline.append(Vector2.UP.rotated(PI * i / points) * far)
	return Shapes.prism(outline, depth, Blocks.material("pent_brass"))
