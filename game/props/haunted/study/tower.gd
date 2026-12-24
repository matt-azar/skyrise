class_name HauntedStudyTower
extends HauntedProp
## Adelaide's model of the tower. Each turn of the crank slides five floors in
## under the house, until it stands on the sixty-fifth. Then the rest of the
## tower goes up around it.

const STAGES := 13
const BASE := 0.78
const STORY := 0.066
const HOUSE := 0.17

var stage := 0

var _floors: Array[Node3D] = []
var _house: Node3D
var _cap: Node3D
var _crank: Node3D
var _handle: Interactable
var _lit: StandardMaterial3D
var _moving := false


func _ready() -> void:
	remember()
	_lit = StandardMaterial3D.new()
	_lit.albedo_color = Color("3a3224")
	_lit.emission = Color("ffb75a")
	_lit.emission_enabled = true
	_lit.emission_energy_multiplier = 0.0
	for i: int in STAGES:
		var block := pivot(Vector3(0, BASE + i * STORY, 0))
		_block(block, 0.3 if i < 8 else 0.26, STORY)
		_floors.append(block)
	_house = pivot(Vector3(0, BASE, 0))
	_build_house(_house)
	_cap = pivot(Vector3(0, BASE + STAGES * STORY, 0))
	_build_cap(_cap)
	_crank = pivot(Vector3(0.21, 0.66, 0.31))
	cylinder(0.022, 0.03, Vector3.ZERO, "haunted_brass", _crank).rotation.x = PI / 2.0
	tube([Vector3(0, 0, 0.012), Vector3(0, 0.07, 0.02)], 0.006, "haunted_brass", _crank)
	cylinder(0.011, 0.05, Vector3(0, 0.07, 0.045), "haunted_wood", _crank).rotation.x = PI / 2.0
	_handle = handle("Turn the crank", Vector3(0.26, 0.26, 0.16), Vector3(0.21, 0.67, 0.36), func(_player: Player) -> void: crank())
	_show()


func capture() -> Variant:
	return stage


func restore(state: Variant) -> void:
	stage = int(state)
	_show()


func _block(parent: Node3D, wide: float, tall: float) -> void:
	var stone := "#a79a80 r0.8"
	box(Vector3(wide, tall - 0.006, wide * 0.8), Vector3(0, tall / 2.0, 0), stone, parent).visibility_range_end = 0.0
	box(Vector3(wide + 0.008, 0.005, wide * 0.8 + 0.008), Vector3(0, tall - 0.0025, 0), "#8a7d64 r0.8", parent)
	for row: int in 4:
		for face: int in 3: # Windows on the front and both sides.
			var band := box(Vector3(wide * (0.9 if face == 0 else 0.7), 0.0062, 0.0015), Vector3.ZERO, "#1a2230 r0.2", parent)
			band.rotation.y = [0.0, PI / 2.0, -PI / 2.0][face]
			band.position = Vector3([0.0, wide / 2.0 + 0.0004, -wide / 2.0 - 0.0004][face], 0.011 + row * 0.0146, wide * 0.4 + 0.0004 if face == 0 else 0.0)
	for i: int in 7:
		box(Vector3(0.004, tall - 0.008, 0.003), Vector3((i - 3) * wide / 7.0, tall / 2.0, wide * 0.4 + 0.001), stone, parent)


func _build_house(parent: Node3D) -> void:
	var siding := "#c8c0ac r0.8"
	var roof := "#2c2a30 r0.7"
	box(Vector3(0.2, 0.09, 0.12), Vector3(0, 0.045, 0), siding, parent)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.112, 0), Vector2(0.112, 0), Vector2(0.075, 0.045), Vector2(-0.075, 0.045)]), 0.135, Blocks.material(roof)), Vector3(0, 0.09, 0), parent)
	box(Vector3(0.07, 0.125, 0.03), Vector3(0, 0.0625, 0.06), siding, parent)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.043, 0), Vector2(0.043, 0), Vector2(0, 0.045)]), 0.07, Blocks.material(roof)), Vector3(0, 0.125, 0.045), parent)
	for x: float in [-0.075, 0.075]:
		box(Vector3(0.016, 0.05, 0.016), Vector3(x, 0.145, -0.02), "#6a3a2a r0.9", parent)
	for at: Vector3 in [Vector3(-0.07, 0.065, 0.061), Vector3(-0.07, 0.026, 0.061), Vector3(0.07, 0.065, 0.061), Vector3(0.07, 0.026, 0.061), Vector3(0, 0.1, 0.076), Vector3(0, 0.068, 0.076)]:
		var pane := box(Vector3(0.017, 0.022, 0.001), at, "glass", parent)
		pane.material_override = _lit
	box(Vector3(0.02, 0.036, 0.002), Vector3(0, 0.018, 0.076), "#2a1410 r0.4", parent)


