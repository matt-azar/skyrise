class_name PurgatorioMark
extends Node3D
## The seven marks that the angel's sword cut, seen as lines of light in the air before the player.
##
##   PurgatorioMark.show_on(player, Finale.marks())        They come into view for a few seconds
##   PurgatorioMark.show_on(player, 7, true)               And are cut, one after another
##   PurgatorioMark.release(player, Finale.marks())        One leaves: `left` is how many stay
##
## Both give the node back, whose `done` comes when the marks are gone from view again. The light that
## leaves turns once round the player and goes up out of sight.

signal done

const LINE := preload("res://game/props/finale/purgatorio/purgatorio_mark.gdshader")
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
const GOLD := Color(1.0, 0.86, 0.56)
const AMBER := Color(1.0, 0.42, 0.06) ## Where everything around is white.
const PLACE := Vector3(0.0, -0.13, -0.6) # Of the middle one, seen from the eye.
const APART := 0.032
const SIZE := Vector2(0.052, 0.145)
const RISES := 0.03 # How far each comes up as it begins to shine.
const RISE_SECONDS := 1.1
const HOLD_SECONDS := 2.6
const FLIGHT_SECONDS := 7.0

var _lines: Array[MeshInstance3D] = []
var _count := 0
var _color := GOLD


## `count` marks. With `cut` they are drawn while the player looks.
static func show_on(player: Player, count: int, cut := false) -> PurgatorioMark:
	var mark := _make(player, count)
	mark._show(cut)
	return mark


## One mark more than `left`, and that one goes.
static func release(player: Player, left: int, color := GOLD) -> PurgatorioMark:
	var mark := _make(player, mini(left + 1, 7), color)
	mark._let_go(left)
	return mark


static func _make(player: Player, count: int, color := GOLD) -> PurgatorioMark:
	var before := player.camera.get_node_or_null(^"PurgatorioMark")
	if before != null:
		before.name = "Before"
		before.queue_free()
	var mark := PurgatorioMark.new()
	mark.name = "PurgatorioMark"
	mark.position = PLACE
	mark._color = color
	player.camera.add_child(mark)
	mark._build(count)
	return mark


func _build(count: int) -> void:
	_count = count
	var quad := QuadMesh.new()
	quad.size = SIZE
	for i: int in count:
		var light := ShaderMaterial.new()
		light.shader = LINE
		light.set_shader_parameter(&"color", _color)
		light.set_shader_parameter(&"strength", 0.0) # Without a card a tween can't read the shader's own values.
		light.set_shader_parameter(&"cut", 1.0)
		light.set_shader_parameter(&"bend", 0.10 * sin(i * 2.3))
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = light
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = _place_of(i)
		node.rotation.z = -(i - (count - 1) / 2.0) * 0.045 + 0.05 * sin(i * 1.9)
		add_child(node)
		_lines.append(node)


## They stand in a row about the middle, however many there are.
func _place_of(i: int) -> Vector3:
	var off := i - (_count - 1) / 2.0
	return Vector3(off * APART, -0.003 * off * off + 0.004 * cos(i * 1.9), 0.0)


func _light_of(i: int) -> ShaderMaterial:
	return _lines[i].material_override as ShaderMaterial


## They begin to shine, one a little after another.
func _rise() -> Tween:
	var tween := create_tween().set_parallel()
	var each := RISE_SECONDS * 0.6
	for i: int in _lines.size():
		var wait := (RISE_SECONDS - each) * i / 6.0
		tween.tween_property(_light_of(i), "shader_parameter/strength", 1.0, each).from(0.0).set_delay(wait).set_trans(Tween.TRANS_SINE)
		tween.tween_property(_lines[i], "position:y", _place_of(i).y, each).from(_place_of(i).y - RISES).set_delay(wait).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tween.chain()


func _sink(tween: Tween, count: int) -> void:
	tween.set_parallel()
	tween.chain()
	for i: int in count:
		tween.tween_property(_light_of(i), "shader_parameter/strength", 0.0, RISE_SECONDS).from(1.0).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func() -> void:
		done.emit()
		queue_free())


func _show(cut: bool) -> void:
	var tween: Tween
	if cut:
		tween = create_tween()
		tween.tween_interval(RISE_SECONDS)
		for i: int in _lines.size():
			_light_of(i).set_shader_parameter(&"cut", 0.0)
			tween.tween_property(_light_of(i), "shader_parameter/cut", 1.0, 0.36).from(0.0)
			tween.parallel().tween_property(_light_of(i), "shader_parameter/strength", 1.0, 0.7).from(2.6)
	else:
		tween = _rise()
	tween.tween_interval(HOLD_SECONDS)
	_sink(tween, _lines.size())


func _let_go(left: int) -> void:
	var line := _lines[left]
	var tween := _rise()
	tween.tween_interval(0.5)
	tween.chain().tween_property(_light_of(left), "shader_parameter/strength", 4.0, 0.9).from(1.0).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_property(line, "position:y", _place_of(left).y + 0.05, 1.0).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(_fly.bind(line))
	tween.chain().tween_interval(2.5)
	_sink(tween, left)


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
	glow.set_shader_parameter(&"color", _color)
	glow.set_shader_parameter(&"veil", 0.8 if _color == AMBER else 0.0)
	glow.set_shader_parameter(&"strength", 1.0)
	star.material_override = glow
	floor_root.add_child(star)
	star.global_position = from
	star.scale = Vector3.ONE * 0.05
	var lamp := OmniLight3D.new()
	lamp.light_color = _color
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
