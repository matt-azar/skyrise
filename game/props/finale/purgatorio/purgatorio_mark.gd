class_name PurgatorioMark
extends Node3D
## The seven marks that the angel's sword cut in the player's left hand, seen as lines of light.
##
##   PurgatorioMark.show_on(player, Finale.marks())        The hand comes into view for a few seconds
##   PurgatorioMark.show_on(player, 7, true)               And the marks are cut, one after another
##   PurgatorioMark.release(player, Finale.marks())        One leaves: `left` is how many stay
##
## Both give the node back, whose `done` comes when the hand has gone down again. The light that leaves
## rises from the hand, turns once round the player and goes up out of sight.

signal done

const HAND := "res://art/models/finale_rock/purgatorio_hand.glb" ## Not preloaded: see "Code" in CLAUDE.md.
const LINE := preload("res://game/props/finale/purgatorio/purgatorio_mark.gdshader")
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
const SKIN := Color("#c99a7c")
const GOLD := Color(1.0, 0.86, 0.56)
const UP := Vector3(-0.05, -0.185, -0.36) # Where the wrist is held, seen from the eye.
const DOWN := Vector3(-0.12, -0.52, -0.26)
const TILT := Vector3(0.62, 0.12, 0.08)
const RISE_SECONDS := 1.1
const HOLD_SECONDS := 2.6
const FLIGHT_SECONDS := 7.0

var _hand := Node3D.new()
var _lines: Array[MeshInstance3D] = []
var _lamp := OmniLight3D.new()


## The hand with `count` lines on it. With `cut` they are drawn while the player looks.
static func show_on(player: Player, count: int, cut := false) -> PurgatorioMark:
	var mark := _make(player, count)
	mark._show(count, cut)
	return mark


## The hand with one line more than `left`, and that one goes.
static func release(player: Player, left: int) -> PurgatorioMark:
	var mark := _make(player, mini(left + 1, 7))
	mark._let_go(left)
	return mark


static func _make(player: Player, count: int) -> PurgatorioMark:
	var before := player.camera.get_node_or_null(^"PurgatorioMark")
	if before != null:
		before.name = "Before"
		before.queue_free()
	var mark := PurgatorioMark.new()
	mark.name = "PurgatorioMark"
	player.camera.add_child(mark)
	mark._build(count)
	return mark


func _build(count: int) -> void:
	add_child(_hand)
	_hand.position = DOWN
	_hand.rotation = TILT
	var model := (load(HAND) as PackedScene).instantiate()
	for piece: Node in model.find_children("*", "MeshInstance3D", true, false):
		var from := piece as MeshInstance3D
		var id := String(from.name)
		var node := MeshInstance3D.new()
		node.mesh = from.mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id == "hand":
			node.material_override = FinaleFigures.stone(SKIN, 0.6, 0.0, 0.0, Color(0.05, 0.012, 0.006))
			(node.material_override as ShaderMaterial).set_shader_parameter(&"seen", Vector2(0.45, 0.45))
		else:
			if id.trim_prefix("mark_").to_int() >= count:
				continue
			var light := ShaderMaterial.new()
			light.shader = LINE
			light.set_shader_parameter(&"color", GOLD)
			light.set_shader_parameter(&"strength", 1.0) # Without a card a tween can't read the shader's own values.
			light.set_shader_parameter(&"cut", 1.0)
			node.material_override = light
			_lines.append(node)
		_hand.add_child(node)
	model.free()
	_lamp.position = Vector3(0, 0.06, -0.06)
	_lamp.light_color = GOLD
	_lamp.light_energy = 0.05 * count
	_lamp.omni_range = 0.6
	_lamp.light_specular = 0.1
	_hand.add_child(_lamp)


func _rise() -> Tween:
	var tween := create_tween()
	tween.tween_property(_hand, "position", UP, RISE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween


func _sink(tween: Tween) -> void:
	tween.tween_property(_hand, "position", DOWN, RISE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		done.emit()
		queue_free())


func _show(_count: int, cut: bool) -> void:
	if cut:
		for line: MeshInstance3D in _lines:
			(line.material_override as ShaderMaterial).set_shader_parameter(&"cut", 0.0)
		_lamp.light_energy = 0.0
	var tween := _rise()
	if cut:
		for i: int in _lines.size():
			var light := _lines[i].material_override as ShaderMaterial
			tween.tween_property(light, "shader_parameter/cut", 1.0, 0.36).from(0.0)
			tween.parallel().tween_property(light, "shader_parameter/strength", 1.0, 0.7).from(2.6)
			tween.parallel().tween_property(_lamp, "light_energy", 0.05 * (i + 1), 0.36)
	tween.tween_interval(HOLD_SECONDS)
	_sink(tween)


func _let_go(left: int) -> void:
	var line := _lines[left]
	var light := line.material_override as ShaderMaterial
	var tween := _rise()
	tween.tween_interval(0.5)
	tween.tween_property(light, "shader_parameter/strength", 4.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(line, "position:y", 0.045, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_fly.bind(line))
	tween.tween_property(_lamp, "light_energy", 0.05 * left, 1.2)
	tween.tween_interval(1.3)
	_sink(tween)


## The line becomes a point of light that belongs to the world and not to the view.
func _fly(line: MeshInstance3D) -> void:
	var camera := get_parent() as Camera3D
	var floor_root := (Finale.of(self).get_parent() as Game).floors.floor_root
	var from := line.global_transform * line.mesh.get_aabb().get_center()
	var ahead := -camera.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var side := ahead.cross(Vector3.UP)
	var star := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	star.mesh = quad
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	glow.set_shader_parameter(&"color", GOLD)
	glow.set_shader_parameter(&"strength", 1.0)
	star.material_override = glow
	floor_root.add_child(star)
	star.global_position = from
	star.scale = Vector3.ONE * 0.05
	var lamp := OmniLight3D.new()
	lamp.light_color = GOLD
	lamp.light_energy = 0.8
	lamp.omni_range = 4.0
	star.add_child(lamp)
	line.hide()
	var path := Curve3D.new()
	path.add_point(from, Vector3.ZERO, Vector3.UP * 0.12)
	path.add_point(from + ahead * 1.3 + Vector3.UP * 0.35, -ahead * 0.5 - side * 0.3, ahead * 0.5 + side * 0.3)
	path.add_point(from + ahead * 2.6 + side * 0.7 + Vector3.UP * 1.3, -side * 0.7, side * 0.5 + Vector3.UP * 0.5)
	path.add_point(from + ahead * 4.0 - side * 0.2 + Vector3.UP * 4.0, side * 0.7 + Vector3.DOWN, -side * 0.8 + Vector3.UP * 1.2)
	path.add_point(from + ahead * 9.0 + Vector3.UP * 22.0, Vector3.DOWN * 8.0)
	var flight := star.create_tween()
	flight.tween_method(func(t: float) -> void:
		star.global_position = path.sample_baked(path.get_baked_length() * t)
		var far := star.global_position.distance_to(get_viewport().get_camera_3d().global_position) if is_inside_tree() else 10.0
		star.scale = Vector3.ONE * (0.05 + 0.12 * minf(far, 3.0) + 0.02 * far), 0.0, 1.0, FLIGHT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	flight.parallel().tween_property(glow, "shader_parameter/strength", 0.0, 1.6).set_delay(FLIGHT_SECONDS - 1.6)
	flight.tween_callback(star.queue_free)
