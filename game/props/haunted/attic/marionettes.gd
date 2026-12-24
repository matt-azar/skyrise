class_name HauntedMarionettes
extends HauntedAtticProp
## Marionettes on their hooks. Take one by the strings and it dances. Look away
## and they turn their heads to see who is there.

const KINDS: Array[String] = ["undertaker", "bride", "skeleton", "constable", "visitor"]
const STEP := 0.62
const HOOK := 2.35

var _dolls: Array[Dictionary] = []
var _clock := 0.0


func _ready() -> void:
	for i: int in KINDS.size():
		_dolls.append(_doll(KINDS[i], Vector3((i - 2) * STEP, HOOK, 0.18)))
		handle("Make the %s dance" % KINDS[i], Vector3(0.42, 1.1, 0.3), Vector3((i - 2) * STEP, 1.62, 0.18), func(_by: Player) -> void: dance(i))
	HauntedHouse.behind_back(self, 3.0, Vector3(0, 1.8, 0.2), _turn)
	set_process(false)


## A jointed figure on strings, about half a meter tall.
func _doll(kind: String, at: Vector3) -> Dictionary:
	var top := pivot(at)
	box(Vector3(0.26, 0.018, 0.026), Vector3.ZERO, "haunted_wood", top)
	box(Vector3(0.026, 0.016, 0.2), Vector3(0, 0.01, 0), "haunted_wood", top)
	var body := pivot(Vector3(0, -0.72, 0), top)
	var bone := kind == "skeleton"
	var skin := "haunted_bone" if bone else "#d8b48c r0.5"
	var cloth: String = {"undertaker": "#17151b r0.9", "bride": "#d9ceb8 r0.9", "skeleton": "haunted_bone", "constable": "#1c2a44 r0.9", "visitor": "#4a4f58 r0.9"}[kind]
	if bone:
		cylinder(0.01, 0.17, Vector3(0, -0.06, 0), skin, body)
		for i: int in 4:
			var rib := part(HauntedShapes.tube(PackedVector3Array([Vector3(-0.045 + i * 0.004, 0, 0), Vector3(0, 0.004, 0.034), Vector3(0.045 - i * 0.004, 0, 0)]), 0.005, Blocks.material(skin), 6), Vector3(0, 0.0 - i * 0.026, 0), body)
			rib.name = "Rib%d" % i
		rounded(Vector3(0.08, 0.03, 0.04), 0.012, Vector3(0, -0.15, 0), skin, body)
	elif kind == "bride":
		lathe([Vector2(0.14, -0.36), Vector2(0.1, -0.2), Vector2(0.036, -0.09), Vector2(0.056, 0.0), Vector2(0.02, 0.03)], Vector3.ZERO, cloth, body)
	else:
		lathe([Vector2(0.07, -0.17), Vector2(0.056, -0.08), Vector2(0.06, 0.0), Vector2(0.02, 0.03)], Vector3.ZERO, cloth, body)
	var head := pivot(Vector3(0, 0.05, 0), body)
	part(HauntedShapes.sphere(Vector3(0.1, 0.12, 0.105), Blocks.material(skin), 16), Vector3(0, 0.045, 0), head)
	if kind != "visitor": # That one has no face yet.
		for side: float in [-1.0, 1.0]:
			ball(0.013 if bone else 0.009, Vector3(side * 0.022, 0.055, 0.044), "#0c0a0a r0.1", head)
		if not bone:
			part(HauntedShapes.sphere(Vector3(0.018, 0.03, 0.024), Blocks.material(skin), 8), Vector3(0, 0.038, 0.054), head)
			box(Vector3(0.028, 0.004, 0.004), Vector3(0, 0.014, 0.047), "#7a2a24 r0.6", head)
	match kind:
		"undertaker":
			lathe([Vector2(0.08, 0), Vector2(0.052, 0.003), Vector2(0.05, 0.07), Vector2(0.054, 0.1), Vector2(0, 0.1)], Vector3(0, 0.082, 0), "#0c0c10 r0.4", head)
		"constable":
			lathe([Vector2(0.066, 0), Vector2(0.055, 0.03), Vector2(0.03, 0.08), Vector2(0, 0.09)], Vector3(0, 0.075, 0), "#141f34 r0.5", head)
			ball(0.01, Vector3(0, 0.1, 0.054), "haunted_silver", head)
		"bride":
			lathe([Vector2(0.09, -0.12), Vector2(0.074, 0), Vector2(0.056, 0.06), Vector2(0, 0.075)], Vector3(0, 0.04, -0.012), "#efe8d8 r0.9 a0.5", head)
		"visitor":
			lathe([Vector2(0.056, 0), Vector2(0.056, 0.03), Vector2(0.03, 0.055), Vector2(0, 0.06)], Vector3(0, 0.055, -0.008), "#3a2a1e r0.9", head)
	var limbs: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var arm := pivot(Vector3(side * 0.06, 0.005, 0), body)
		cylinder(0.011 if bone else 0.017, 0.12, Vector3(0, -0.06, 0), skin if bone else cloth, arm)
		var fore := pivot(Vector3(0, -0.125, 0), arm)
		cylinder(0.009 if bone else 0.014, 0.1, Vector3(0, -0.05, 0), skin if bone else cloth, fore)
		ball(0.017, Vector3(0, -0.11, 0), skin, fore)
		limbs.append(arm)
		limbs.append(fore)
	for side: float in [-1.0, 1.0]:
		var leg := pivot(Vector3(side * 0.032, -0.16, 0), body)
		if kind != "bride":
			cylinder(0.012 if bone else 0.021, 0.15, Vector3(0, -0.075, 0), skin if bone else cloth, leg)
		var shin := pivot(Vector3(0, -0.155, 0), leg)
		if kind != "bride":
			cylinder(0.01 if bone else 0.018, 0.14, Vector3(0, -0.07, 0), skin if bone else cloth, shin)
		rounded(Vector3(0.034, 0.024, 0.075), 0.01, Vector3(0, -0.15, 0.018), "#1a1210 r0.4", shin)
		limbs.append(leg)
		limbs.append(shin)
	for string: Array in [[-0.012, 0.0, -0.61], [0.012, 0.0, -0.61], [-0.12, 0.0, -0.94], [0.12, 0.0, -0.94]]:
		part(HauntedShapes.tube(PackedVector3Array([Vector3(float(string[0]), 0, 0), Vector3(float(string[0]) * 0.62, float(string[2]), 0.01)]), 0.0012, Blocks.material("#c8bca0 r1"), 4), Vector3.ZERO, top)
	return {"top": top, "body": body, "head": head, "limbs": limbs, "dance": 0.0}


