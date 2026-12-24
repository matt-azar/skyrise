class_name HospitalFrontLaylight
extends Prop
## The glass in the lobby's ceiling. It is night above it, every night, until
## somebody with all ten tests done is sent home. Then it is morning for a while.

signal risen

const COLUMNS := 7
const ROWS := 5
const NIGHT := Color("0a1440")
const RISE := 26.0
const STAY := 90.0
const SET := 20.0

## 0 at night, 1 in full morning.
var morning := 0.0

var _panes: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _beams: MeshInstance3D
var _beam_material: StandardMaterial3D
var _motes: CPUParticles3D
var _birds: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	for column: int in COLUMNS:
		var made := BowlingAssembly.new()
		var x := -1.56 + column * 0.52
		for row: int in ROWS:
			made.box(Vector3(0.5, 0.006, 0.46), Vector3(x, -0.045, -0.96 + row * 0.48), "glass")
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("1b2c66")
		glass.roughness = 0.25
		glass.emission_enabled = true
		glass.emission = NIGHT
		glass.emission_energy_multiplier = 0.5
		var panes := HospitalFront.still(self, made)
		panes.material_override = glass
		_panes.append(glass)
	var stars := BowlingAssembly.new() # Cut into the glass
	for i: int in 26:
		var at := Vector2(fmod(i * 0.618 + 0.13, 1.0) * 3.4 - 1.7, fmod(i * 0.381 + 0.4, 1.0) * 2.2 - 1.1)
		var size := 0.014 + 0.012 * fmod(i * 0.77, 1.0)
		for turn: float in [0.0, 45.0]:
			stars.box(Vector3(size, 0.002, size), Vector3(at.x, -0.049, at.y), "#dfe6ff r0.3 g0.9", Vector3(0, turn, 0))
	HospitalFront.still(self, stars)
	_light = lamp(Vector3(0, -0.5, 0), Color("ffc98a"), 0.0, 9.0)
	_light.hide()
	_beam_material = StandardMaterial3D.new()
	_beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_material.vertex_color_use_as_albedo = true
	_beam_material.albedo_color = Color(1.0, 0.78, 0.45, 0.0)
	_beams = part(_beam_mesh(), Vector3(0, -0.08, 0))
	_beams.material_override = _beam_material
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beams.hide()
	_motes = CPUParticles3D.new()
	_motes.emitting = false
	_motes.amount = 60
	_motes.lifetime = 9.0
	_motes.preprocess = 4.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(1.7, 1.3, 1.2)
	_motes.gravity = Vector3(0, -0.012, 0)
	_motes.initial_velocity_max = 0.03
	_motes.spread = 180.0
	_motes.position = Vector3(0, -1.7, 0)
	var mote := SphereMesh.new()
	mote.radius = 0.0035
	mote.height = 0.007
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = Blocks.material("#ffd9a0 r1 g1.6")
	_motes.mesh = mote
	add_child(_motes)
	_birds = loop("loop_hospital_front_morning", Vector3(0, -0.2, 0), -60.0, 30.0)
	FloorManager.when_complete(func() -> void:
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"discharged" and int(about.get("tests", 0)) >= 10:
					let_it_in()))


## Morning comes up through the glass from the east, stays, and goes again.
func let_it_in() -> void:
	if _tween != null and _tween.is_running():
		return
	_light.show()
	_beams.show()
	_motes.emitting = true
	_birds.play()
	sound("hospital_front_morning", Vector3(0, -0.2, 0), -6.0)
	fact("hospital_morning")
	_tween = create_tween()
	_tween.tween_method(_show, morning, 1.0, RISE)
	_tween.tween_callback(func() -> void:
		risen.emit()
		var hospital := Hospital.of(self)
		if hospital != null:
			hospital.page("hospital_front/morning")
			hospital.remark("Was here for a morning. There are not many."))
	_tween.tween_interval(STAY)
	_tween.tween_method(_show, 1.0, 0.0, SET)
	_tween.tween_callback(func() -> void:
		_light.hide()
		_beams.hide()
		_motes.emitting = false
		_birds.stop())


func _show(now: float) -> void:
	morning = now
	for column: int in COLUMNS:
		var here := clampf(now * 1.9 - (COLUMNS - 1 - column) * 0.9 / COLUMNS, 0.0, 1.0)
		var tint := NIGHT.lerp(Color("c8607a"), smoothstep(0.0, 0.4, here)).lerp(Color("ffb860"), smoothstep(0.3, 0.75, here)).lerp(Color("fff0cc"), smoothstep(0.7, 1.0, here))
		_panes[column].emission = tint
		_panes[column].emission_energy_multiplier = lerpf(0.5, 1.7, here)
		_panes[column].albedo_color = Color("1b2c66").lerp(Color("fff0d0"), here)
	_light.light_energy = 2.6 * smoothstep(0.1, 1.0, now)
	_light.light_color = Color("ff9a7a").lerp(Color("ffdca0"), now)
	_beam_material.albedo_color.a = 0.17 * smoothstep(0.35, 1.0, now)
	_birds.volume_db = lerpf(-46.0, -13.0, smoothstep(0.1, 0.8, now))


## Slanting light: thin sheets, bright at the glass and gone before the floor.
func _beam_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 6:
		var x := -1.4 + i * 0.52
		for sheet: int in 2:
			var z := -0.9 + sheet * 1.5 + 0.1 * (i % 3)
			var top: Array[Vector3] = [Vector3(x, 0, z), Vector3(x + 0.34, 0, z + 0.42)]
			var fall := Vector3(-0.9, -2.7, 0.2)
			var corners: Array[Vector3] = [top[0], top[1], top[1] + fall * 1.02, top[0] + fall]
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(Color(1, 1, 1, 1.0 if corner < 2 else 0.0))
				tool.add_vertex(corners[corner])
	return tool.commit()
