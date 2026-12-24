class_name LullAlleyBills
extends Prop
## Boards with years of bills pasted on them, real ones, layer over layer. Tear one off and there
## is an older one under it. Nobody has seen the person who pastes them back.

const FILE := "res://data/jazz_club/alley_bills.json"
const FACE := 0.0795


class Stack extends RefCounted:
	var sheets: Array[MeshInstance3D] = []
	var titles: Array[String] = []
	var gone := 0
	var use: Interactable
	var busy := false


var stacks: Array[Stack] = []


func _ready() -> void:
	remember()
	for place: Dictionary in Building.read_json(FILE).stacks:
		var stack := Stack.new()
		var at := Vector3(place.at[0], place.at[1], FACE)
		var sheets: Array = place.sheets # From the oldest to the newest.
		var largest := Vector2.ZERO
		for i: int in sheets.size():
			var sheet: Dictionary = sheets[i]
			var picture := load(String(sheet.picture)) as Texture2D
			var size := Vector2(float(sheet.width), float(sheet.width) * picture.get_height() / picture.get_width())
			largest = largest.max(size)
			var paint := ShaderMaterial.new()
			paint.shader = load("res://game/props/jazz_club/alley/bill.gdshader")
			paint.set_shader_parameter(&"picture", picture)
			paint.set_shader_parameter(&"seed", stacks.size() * 7.3 + i * 2.9)
			paint.set_shader_parameter(&"torn", float(sheet.get("torn", 0.25)))
			paint.set_shader_parameter(&"size", size)
			var quad := QuadMesh.new()
			quad.size = size
			quad.subdivide_width = 8
			quad.subdivide_depth = 8
			quad.material = paint
			var shift: Array = sheet.get("shift", [0, 0])
			var node := part(quad, at + Vector3(shift[0], shift[1], i * 0.0022))
			node.rotation.z = deg_to_rad(float(sheet.get("tilt", 0.0)))
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stack.sheets.append(node)
			stack.titles.append(String(sheet.title))
		stack.use = handle("Tear off a layer", Vector3(largest.x * 0.9, largest.y * 0.9, 0.06), at + Vector3(0, 0, 0.02), func(_by: Player) -> void: tear(stack))
		stacks.append(stack)


func tear(stack: Stack) -> void:
	if stack.busy:
		return
	var top := stack.sheets.size() - 1 - stack.gone
	if top <= 0: # The oldest stays.
		Captions.say(self, stack.titles[0], 4.0)
		return
	stack.busy = true
	stack.gone += 1
	sound("jazz_alley_tear", stack.sheets[top].position, -4.0, randf_range(0.92, 1.08))
	var paint := (stack.sheets[top].mesh as QuadMesh).material as ShaderMaterial
	var off := create_tween()
	off.tween_method(func(much: float) -> void: paint.set_shader_parameter(&"peel", much), 0.0, 1.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	off.tween_callback(func() -> void:
		stack.sheets[top].visible = false
		stack.busy = false
		_name(stack)
		Captions.say(self, stack.titles[top - 1], 4.0))
	_paste_later(stack)


func _name(stack: Stack) -> void:
	stack.use.prompt = "Read the oldest bill" if stack.gone >= stack.sheets.size() - 1 else "Tear off a layer"


func _paste_later(stack: Stack) -> void:
	var club := Lull.of(self)
	if club == null or stack.gone < stack.sheets.size() - 1:
		return
	await get_tree().create_timer(90.0, false).timeout
	if is_inside_tree():
		club.when_unseen(self, stack.sheets[0].position, func() -> void: _show(stack, 0))


func _show(stack: Stack, gone: int) -> void:
	stack.gone = gone
	for i: int in stack.sheets.size():
		stack.sheets[i].visible = i < stack.sheets.size() - gone
		((stack.sheets[i].mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"peel", 0.0)
	_name(stack)


func capture() -> Variant:
	return stacks.map(func(stack: Stack) -> int: return stack.gone)


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), stacks.size()):
		_show(stacks[i], clampi(int(state[i]), 0, stacks[i].sheets.size() - 1))
