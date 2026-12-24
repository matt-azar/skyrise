class_name TvNet
extends Node
## The television station's wiring: every picture source, what is on air, and
## how often each camera is drawn. One is made for the floor when first asked for.
##
## A camera is a second drawing of the scene, so only cameras shown on a screen
## the player can see are drawn, and only one of them in any frame.

signal program_changed
signal preview_changed
signal on_air_changed(live: bool)
signal caption_changed

const SIZE := Vector2i(480, 270)
const OUTDOORS := 2 # The city's render layer.
const STORE := "tv_studio/net"

const LINE_SHADER := "shader_type canvas_item;
uniform sampler2D fill : source_color, filter_linear;
uniform bool keyed = false;
uniform bool has_picture = true;
uniform float gain = 1.0;
float grain(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb * gain;
	if (keyed) {
		float green = color.g - max(color.r, color.b);
		color = mix(min(color, vec3(max(color.r, color.b) * 1.05)), texture(fill, UV).rgb, smoothstep(0.08, 0.2, green));
	}
	float noise = grain(floor(UV * vec2(480.0, 270.0)) + fract(TIME) * 91.0);
	color = has_picture ? color + (noise - 0.5) * 0.03 : vec3(noise * 0.35);
	COLOR = vec4(color, 1.0);
}"
const MIX_SHADER := "shader_type canvas_item;
uniform sampler2D next : source_color, filter_linear;
uniform float amount = 0.0;
uniform int style = 0; // 0 dissolve, 1 wipe, 2 iris
void fragment() {
	vec3 now = texture(TEXTURE, UV).rgb;
	float part = amount;
	if (style == 1) part = step(UV.x, amount);
	if (style == 2) part = step(length((UV - 0.5) * vec2(1.778, 1.0)), amount * 1.05);
	COLOR = vec4(mix(now, texture(next, UV).rgb, part), 1.0);
}"

## Which source is on air, and which is lined up next.
var program: StringName = &"card"
var preview: StringName = &"cam1"
## A camera somebody is operating. While its viewfinder is in sight it is drawn
## every frame and the others hold their pictures. Empty for none.
var hot: StringName = &""
## Whether the studio is live. Signs and tally lights follow it.
var on_air := false
## The name strap over the program picture: {"title": ..., "line": ...}, or empty.
var caption: Dictionary = {}
## 0 to 1 while a dissolve or wipe runs.
var mixing := 0.0

var _lines: Dictionary[StringName, Line] = {}
var _order: Array[StringName] = []
var _turn := 0
var _screens: Array[TvScreen] = []
var _program_view: SubViewport
var _mixer: TextureRect
var _strap: Control
var _strap_title: Label
var _strap_line: Label
var _tween: Tween
var _line_shader: Shader


## The floor's network, made if there is none. `from` must be in the tree.
static func of(from: Node) -> TvNet:
	var floors := FloorManager.containing(from)
	var home: Node = floors.floor_root if floors != null and floors.floor_root != null else null
	if home == null: # The floor is still being added.
		home = from
		while home.get_parent() != null and not home.get_parent() is FloorManager and home.get_parent() != from.get_tree().root:
			home = home.get_parent()
	var net: TvNet = null
	if home.has_meta(&"tv_net") and is_instance_valid(home.get_meta(&"tv_net")):
		net = home.get_meta(&"tv_net")
	if net == null:
		net = TvNet.new()
		net.name = "TvNet"
		home.set_meta(&"tv_net", net)
		home.add_child.call_deferred(net)
	return net


func _init() -> void:
	var saved := Save.section("stations").get(STORE, {}) as Dictionary
	program = StringName(saved.get("program", "card"))
	preview = StringName(saved.get("preview", "cam1"))
	on_air = bool(saved.get("on_air", false))
	caption = saved.get("caption", {})
	_program_view = _flat_view("Program")
	_mixer = _fill(TextureRect.new())
	var shader := ShaderMaterial.new()
	shader.shader = Shader.new()
	shader.shader.code = MIX_SHADER
	_mixer.material = shader
	_program_view.add_child(_mixer)
	_build_strap()
	add_picture(&"card", "Test card", TvCard.new())


