class_name RomeFieldRock
extends Prop
## "Come, poor remains of friends, rest on this rock." Act 5, scene 5, with nobody in it: a
## sword, four friends' things round a small fire, and a bare slab. Three will not do what is
## asked, one is asleep, and the sword is set down in the earth. Then a cloth is laid.
##
## The stones and what lies on them are made in the data. Nothing is shown here, and nothing is
## ever done with the sword but carrying it and setting it down.

enum { ASKING, ASKED, SET, LAID }

const SAYS := "rome_field_rock/"
const SLAB := Vector3(0, 0, -2.75) # Its middle, on the ground.
const SLAB_SIZE := Vector3(1.95, 0.5, 0.72)
const EARTH := Vector3(-1.42, 0, -2.75)
const FIRE := Vector3(0, 0.05, 1.25)
const SWORD := Vector3(0.05, 0.5, -0.5)
const STONE_TOP := 0.52
const FLATTER := 0.75
const PALE := "#d6cab0 r0.95"
const CLOTHS := Vector3(1.75, 0.44, -1.5)
## Who, where to ask them, and what is said there without the sword.
const FRIENDS: Array[Array] = [
	["Clitus", Vector3(-1.62, 0.35, 0.75), "This is Clitus’s torch. It has gone out."],
	["Dardanius", Vector3(-1.05, 0.35, 2.35), "This is Dardanius’s shield. It is dented."],
	["Volumnius", Vector3(1.05, 0.35, 2.35), "These are Volumnius’s school tablets. He and Brutus went to school together."],
	["Strato", Vector3(1.62, 0.35, 0.75), "This is Strato’s cloak. Strato is asleep."],
]

var stage := ASKING
var asked: Array[bool] = [false, false, false]
var cloth := "" # What was laid: crimson or pale.

var _sword: Node3D
var _take: Interactable
var _set: Interactable
var _lay: Interactable
var _folds: Array[Node3D] = []
var _fold_handles: Array[Interactable] = []
var _drapes: Array[MeshInstance3D] = []
var _voice: Voice
var _light: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _steps: Array[Callable] = []
var _wait := 0.0


func _ready() -> void:
	_flatten()
	_sword = pivot(SWORD)
	_build_sword(_sword)
	_take = handle("Take up Brutus’s sword", Vector3(0.95, 0.3, 0.4), SWORD, _on_take)
	for i: int in FRIENDS.size():
		handle("Ask " + FRIENDS[i][0], Vector3(0.62, 0.6, 0.62), FRIENDS[i][1], _on_ask.bind(i))
	_set = handle("Set the sword in the earth", Vector3(0.5, 0.7, 0.6), EARTH + Vector3(0, 0.35, 0), _on_set)
	_lay = handle("Lay the cloth", SLAB_SIZE + Vector3(0.1, 0.2, 0.1), SLAB + Vector3(0, SLAB_SIZE.y / 2.0 + 0.05, 0), _on_lay)
	for i: int in 2:
		var at := CLOTHS + Vector3(-0.16 + 0.34 * i, 0, 0)
		var fold := pivot(at)
		for k: int in 3:
			rounded(Vector3(0.28 - k * 0.012, 0.028, 0.3 - k * 0.01), 0.012, Vector3(0, 0.014 + k * 0.027, 0), PALE if i == 0 else "rome_crimson", fold)
		_folds.append(fold)
		_fold_handles.append(handle("Take the %s cloth" % ["pale", "crimson"][i], Vector3(0.3, 0.18, 0.34), at + Vector3(0, 0.06, 0), _on_cloth.bind(i)))
		var drape := part(_drape_mesh(i), SLAB)
		_drapes.append(drape)
	_voice = Voice.add_to(self, Vector3(0, 1.3, -0.6))
	_light = lamp(FIRE + Vector3(0, 0.45, 0), Color("ff9c50"), 1.3, 5.0)
	for i: int in 3:
		var a := i * TAU / 3.0
		_flames.append(RomeFlame.add(self, FIRE + Vector3(cos(a) * 0.09, 0.04, sin(a) * 0.09), 0.26 + 0.05 * i))
	remember()
	_show()
	set_process(false)


## The big stone reaches so far down that it hung through the ceiling of Caesar's study, below.
## It is pressed flatter from its top, so what lies on it stays where it is.
func _flatten() -> void:
	for child: Node in get_children():
		if child.name.begins_with("RockMoss"):
			var stone := child as Node3D # The first is the big one.
			stone.position.y = STONE_TOP - (STONE_TOP - stone.position.y) * FLATTER
			stone.scale.y *= FLATTER
			return


