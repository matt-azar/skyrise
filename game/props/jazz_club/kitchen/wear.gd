class_name LullKitchenWear
extends Prop
## Mrs. Tibbs's spare apron and cap, on hooks by the door. Anybody who cooks wears them.

var apron_on := false
var cap_on := false

var _apron: Node3D
var _cap: Node3D
var _apron_handle: Interactable
var _cap_handle: Interactable
## What the player sees of the cap: a white edge at the top of the view.
var _brim: MeshInstance3D


func _ready() -> void:
	remember()
	_apron = pivot(Vector3(-0.2, 1.62, 0.03))
	part(PenthouseLarder.cached("lull_apron", _apron_mesh), Vector3.ZERO, _apron)
	words("TIBBS", 0.045, Vector3(0, -0.27, 0.0415), Color("d9694f"), "script", _apron)
	_cap = pivot(Vector3(0.2, 1.5, 0.12))
	part(PenthouseLarder.cached("lull_cap", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.turned([Vector2(0.088, 0), Vector2(0.094, 0), Vector2(0.093, 0.062), Vector2(0.087, 0.062)], "#f6f0e2 r0.9", 28), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.0942, 0.012), Vector2(0.0948, 0.014), Vector2(0.0948, 0.022), Vector2(0.0942, 0.024)], "#d9694f r0.9", 28), Vector3.ZERO]]
		for i: int in 11:
			var way := Vector3(cos(TAU * i / 11.0), 0, sin(TAU * i / 11.0))
			parts.append([PenthouseLarder.orb(Vector3(0.075, 0.07, 0.075), "#f6f0e2 r0.9", 12), way * 0.064 + Vector3.UP * 0.085])
		parts.append([PenthouseLarder.orb(Vector3(0.14, 0.07, 0.14), "#f6f0e2 r0.9", 14), Vector3.UP * 0.09])
		return PenthouseLarder.gather(parts)), Vector3.ZERO, _cap)
	_cap.rotation.x = 0.25
	_apron_handle = handle("", Vector3(0.36, 0.95, 0.12), Vector3(-0.2, 1.2, 0.06), func(_player: Player) -> void:
		apron_on = not apron_on
		sound("hotel_sheets", Vector3(0, 1.3, 0), -12.0, 1.2)
		Captions.say(self, "Tied twice around. You look like you know what you’re doing." if apron_on else "Back on its hook.")
		_show())
	_cap_handle = handle("", Vector3(0.28, 0.3, 0.26), Vector3(0.2, 1.56, 0.12), func(_player: Player) -> void:
		cap_on = not cap_on
		sound("hotel_sheets", Vector3(0, 1.6, 0), -14.0, 1.5)
		Captions.say(self, "It fits. It always fits whoever stayed late." if cap_on else "Back on its hook.")
		_show())
	Blocks.light_from_probes(self)
	_show()


## Hanging cloth: a bib that widens at the waist into a skirt with folds.
static func _apron_mesh() -> Mesh:
	const ACROSS := 40
	const DOWN := 26
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in DOWN + 1:
		var low := float(row) / DOWN
		var y := lerpf(-0.12, -0.96, low)
		var skirt := smoothstep(0.3, 0.44, low)
		var half := lerpf(lerpf(0.085, 0.11, clampf(low / 0.3, 0.0, 1.0)), 0.165 + 0.02 * low, skirt)
		var deep := lerpf(0.004, 0.017, skirt) * (0.6 + 0.4 * low)
		for column: int in ACROSS + 1:
			var share := column * 2.0 / ACROSS - 1.0
			var fold := sin(share * 15.0 + 0.7 * sin(low * 3.0)) + 0.4 * sin(share * 27.0 + 1.3)
			var hem := 0.012 * share * share * skirt + 0.004 * fold * low * skirt
			tool.set_uv(Vector2(share, low))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(share * half, y + hem, (0.026 + deep * fold) * (1.0 - pow(absf(share), 8.0)) + 0.004))
	for row: int in DOWN:
		for column: int in ACROSS:
			var at := row * (ACROSS + 1) + column
			for corner: int in [at, at + 1, at + ACROSS + 1, at + 1, at + ACROSS + 2, at + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	tool.set_material(Blocks.material("#f4eddc r0.95"))
	var parts: Array = [[tool.commit(), Vector3.ZERO]]
	parts.append([PenthouseLarder.slab(Vector3(0.3, 0.03, 0.012), 0.004, "#d9694f r0.9"), Vector3(0, -0.435, 0.036)])
	parts.append([PenthouseLarder.slab(Vector3(0.172, 0.014, 0.012), 0.004, "#d9694f r0.9"), Vector3(0, -0.13, 0.026)])
	parts.append([PenthouseLarder.bent([Vector3(-0.08, -0.13, 0.02), Vector3(-0.03, -0.03, 0.022), Vector3(0, 0.01, 0.03), Vector3(0.03, -0.03, 0.022), Vector3(0.08, -0.13, 0.02)], 0.006, "#d9694f r0.9", 6), Vector3.ZERO])
	for side: float in [-1.0, 1.0]:
		parts.append([PenthouseLarder.bent([Vector3(side * 0.15, -0.435, 0.03), Vector3(side * 0.185, -0.55, 0.022), Vector3(side * 0.178, -0.76, 0.018)], 0.006, "#d9694f r0.9", 6), Vector3.ZERO])
	return PenthouseLarder.gather(parts)


func _show() -> void:
	_apron.visible = not apron_on
	_cap.visible = not cap_on
	_apron_handle.prompt = "Hang up the apron" if apron_on else "Put on the apron"
	_cap_handle.prompt = "Hang up the cap" if cap_on else "Put on the cap"
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _brim != null:
		_brim.queue_free()
		_brim = null
	if cap_on and player != null:
		_brim = MeshInstance3D.new()
		_brim.mesh = PenthouseLarder.cached("lull_brim", func() -> Mesh: return PenthouseLarder.turned([Vector2(0.115, 0), Vector2(0.125, 0), Vector2(0.125, 0.05), Vector2(0.115, 0.05)], "#f6f0e2 r0.9", 32))
		_brim.position = Vector3(0, 0.084, -0.02)
		_brim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		player.camera.add_child(_brim)


func _exit_tree() -> void:
	if _brim != null and is_instance_valid(_brim):
		_brim.queue_free()
		_brim = null


func capture() -> Variant:
	return {"apron": apron_on, "cap": cap_on}


func restore(state: Variant) -> void:
	apron_on = bool((state as Dictionary).get("apron", false))
	cap_on = bool((state as Dictionary).get("cap", false))
	_show()