## Adds a camera. It looks along -Z of `mount` and follows it. `sees_city` draws
## Manhattan too, which costs more.
func add_camera(id: StringName, title: String, mount: Node3D, field_of_view := 45.0, sees_city := false) -> Camera3D:
	var line := _add_line(id, title)
	line.mount = mount
	line.raw = SubViewport.new()
	line.raw.name = "Raw"
	line.raw.size = SIZE
	line.raw.render_target_update_mode = SubViewport.UPDATE_ONCE
	line.raw.positional_shadow_atlas_size = 512
	line.raw.msaa_3d = Viewport.MSAA_2X
	line.view.add_child(line.raw)
	line.camera = Camera3D.new()
	line.camera.fov = field_of_view
	line.camera.near = 0.06
	line.camera.far = 3000.0 if sees_city else 60.0
	if not sees_city:
		line.camera.cull_mask &= ~OUTDOORS
	line.raw.add_child(line.camera)
	line.rect.texture = line.raw.get_texture()
	mount.tree_exiting.connect(remove.bind(id))
	return line.camera


## Adds a flat picture, such as a tape or a map. `art` is drawn at 480 by 270 and
## only while a screen shows it.
func add_picture(id: StringName, title: String, art: Control) -> void:
	var line := _add_line(id, title)
	line.art = art
	art.custom_minimum_size = SIZE
	art.size = SIZE
	line.view.add_child(art)
	line.rect.hide()


func remove(id: StringName) -> void:
	if _lines.has(id):
		_lines[id].view.queue_free()
		_lines.erase(id)
		_order.erase(id)
		program_changed.emit()


func has(id: StringName) -> bool:
	return _lines.has(id) or id in [&"program", &"preview"]


## Every source, in the order they were added, without program and preview.
func sources() -> Array[StringName]:
	return _order


func title(id: StringName) -> String:
	if id == &"program":
		return "Program"
	if id == &"preview":
		return "Preview"
	return _lines[id].title if _lines.has(id) else "No signal"


func camera(id: StringName) -> Camera3D:
	return _lines[id].camera if _lines.has(id) else null


func art(id: StringName) -> Control:
	return _lines[id].art if _lines.has(id) else null


## What a screen shows for a source, including "program" and "preview".
func texture(id: StringName) -> Texture2D:
	if id == &"program":
		return _program_view.get_texture()
	var real := preview if id == &"preview" else id
	return _lines[real if _lines.has(real) else &"card"].view.get_texture()


## Swaps green in a camera's picture for another source. An empty `fill` ends it.
func set_key(id: StringName, fill: StringName) -> void:
	if _lines.has(id):
		_lines[id].fill = fill
		var shader := _lines[id].rect.material as ShaderMaterial
		shader.set_shader_parameter(&"keyed", _lines.has(fill))
		if _lines.has(fill):
			shader.set_shader_parameter(&"fill", texture(fill))


func key_of(id: StringName) -> StringName:
	return _lines[id].fill if _lines.has(id) else &""


## Turns a camera's picture to snow, as if its plug came out.
func set_dead(id: StringName, dead: bool) -> void:
	if _lines.has(id):
		(_lines[id].rect.material as ShaderMaterial).set_shader_parameter(&"has_picture", not dead)


func choose_preview(id: StringName) -> void:
	preview = id
	_store()
	preview_changed.emit()


## Puts a source on air at once, or lines up the old one if none is named.
func cut(id: StringName = &"") -> void:
	if _tween != null:
		_tween.kill()
	var old := program
	program = preview if id.is_empty() else id
	if id.is_empty():
		preview = old
	_set_mixing(0.0)
	_store()
	program_changed.emit()
	preview_changed.emit()


## Trades program and preview over some seconds. Style 0 dissolves, 1 wipes, 2 is
## an iris.
func take(seconds := 1.0, style := 0) -> void:
	if _tween != null and _tween.is_running():
		return
	(_mixer.material as ShaderMaterial).set_shader_parameter(&"style", style)
	_tween = create_tween()
	_tween.tween_method(_set_mixing, mixing, 1.0, seconds * (1.0 - mixing))
	_tween.tween_callback(cut)


## Holds a mix part way, from 0 to 1, as a lever does. At 1 it is finished.
func mix_by_hand(amount: float, style := 0) -> void:
	if _tween != null:
		_tween.kill()
	(_mixer.material as ShaderMaterial).set_shader_parameter(&"style", style)
	if amount >= 1.0:
		cut()
	else:
		_set_mixing(maxf(amount, 0.0))


func go_live(live: bool) -> void:
	if live != on_air:
		on_air = live
		_store()
		on_air_changed.emit(live)


func set_caption(heading: String, words := "") -> void:
	caption = {} if heading.is_empty() else {"title": heading, "line": words}
	_show_caption()
	_store()
	caption_changed.emit()