func dance(which: int) -> void:
	_dolls[which].dance = 1.0
	sound("haunted_attic_clack", _dolls[which].top.position + Vector3(0, -0.8, 0), -10.0, randf_range(0.9, 1.15))
	set_process(true)
	fact("haunted_attic_marionette")
	if KINDS[which] == "visitor":
		Captions.say(self, "It has no face. It walks rather like you.")


## Unseen, they look to where the player stands.
func _turn() -> void:
	if house() == null or not is_near(9.0) or house().is_at_peace():
		return
	for doll: Dictionary in _dolls:
		var head := doll.head as Node3D
		var way := (doll.body as Node3D).to_local(house().player().camera.global_position) - head.position
		var angle := clampf(atan2(way.x, way.z), -1.45, 1.45)
		if absf(angle_difference(head.rotation.y, angle)) > 0.25:
			head.rotation.y = angle
			head.rotation.x = clampf(-way.y * 0.12, -0.3, 0.3)


func _process(delta: float) -> void:
	_clock += delta
	var moving := false
	for i: int in _dolls.size():
		var doll := _dolls[i]
		var amount := float(doll.dance)
		if amount <= 0.0:
			continue
		moving = true
		amount = maxf(amount - delta / 5.5, 0.0)
		doll.dance = amount
		var strong := smoothstep(0.0, 0.25, amount)
		var beat := _clock * 6.4 + i
		(doll.body as Node3D).position.y = -0.72 + absf(sin(beat)) * 0.05 * strong
		(doll.body as Node3D).rotation.y = sin(beat * 0.5) * 0.7 * strong
		var limbs: Array = doll.limbs
		for k: int in 4:
			var side := -1.0 if k % 2 == 0 else 1.0
			var lift := maxf(sin(beat + (PI if k % 2 == 1 else 0.0)), 0.0) * strong
			var upper := limbs[k * 2] as Node3D
			var lower := limbs[k * 2 + 1] as Node3D
			upper.rotation = Vector3(-lift * 1.3, 0, side * (0.9 if k < 2 else 0.2) * lift)
			lower.rotation.x = -lift * 1.1 if k < 2 else lift * 1.5
		if int(beat / PI) != int((beat - delta * 6.4) / PI):
			sound("haunted_attic_clack", (doll.top as Node3D).position + Vector3(0, -1.1, 0), -22.0, randf_range(1.2, 1.5))
	if not moving:
		set_process(false)
