class_name CathedralRoofSpout
extends Prop
## The gargoyle that drains the roof. Its hopper is stopped with leaves. Once that is clear, what is
## in the gutter runs out of its mouth, and the pump beside it sends more up.

const MOUTH := Vector3(0, 1.79, 0.84)
const POOL := Vector3(0, 0.36, 0.9)
const HOPPER := Vector3(0, 2.3, 0.14)
const HANDFULS := 3
const PUMP := Vector3(0.82, 0, 0.3)

## Handfuls of leaves still in the hopper, and how many seconds of water are above it.
var leaves := HANDFULS
var water := 40.0

var _stream: MeshInstance3D
var _pool: MeshInstance3D
var _look: ShaderMaterial
var _splash: AudioStreamPlayer3D
var _clumps: Array[MeshInstance3D] = []
var _clear: Interactable
var _lever: Node3D
var _drops: CPUParticles3D
var _flow := 0.0
var _depth := 0.0


func _ready() -> void:
	remember()
	part(CathedralRoof.mesh("spout"), Vector3(0, 1.75, 0.02))
	_look = ShaderMaterial.new()
	_look.shader = preload("res://game/props/cathedral/roof_water.gdshader")
	var path := PackedVector3Array()
	var steps := 9
	for i: int in steps + 1: # What a stream does when it leaves at a walk.
		var t := i / float(steps)
		path.append(Vector3(0, MOUTH.y - 1.42 * t * t, MOUTH.z - 0.12 + 0.3 * t))
	_stream = part(Shapes.tube(path, 0.026, null, 8), Vector3.ZERO)
	_stream.material_override = _look
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := PlaneMesh.new()
	top.size = Vector2(0.66, 0.34)
	_pool = part(top, Vector3(0, 0.08, 0.5))
	_pool.material_override = Blocks.material("#4b5a68 r0.06 m0.2")
	_drops = CathedralRoof.chips(self, POOL, Vector3.UP, 0.009, 14, "#cfe0ee")
	_drops.one_shot = false
	_drops.explosiveness = 0.0
	_drops.lifetime = 0.4
	for i: int in HANDFULS:
		var clump := BowlingAssembly.new()
		for k: int in 9:
			clump.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0, -0.045), Vector2(0.03, 0), Vector2(0, 0.055)]), 0.003, Vector3(sin(k * 2.1 + i) * 0.06, 0.012 * (k % 3), cos(k * 2.7 + i) * 0.04),
					["#5b3d20 r0.9", "#7a4d22 r0.9", "#3f3a20 r0.9"][k % 3] as String, Vector3(70 + 23 * (k % 4), 40 * k, 15 * (k % 3)))
		_clumps.append(part(clump.build(), HOPPER + Vector3(-0.08 + 0.08 * i, 0.13 + 0.015 * i, 0.02)))
	_clear = handle("Clear the leaves from the hopper", Vector3(0.44, 0.34, 0.3), HOPPER + Vector3(0, 0.04, 0.02), func(_player: Player) -> void: _take_leaves())
	_lever = pivot(PUMP + Vector3(0, 0.95, 0.02))
	var bar := BowlingAssembly.new()
	bar.tube([Vector3(0, 0, -0.05), Vector3(0, 0.02, 0.12), Vector3(0, -0.12, 0.34), Vector3(0, -0.42, 0.42)], 0.013, CathedralRoof.IRON, 8)
	bar.ball(Vector3.ONE * 0.045, Vector3(0, -0.44, 0.422), CathedralRoof.BRASS)
	part(bar.build(), Vector3.ZERO, _lever)
	handle("Work the pump", Vector3(0.3, 0.8, 0.5), PUMP + Vector3(0, 0.75, 0.2), func(_player: Player) -> void: _pump())
	_splash = loop("loop_cathedral_roof_spout", POOL, -8.0, 13.0)
	_show()


func capture() -> Dictionary:
	return {"leaves": leaves}


func restore(state: Dictionary) -> void:
	leaves = clampi(int(state.get("leaves", HANDFULS)), 0, HANDFULS)
	water = 40.0 if leaves > 0 else 0.0
	_show()


func is_running() -> bool:
	return leaves == 0 and water > 0.0


func _show() -> void:
	for i: int in HANDFULS:
		_clumps[i].visible = i < leaves
	_clear.enabled = leaves > 0
	_stream.visible = is_running()
	set_process(is_running() or _flow > 0.0)


func _take_leaves() -> void:
	leaves -= 1
	sound("cathedral_roof_leaves", HOPPER, -6.0, randf_range(0.9, 1.1))
	if leaves == 0:
		sound("cathedral_roof_gurgle", HOPPER, -4.0)
		Captions.say(self, "The roof clears its throat.", 3.0)
		fact("cathedral_gargoyle")
	_show()


func _pump() -> void:
	create_tween().tween_property(_lever, "rotation:x", 0.0, 0.5).from(0.55).set_trans(Tween.TRANS_BACK)
	sound("cathedral_roof_pump", PUMP + Vector3.UP * 0.8, -6.0, randf_range(0.95, 1.05))
	water = minf(water + 9.0, 90.0)
	if leaves > 0:
		Captions.say(self, "You can hear it rise as far as the hopper, and stop. Something is in the way.", 3.5)
	_show()


func _process(delta: float) -> void:
	if is_running():
		water -= delta
	_flow = move_toward(_flow, clampf(water / 6.0, 0.35, 1.0) if is_running() else 0.0, delta * 0.8)
	_depth = move_toward(_depth, 1.0 if _flow > 0.0 else 0.25, delta * 0.12)
	_stream.visible = _flow > 0.02
	_look.set_shader_parameter(&"flow", _flow)
	_pool.position.y = 0.08 + 0.27 * _depth
	_drops.emitting = _flow > 0.1
	_drops.position.y = _pool.position.y
	if (_flow > 0.05) != _splash.playing:
		_splash.playing = _flow > 0.05
	_splash.volume_db = linear_to_db(maxf(_flow, 0.01)) - 8.0
	if _flow <= 0.0 and not is_running():
		_drops.emitting = false
		set_process(false)