func add_screen(screen: TvScreen) -> void:
	_screens.append(screen)


func drop_screen(screen: TvScreen) -> void:
	_screens.erase(screen)


## The sources being drawn now, for tests and the frame budget.
func wanted() -> Array[StringName]:
	var found: Array[StringName] = []
	for screen: TvScreen in _screens:
		if screen.is_watched():
			_want(screen.source, found)
	return found


func _want(id: StringName, found: Array[StringName]) -> void:
	if id in found:
		return
	found.append(id)
	if id == &"program":
		_want(program, found)
		if mixing > 0.0:
			_want(preview, found)
	elif id == &"preview":
		_want(preview, found)
	elif _lines.has(id) and not _lines[id].fill.is_empty():
		_want(_lines[id].fill, found)


func _process(_delta: float) -> void:
	var now := wanted()
	var cameras: Array[StringName] = []
	for id: StringName in _lines:
		var line := _lines[id]
		var is_wanted := id in now
		var mode := SubViewport.UPDATE_ALWAYS if is_wanted else SubViewport.UPDATE_DISABLED
		if line.view.render_target_update_mode != mode:
			line.view.render_target_update_mode = mode
		if is_wanted and line.raw != null:
			cameras.append(id)
	var mode := SubViewport.UPDATE_ALWAYS if &"program" in now else SubViewport.UPDATE_DISABLED
	if _program_view.render_target_update_mode != mode:
		_program_view.render_target_update_mode = mode
	if mode == SubViewport.UPDATE_ALWAYS:
		_mixer.texture = texture(program)
		if mixing > 0.0:
			(_mixer.material as ShaderMaterial).set_shader_parameter(&"next", texture(preview))
	if cameras.is_empty():
		return
	_turn += 1
	# The one on air gets every other turn, so it moves more smoothly.
	var id := program if _turn % 2 == 0 and program in cameras else cameras[(_turn / 2) % cameras.size()]
	if hot in cameras:
		id = hot
	var line := _lines[id]
	line.camera.global_transform = line.mount.global_transform.orthonormalized()
	line.raw.render_target_update_mode = SubViewport.UPDATE_ONCE


func _set_mixing(amount: float) -> void:
	mixing = amount
	(_mixer.material as ShaderMaterial).set_shader_parameter(&"amount", amount)


func _store() -> void:
	Save.section("stations")[STORE] = {
		"program": String(program), "preview": String(preview), "on_air": on_air, "caption": caption,
	}


func _add_line(id: StringName, title_text: String) -> Line:
	if _lines.has(id):
		remove(id)
	var line := Line.new()
	line.title = title_text
	line.view = _flat_view("Line_" + String(id))
	line.rect = _fill(TextureRect.new())
	var shader := ShaderMaterial.new()
	if _line_shader == null:
		_line_shader = Shader.new()
		_line_shader.code = LINE_SHADER
	shader.shader = _line_shader
	line.rect.material = shader
	line.view.add_child(line.rect)
	_lines[id] = line
	_order.append(id)
	return line


func _flat_view(id: String) -> SubViewport:
	var view := SubViewport.new()
	view.name = id
	view.size = SIZE
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	return view


func _fill(rect: TextureRect) -> TextureRect:
	rect.size = SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return rect


func _build_strap() -> void:
	_strap = Control.new()
	_strap.position = Vector2(34, 198)
	var back := ColorRect.new()
	back.color = Color("#14213d")
	back.size = Vector2(300, 44)
	_strap.add_child(back)
	var stripe := ColorRect.new()
	stripe.color = Color("#e07a2c")
	stripe.size = Vector2(6, 44)
	_strap.add_child(stripe)
	_strap_title = _label(Vector2(16, 2), 19, Color("#f3ead3"))
	_strap_line = _label(Vector2(16, 24), 13, Color("#e9b48a"))
	_program_view.add_child(_strap)
	_show_caption()


func _label(at: Vector2, size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_strap.add_child(label)
	return label


func _show_caption() -> void:
	_strap.visible = not caption.is_empty()
	_strap_title.text = String(caption.get("title", ""))
	_strap_line.text = String(caption.get("line", ""))


## One source. Cameras draw into `raw`, and `view` copies that with grain and
## green screen. Screens only ever show the copy, so a camera can film a screen
## that is showing its own picture.
class Line:
	var title := ""
	var view: SubViewport
	var rect: TextureRect
	var raw: SubViewport
	var camera: Camera3D
	var mount: Node3D
	var art: Control
	var fill: StringName = &""
