class_name HauntedLantern
extends Held
## The Merrows' spirit lantern. F turns its shutter: plain light for the dark
## rooms, or spirit light, which shows what a HauntedVeil hides.

const ID := &"spirit_lantern"
const SPIRIT := Color(0.42, 0.95, 0.72)
const PLAIN := Color(1.0, 0.7, 0.4)

const PANES := 6
const TURN_SECONDS := 0.35

static var _halos: Dictionary[bool, StandardMaterial3D] = {}

var is_spirit := false

var _light: OmniLight3D
var _glass: MeshInstance3D
var _shutter: Node3D
var _halo: MeshInstance3D
var _flame: HauntedFlame
var _tween: Tween


## How well a point is lit by spirit light, from 0 to 1.
static func shining_on(from: Node, point: Vector3, reach := HauntedVeil.REACH) -> float:
	for lantern: Node in from.get_tree().get_nodes_in_group(ID):
		var lit := lantern as HauntedLantern
		if lit.is_spirit and lit.is_inside_tree():
			var away := lit.global_position.distance_to(point)
			if away < reach:
				return clampf(remap(away, reach, reach * HauntedVeil.CLEAR / HauntedVeil.REACH, 0.0, 1.0), 0.0, 1.0)
	return 0.0


func _init() -> void:
	super(ID, "Spirit lantern", Vector3(0.14, 0.3, 0.14))
	verb = "Turn the shutter"
	on_use = func(_player: Player) -> void: turn(not is_spirit)
	pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.3, 0)), Vector3(0.3, -0.42, -0.62))
	mass = 0.8
	_build()


func _enter_tree() -> void:
	add_to_group(ID)
	turn(is_spirit, false)


func turn(spirit: bool, heard := true) -> void:
	is_spirit = spirit
	var color := SPIRIT if spirit else PLAIN
	_glass.material_override = Blocks.paint("#%s r0.15 g%s a0.3" % [color.to_html(false), "1.1" if spirit else "0.6"])
	_halo.material_override = _glow(spirit)
	_halo.scale = Vector3.ONE * (1.5 if spirit else 1.0)
	_flame.cold = spirit
	if _tween != null:
		_tween.kill()
	var angle := TAU / PANES / 2.0 if spirit else 0.0
	if not heard or not is_inside_tree():
		_shutter.rotation.y = angle
		_light.light_color = color
		_light.light_energy = _energy()
		return
	Sounds.play(self, "haunted_shutter", Vector3.ZERO, -10.0)
	_light.light_energy = 0.15 # Dark for a moment as the plates cross.
	_tween = create_tween().set_parallel()
	_tween.tween_property(_shutter, ^"rotation:y", angle, TURN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_light, ^"light_color", color, TURN_SECONDS)
	_tween.tween_property(_light, ^"light_energy", _energy(), TURN_SECONDS * 1.6).set_delay(0.06)


func _energy() -> float:
	return 1.0 if is_spirit else 1.3


## Spirit light breathes slowly.
func _process(_delta: float) -> void:
	if is_spirit and (_tween == null or not _tween.is_running()):
		var breath := sin(Time.get_ticks_msec() / 1000.0 * 1.3)
		_light.light_energy = _energy() * (1.0 + 0.1 * breath)
		_halo.scale = Vector3.ONE * (1.5 + 0.12 * breath)