## The floors above the house, open at the front where it sits.
func _build_cap(parent: Node3D) -> void:
	var stone := "#a79a80 r0.8"
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, HOUSE + 0.03, 0.2), Vector3(side * 0.122, (HOUSE + 0.03) / 2.0, 0), stone, parent)
	box(Vector3(0.25, HOUSE + 0.03, 0.01), Vector3(0, (HOUSE + 0.03) / 2.0, -0.098), stone, parent)
	for i: int in 3:
		var block := pivot(Vector3(0, HOUSE + 0.03 + i * STORY, 0), parent)
		_block(block, [0.25, 0.2, 0.14][i], STORY)
	lathe([Vector2(0.03, 0), Vector2(0.022, 0.03), Vector2(0.004, 0.05), Vector2(0.002, 0.13), Vector2(0, 0.14)], Vector3(0, HOUSE + 0.03 + STORY * 3, 0), "haunted_brass", parent)


func crank() -> void:
	if _moving:
		return
	_moving = true
	var turn := create_tween()
	turn.tween_property(_crank, ^"rotation:z", -TAU * (1.0 if stage < STAGES else 3.0), 0.9 if stage < STAGES else 2.0).as_relative()
	sound("hotel_crank", _crank.position, -7.0, 1.1)
	if stage >= STAGES: # All the way down again.
		stage = 0
		create_tween().tween_property(_lit, ^"emission_energy_multiplier", 0.0, 0.5)
		var down := create_tween()
		down.tween_property(_cap, ^"scale", Vector3(1, 0.01, 1), 0.5)
		down.tween_callback(_cap.hide)
		for i: int in range(STAGES - 1, -1, -1):
			down.tween_callback(_floors[i].hide)
			down.tween_property(_house, ^"position:y", BASE + i * STORY, 0.09)
		await down.finished
	else:
		stage += 1
		var added := _floors[stage - 1]
		added.position = Vector3(0, BASE + (stage - 1) * STORY, -0.4)
		added.scale = Vector3(1, 0.05, 1)
		added.show()
		var up := create_tween().set_trans(Tween.TRANS_SINE)
		up.tween_property(added, ^"position:z", 0.0, 0.35)
		up.tween_property(added, ^"scale:y", 1.0, 0.45)
		up.parallel().tween_property(_house, ^"position:y", BASE + stage * STORY, 0.45)
		await up.finished
		if not is_inside_tree():
			return
		sound("hotel_lib_shelf", Vector3(0, 1.0, 0), -12.0, 1.3)
		if stage == STAGES:
			await _finish()
	if not is_inside_tree():
		return
	Captions.say(self, String((HauntedStudy.words("tower") as Array)[stage]), 3.4)
	_moving = false
	_show()


func _finish() -> void:
	_cap.scale = Vector3(1, 0.01, 1)
	_cap.show()
	var up := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(_cap, ^"scale:y", 1.0, 0.9)
	await up.finished
	if not is_inside_tree():
		return
	sound("elevator_ding", Vector3(0, 1.4, 0), -14.0, 1.5)
	create_tween().tween_property(_lit, ^"emission_energy_multiplier", 2.2, 1.2)
	fact("haunted_study_tower")
	HauntedStudy.tell(self, &"study_tower")


func _show() -> void:
	for i: int in STAGES:
		_floors[i].visible = i < stage
		_floors[i].position = Vector3(0, BASE + i * STORY, 0)
		_floors[i].scale = Vector3.ONE
	_house.position.y = BASE + stage * STORY
	_cap.visible = stage == STAGES
	_cap.scale = Vector3.ONE
	if not _moving:
		_lit.emission_energy_multiplier = 2.2 if stage == STAGES else 0.0
	_handle.prompt = "Let it all down" if stage == STAGES else "Turn the crank"