static func _build(prop: Prop, to: Node3D) -> void:
	# Lying along X with the hilt to the west. The point is blunt with use.
	prop.part(_blade(), Vector3(0.12, 0, 0), to)
	prop.cylinder(0.013, 0.1, Vector3(-0.005, 0, 0), "#3b2416 r0.7", to).rotation.z = PI / 2
	prop.rounded(Vector3(0.022, 0.028, 0.085), 0.008, Vector3(0.053, 0, 0), "#7a5a30 r0.42 m0.85", to)
	prop.ball(0.022, Vector3(-0.07, 0, 0), "#7a5a30 r0.42 m0.85", to)


func _build_sword(to: Node3D) -> void:
	_build(self, to)


static func _blade() -> Mesh:
	var half: Array[Vector2] = [Vector2(-0.056, 0.026), Vector2(0.08, 0.021), Vector2(0.25, 0.024), Vector2(0.41, 0.019), Vector2(0.52, 0.0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: float in [-1.0, 1.0]:
		for edge: float in [-1.0, 1.0]:
			tool.set_smooth_group(-1)
			for i: int in half.size() - 1:
				var a := Vector3(half[i].x, face * 0.0045, 0)
				var b := Vector3(half[i + 1].x, face * (0.0045 if i < 3 else 0.0), 0)
				var c := Vector3(half[i].x, 0, edge * half[i].y)
				var d := Vector3(half[i + 1].x, 0, edge * half[i + 1].y)
				var order: Array[Vector3] = [a, b, c, b, d, c]
				if face * edge > 0.0:
					order = [a, c, b, b, c, d]
				for corner: Vector3 in order:
					tool.set_normal(Vector3(0, face, edge * 0.35).normalized())
					tool.add_vertex(corner)
	var mesh := tool.commit()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("9a9a96")
	steel.metallic = 0.8
	steel.roughness = 0.34
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, steel)
	return mesh


## A cloth over the bare slab, hanging a little unevenly.
func _drape_mesh(which: int) -> Mesh:
	const ACROSS := 40
	const DEEP := 26
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector2(SLAB_SIZE.x / 2.0 + 0.035, SLAB_SIZE.z / 2.0 + 0.035)
	for j: int in DEEP + 1:
		for i: int in ACROSS + 1:
			var x := (float(i) / ACROSS - 0.5) * 2.0 * (half.x + 0.26)
			var z := (float(j) / DEEP - 0.5) * 2.0 * (half.y + 0.36)
			var over := Vector2(maxf(absf(x) - half.x, 0.0), maxf(absf(z) - half.y, 0.0))
			var drop := maxf(over.x, over.y) + minf(over.x, over.y) * 0.35
			var fold := sin(x * 17.0 + z * 3.0) * 0.5 + sin(z * 21.0 - x * 4.0) * 0.5
			var out := minf(drop, 0.12) * 0.22 * (1.0 + fold)
			var at := Vector3(clampf(x, -half.x, half.x), SLAB_SIZE.y + 0.014 - drop + 0.004 * sin(x * 9.0 + z * 5.0), clampf(z, -half.y, half.y))
			at.x += signf(x) * out * float(over.x > 0.0)
			at.z += signf(z) * out * float(over.y > 0.0)
			tool.set_uv(Vector2(float(i) / ACROSS, float(j) / DEEP))
			tool.add_vertex(at)
	for j: int in DEEP:
		for i: int in ACROSS:
			var a := j * (ACROSS + 1) + i
			for corner: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var mesh := tool.commit()
	mesh.surface_set_material(0, Blocks.material(PALE if which == 0 else "rome_crimson"))
	return mesh


func capture() -> Dictionary:
	return {"stage": stage, "asked": asked, "cloth": cloth}


func restore(state: Dictionary) -> void:
	stage = clampi(int(state.get("stage", ASKING)), ASKING, LAID)
	var had: Array = state.get("asked", [])
	for i: int in mini(had.size(), asked.size()):
		asked[i] = bool(had[i])
	cloth = String(state.get("cloth", ""))
	if stage == LAID and not cloth in ["pale", "crimson"]:
		stage = SET
	_steps.clear()
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	while _wait <= 0.0 and not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		_wait = step.call()
	if _wait <= 0.0 and _steps.is_empty():
		set_process(false)


func _then(seconds: float, action: Callable) -> void:
	_steps.append(func() -> float:
		action.call()
		return seconds)
	set_process(true)


func _speak(line: String) -> void:
	_voice.speak(SAYS + line)


func _on_take(player: Player) -> void:
	if Hands.has(self, "brutus_sword"):
		Hands.of(player).discard()
		sound("clink", SWORD, -8.0)
		_show()
		return
	for node: Node in get_tree().root.find_children("Dropped*", "RigidBody3D", true, false): # There is only one.
		var dropped := node as Hands.Dropped
		if dropped != null and dropped.item.id == &"brutus_sword":
			dropped.queue_free()
	var held := Held.new(&"brutus_sword", "Brutus’s sword", Vector3(0.62, 0.05, 0.1))
	_build(self, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.15, 0.5, 0.05)), Vector3(0.02, -0.28, -0.55)) # Across, never toward anyone.
	Hands.of(player).take(held)
	sound("clink", SWORD, -10.0, 0.8)
	if stage == ASKING and not asked.has(true):
		_speak("rest")
	_show()