func _build() -> void:
	var iron := "haunted_iron"
	var brass := "haunted_brass"
	var turned := func(id: String, outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> void:
		Blocks.add_mesh(parent, id, HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at)
	# The foot, with the oil in it, on three small feet.
	turned.call("Foot", [Vector2(0, 0.006), Vector2(0.052, 0.006), Vector2(0.064, 0.01), Vector2(0.066, 0.016), Vector2(0.06, 0.022), Vector2(0.056, 0.024),
		Vector2(0.058, 0.034), Vector2(0.05, 0.044), Vector2(0.052, 0.05), Vector2(0, 0.05)] as Array[Vector2], Vector3.ZERO, brass)
	for i: int in 3:
		Blocks.add_mesh(self, "Toe%d" % i, HauntedShapes.sphere(Vector3.ONE * 0.016, Blocks.material(brass), 10), Vector3(0.05, 0.006, 0).rotated(Vector3.UP, TAU * i / 3.0))
	_glass = Blocks.add_mesh(self, "Glass", Blocks.cylinder_mesh(Vector3(0.082, 0.108, 0.082), "#ffffff"), Vector3(0, 0.105, 0))
	_flame = HauntedFlame.add_to(self, Vector3(0, 0.074, 0), 1.5)
	turned.call("Wick", [Vector2(0, 0), Vector2(0.018, 0), Vector2(0.016, 0.012), Vector2(0.006, 0.02), Vector2(0.004, 0.026), Vector2(0, 0.026)] as Array[Vector2], Vector3(0, 0.05, 0), brass)
	# Plates which turn between the bars.
	_shutter = Node3D.new()
	_shutter.name = "Shutter"
	add_child(_shutter)
	for i: int in PANES:
		var way := TAU * (i + 0.5) / PANES
		var bar := Blocks.add_mesh(self, "Bar%d" % i, Blocks.box_mesh(Vector3(0.006, 0.12, 0.006), brass), Vector3(sin(way), 0, cos(way)) * 0.05 + Vector3(0, 0.107, 0))
		bar.rotation.y = way
		if i % 2 == 0:
			var plate := Blocks.add_mesh(_shutter, "Plate%d" % i, Blocks.box_mesh(Vector3(0.017, 0.108, 0.0015), iron), Vector3(sin(way), 0, cos(way)) * 0.0445 + Vector3(0, 0.105, 0))
			plate.rotation.y = way
	for y: float in [0.052, 0.158]:
		turned.call("Hoop%d" % roundi(y * 1000), [Vector2(0.047, 0), Vector2(0.055, 0), Vector2(0.055, 0.007), Vector2(0.047, 0.007)] as Array[Vector2], Vector3(0, y, 0), brass)
	# The chimney: a skirt, a collar with vents, and a cap.
	turned.call("Cap", [Vector2(0, 0), Vector2(0.056, 0), Vector2(0.06, 0.004), Vector2(0.052, 0.012), Vector2(0.036, 0.026), Vector2(0.028, 0.032), Vector2(0.026, 0.034), Vector2(0, 0.034)] as Array[Vector2], Vector3(0, 0.164, 0), brass)
	turned.call("Collar", [Vector2(0.024, 0), Vector2(0.024, 0.02), Vector2(0, 0.02)] as Array[Vector2], Vector3(0, 0.197, 0), iron)
	turned.call("Hood", [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.003), Vector2(0.026, 0.014), Vector2(0.012, 0.02), Vector2(0.007, 0.022), Vector2(0.009, 0.028), Vector2(0.006, 0.034), Vector2(0, 0.036)] as Array[Vector2], Vector3(0, 0.214, 0), brass)
	var loop := PackedVector3Array()
	for i: int in 21:
		var angle := PI * i / 20.0
		loop.append(Vector3(cos(angle) * 0.057, 0.168 + sin(angle) * 0.112, 0))
	Blocks.add_mesh(self, "Ring", HauntedShapes.tube(loop, 0.0028, Blocks.material(iron)), Vector3.ZERO)
	turned.call("Grip", [Vector2(0.004, 0), Vector2(0.008, 0.004), Vector2(0.0085, 0.03), Vector2(0.008, 0.056), Vector2(0.004, 0.06)] as Array[Vector2], Vector3(0, 0, 0), "haunted_wood")
	var grip := get_node(^"Grip") as Node3D
	grip.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.03, 0.28, 0))
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.42
	_halo.mesh = sheet
	_halo.position.y = 0.105
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 0.12, 0)
	_light.omni_range = 7.0
	_light.light_specular = 0.2
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_light)


static func _glow(spirit: bool) -> StandardMaterial3D:
	if not _halos.has(spirit):
		var color := SPIRIT if spirit else PLAIN
		var glow := GradientTexture2D.new()
		glow.gradient = Gradient.new()
		glow.gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.5, 1.0])
		glow.gradient.colors = PackedColorArray([Color(color, 0.42), Color(color, 0.22), Color(color, 0.06), Color(color, 0.0)])
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5, 0.5)
		glow.fill_to = Vector2(0.98, 0.5)
		glow.width = 128
		glow.height = 128
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.billboard_keep_scale = true
		material.albedo_texture = glow
		_halos[spirit] = material
	return _halos[spirit]
