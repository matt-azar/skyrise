class_name B16Scree
extends Prop
## "That discharge of stones, which oftentimes did move themselves beneath my feet, from the unwonted burden."
## Some slabs on the way down tip under whoever steps on them, and send small stones down before them.

const PEBBLES := 6
const RUN := 1.9 ## Seconds a small stone rolls.

class Slab:
	var node: Node3D
	var at: Vector3
	var level: Basis
	var tipped := Vector2.ZERO ## Which way it leans, and how far.
	var was_on := false
	var small: Array[Node3D] = []
	var since := 99.0


var _slabs: Array[Slab] = []
var _player: Player
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	var paint: ShaderMaterial = FinaleGround.of(self).material_of("b16").duplicate()
	paint.set_shader_parameter(&"loose", true)
	B16Scene.of(self).fire(paint)
	var mesh := B16Plan.model("tip")
	for row: Array in B16Plan.data().loose:
		var slab := Slab.new()
		slab.at = Vector3(row[0], float(row[1]) + 0.04, row[2])
		slab.level = Basis.from_euler(Vector3(-deg_to_rad(row[3]), 0, deg_to_rad(row[4]))) * Basis(Vector3.UP, deg_to_rad(row[5]))
		slab.node = pivot(slab.at)
		slab.node.basis = slab.level
		var stone := part(mesh, Vector3(0, 0, 0.75) * float(row[6]), slab.node)
		stone.scale = Vector3.ONE * float(row[6])
		stone.material_override = paint
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in PEBBLES:
			var small := part(mesh, slab.at)
			small.scale = Vector3(1.0, 1.7, 1.0) * _dice.randf_range(0.025, 0.06)
			small.rotation = Vector3(_dice.randf() * TAU, _dice.randf() * TAU, 0)
			small.material_override = paint
			small.visible = false
			slab.small.append(small)
		_slabs.append(slab)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var feet := to_local(_player.global_position)
	if feet.z < 28.0 and _slabs[-1].since > RUN:
		return
	for slab: Slab in _slabs:
		var off := Vector2(feet.x - slab.at.x, feet.z - slab.at.z)
		var on := off.length() < 0.62 and absf(feet.y - slab.at.y) < 0.6
		var goal := off * 0.42 if on else slab.tipped * 0.35 if off.length() < 1.5 else slab.tipped
		slab.tipped = slab.tipped.lerp(goal, 1.0 - exp(-(9.0 if on else 3.0) * delta))
		slab.node.basis = Basis.from_euler(Vector3(slab.tipped.y, 0, -slab.tipped.x)) * slab.level
		if on and not slab.was_on:
			sound("b16_crack", slab.at, -13.0, _dice.randf_range(1.25, 1.7))
			if slab.since > RUN:
				slab.since = 0.0
		slab.was_on = on
		_roll(slab, delta)


func _roll(slab: Slab, delta: float) -> void:
	if slab.since > RUN:
		return
	slab.since += delta
	var fall := -slab.level.y # Down the slope is where this leans away from straight down.
	var down := (Vector3.DOWN - fall * Vector3.DOWN.dot(fall)).normalized()
	for i: int in PEBBLES:
		var small := slab.small[i]
		var t := maxf(slab.since - i * 0.07, 0.0)
		var side := (i / float(PEBBLES - 1) - 0.5) * 1.3
		var way := down * (0.35 + t * (0.7 + 0.35 * (i % 3)) + 0.5 * t * t) + slab.level.x * side * (0.5 + 0.3 * t)
		small.position = slab.at + way + Vector3.UP * (0.02 + absf(sin(t * (7.0 + i))) * 0.10 * exp(-t))
		small.rotate_x(delta * (7.0 + i))
		small.visible = slab.since < RUN