func _on_ask(_player: Player, who: int) -> void:
	if stage >= SET or not Hands.has(self, "brutus_sword"):
		Captions.say(self, FRIENDS[who][2])
		return
	if who < 3:
		var already := asked[who]
		asked[who] = true
		_steps.clear()
		_voice.position = FRIENDS[who][1] + Vector3.UP * 0.7
		_speak(["clitus", "dardanius", "volumnius"][who])
		if not already and not asked.has(false):
			_then(3.8, func() -> void: pass)
			_then(0.0, func() -> void:
				_voice.position = Vector3(0, 1.3, -0.6)
				_speak("true_to_me"))
	elif asked.has(false):
		Captions.say(self, "Strato is asleep. Ask the others first.")
	else:
		stage = ASKED
		_steps.clear()
		_voice.position = FRIENDS[3][1] + Vector3.UP * 0.7
		_speak("strato")
	_show()


func _on_set(player: Player) -> void:
	if not Hands.has(self, "brutus_sword"):
		Captions.say(self, "The sword goes here.")
		return
	Hands.of(player).discard()
	stage = SET
	sound("rome_field_sword", EARTH)
	_show()
	_steps.clear()
	_voice.position = Vector3(0, 1.3, -0.6)
	_then(2.4, _dim)
	_then(8.5, _speak.bind("night"))
	_then(3.0, sound.bind("rome_field_alarum", Vector3(0, 1, -8), -14.0))
	_then(4.6, _speak.bind("noblest"))
	_then(11.0, _speak.bind("gentle"))
	_then(0.0, _speak.bind("virtue"))


## The fire sinks, and the light goes with it.
func _dim() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_light, "light_energy", 0.4, 5.0)
	for flame: MeshInstance3D in _flames:
		tween.tween_property(flame, "scale", Vector3.ONE * 0.4, 5.0)


func _on_cloth(player: Player, which: int) -> void:
	if stage < SET:
		Captions.say(self, "There are two folded cloths, one from each army.")
		return
	var id := ["pale", "crimson"][which] as String
	var held := Held.new(StringName(id + "_cloth"), id.capitalize() + " cloth", Vector3(0.28, 0.09, 0.3))
	for k: int in 3:
		rounded(Vector3(0.28, 0.028, 0.3), 0.012, Vector3(0, 0.014 + k * 0.027, 0), PALE if which == 0 else "rome_crimson", held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.05, -0.36, -0.55))
	Hands.of(player).take(held)
	sound("rome_field_cloth", CLOTHS, -8.0)
	_show()


func _on_lay(player: Player) -> void:
	if stage == LAID:
		stage = ASKING
		cloth = ""
		asked.fill(false)
		sound("rome_field_cloth", SLAB)
		Captions.say(self, "You fold the cloth and put the sword back on the rock.")
		_show()
		return
	if stage < SET:
		Captions.say(self, "The stone is bare and has been swept.")
		return
	for id: String in ["pale", "crimson"]:
		if Hands.has(self, id + "_cloth"):
			Hands.of(player).discard()
			cloth = id
			stage = LAID
			sound("rome_field_cloth", SLAB)
			_steps.clear()
			_then(0.0, _speak.bind("field_to_rest"))
			var rome := Rome.of(self)
			if rome != null:
				rome.memory["brutus_cloth"] = id
				rome.tell(&"brutus_at_rest", {"cloth": id})
			Rome.play(self, "5.5")
			_show()
			return
	Captions.say(self, "The stone needs a cloth. There are two on the small stone.")


func _show() -> void:
	var low := stage >= SET
	_light.light_energy = 0.45 if low else 1.3
	for flame: MeshInstance3D in _flames:
		flame.scale = Vector3.ONE * (0.4 if low else 1.0)
	var carried := RomeField.holds(self, "brutus_sword")
	_sword.visible = stage >= SET or not carried
	if stage >= SET: # Upright in the ground.
		_sword.transform = Transform3D(Basis(Vector3(0.05, 0, 1).normalized(), -PI / 2), EARTH + Vector3(0, 0.47, 0))
	else:
		_sword.transform = Transform3D(Basis(Vector3.UP, 0.18), SWORD)
	_take.enabled = stage < SET
	_take.prompt = "Lay the sword on the rock" if carried else "Take up Brutus’s sword"
	_set.enabled = stage == ASKED
	_lay.prompt = "Fold the cloth again" if stage == LAID else "Lay a cloth over the stone" if stage == SET else "The bare stone"
	for i: int in 2:
		var id: String = ["pale", "crimson"][i]
		_drapes[i].visible = stage == LAID and cloth == id
		_folds[i].visible = not (stage == LAID and cloth == id)
		_fold_handles[i].enabled = stage != LAID
