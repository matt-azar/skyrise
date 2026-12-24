class_name CathedralCryptArch
extends Prop
## An arch to put up from seven numbered stones. Six of the numbers are also numbers upside down,
## so the bar painted under each one tells which way it reads. Low ones climb the left side, high
## ones the right, and 88 closes it. With the wedges knocked out the timber drops and it stands.

const MODELS := "res://art/models/cathedral_crypt/"
const INNER := 0.86 # As ARCH in tools/cathedral/crypt_models.py
const SPRING := 1.24
const STONES: Array[int] = [66, 68, 86, 88, 89, 98, 99] ## From the left springing to the right
const KEY := 3
const LYING: Array[Vector3] = [ ## Where each waits, on the two trestles
	Vector3(2.62, 0.46, -0.85), Vector3(-2.62, 0.46, 0.55), Vector3(2.62, 0.46, 0.45), Vector3(-2.62, 0.46, -0.1), Vector3(2.62, 0.46, -0.2), Vector3(-2.62, 0.46, -0.75), Vector3(2.62, 0.46, 1.1),
]
const FLIPPED: Array[int] = [66, 89, 98] ## Lying with the number the wrong way up
const HELD := "cathedral_crypt_stone"

var set_stones: Array[int] = []
var stands := false
var cleared := false

var _stones: Dictionary[int, Held] = {}
var _handles: Dictionary[int, Interactable] = {}
var _timber: Node3D
var _shape: CollisionShape3D
var _wedge: Interactable
var _place: Interactable


func _ready() -> void:
	remember()
	var model := load(MODELS + "voussoir.glb") as PackedScene
	for i: int in STONES.size():
		var number := STONES[i]
		var stone := Held.new(StringName("%s:%d" % [HELD, number]), "Stone", Vector3(0.44, 0.42, 0.46))
		stone.mass = 40.0
		stone.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.25, 0)).scaled(Vector3.ONE * 0.62), Vector3(0.16, -0.42, -0.72))
		stone.add_child(model.instantiate())
		for side: float in [1.0, -1.0]: # The number on both faces
			var paint := Node3D.new()
			paint.rotation.y = 0.0 if side > 0.0 else PI
			paint.position = Vector3(0, 0.17, side * 0.232)
			stone.add_child(paint)
			words(str(number), 0.13, Vector3.ZERO, Color("2b2622"), "serif_bold", paint)
			box(Vector3(0.15, 0.012, 0.001), Vector3(0, -0.075, 0), "#2b2622 r1", paint)
		Blocks.light_from_probes(stone)
		_stones[number] = stone
		add_child(stone)
		_handles[number] = handle("Lift the stone", Vector3(0.42, 0.42, 0.46), LYING[i] + Vector3(0, 0.2, 0), _lift.bind(number))
		_lay(number)
	_timber = pivot(Vector3(0, SPRING, 0))
	_timber.add_child((load(MODELS + "centering.glb") as PackedScene).instantiate())
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.15, 0.15]:
			box(Vector3(0.09, SPRING - 0.06, 0.09), Vector3(x, -SPRING / 2.0 - 0.03, z), "cathedral_oak_loose", _timber)
		box(Vector3(0.14, 0.05, 0.42), Vector3(x, -0.03, 0), "#8a6a45 r0.7", _timber).rotation.z = 0.12
	Blocks.light_from_probes(_timber)
	var body := StaticBody3D.new()
	add_child(body)
	Blocks.add_shape(body, "Shape", Vector3(1.66, SPRING + 0.8, 0.44), Vector3(0, (SPRING + 0.8) / 2.0, 0))
	_shape = body.get_node(^"Shape") as CollisionShape3D
	_wedge = handle("Knock out the wedges", Vector3(1.5, 0.3, 0.56), Vector3(0, SPRING - 0.12, 0), func(_player: Player) -> void: _strike())
	_place = handle("Set the stone", Vector3(2.6, 1.5, 0.6), Vector3(0, SPRING + 0.85, 0), _set_stone)
	_show()


func _lay(number: int) -> void:
	var i := STONES.find(number)
	var stone := _stones[number]
	stone.transform = Transform3D(Basis(Vector3.UP, (-PI / 2.0 if LYING[i].x > 0.0 else PI / 2.0) + 0.12 * sin(i * 2.7)), LYING[i])
	if number in FLIPPED:
		stone.transform = stone.transform * Transform3D(Basis(Vector3.BACK, PI), Vector3(0, 0.4, 0))


func _in_arch(number: int) -> Transform3D:
	var turn := Basis(Vector3.BACK, (KEY - STONES.find(number)) * PI / 7.0)
	return Transform3D(turn, Vector3(0, SPRING, 0) + turn * Vector3(0, INNER, 0))


func _lift(player: Player, number: int) -> void:
	var hands := Hands.of(player)
	var stone := _stones[number]
	sound("cathedral_crypt_lift", _handles[number].position, -4.0)
	if hands.item == stone:
		hands.give()
		add_child(stone)
		_lay(number)
	else:
		var lying := stone.get_parent()
		lying.remove_child(stone)
		if lying is Hands.Dropped:
			lying.queue_free()
		hands.take(stone)
	_show()


## The stones that can go in now: the next up each side, then the key.
func wanted() -> Array[int]:
	var next: Array[int] = []
	for way: Array in [range(KEY), range(STONES.size() - 1, KEY, -1)]:
		for i: int in way:
			if not STONES[i] in set_stones:
				next.append(STONES[i])
				break
	return next if not next.is_empty() else ([STONES[KEY]] as Array[int]) if set_stones.size() < STONES.size() else next


func _set_stone(player: Player) -> void:
	if set_stones.size() == STONES.size():
		Captions.say(self, "It is holding itself up. Nothing else in here does." if stands else "Every stone is in. The wedges can come out.")
		return
	var held := Hands.of(player).item
	if held == null or not String(held.id).begins_with(HELD):
		Captions.say(self, "Seven stones, and a drawing on the easel.")
		return
	var number := String(held.id).get_slice(":", 1).to_int()
	if not number in wanted():
		sound("cathedral_crypt_rock", Vector3(0, SPRING + 0.5, 0), -2.0)
		Captions.say(self, "It rocks. This isn't the next one up." if number != STONES[KEY] else "That one goes in last, from above.")
		return
	Hands.of(player).give()
	add_child(held)
	set_stones.append(number)
	var to := _in_arch(number)
	held.transform = to.translated_local(Vector3(0, 0.12, 0))
	create_tween().tween_property(held, ^"transform", to, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	sound("cathedral_crypt_stone", to.origin, 0.0, randf_range(0.95, 1.05))
	_show()


func _strike() -> void:
	if set_stones.size() < STONES.size():
		Captions.say(self, "Not until the last stone is in.")
		return
	stands = true
	sound("cathedral_crypt_knock", Vector3(0, SPRING, 0), 0.0)
	var drop := create_tween()
	drop.tween_interval(1.1)
	drop.tween_property(_timber, ^"position:y", SPRING - 0.09, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	drop.tween_callback(func() -> void: sound("cathedral_crypt_settle", Vector3(0, SPRING + 0.8, 0), 2.0))
	drop.tween_interval(1.6)
	drop.tween_callback(func() -> void:
		Captions.say(self, "It drops an inch, thinks about it, and stands.")
		_clear_later())
	_show()


func _clear_later() -> void:
	var here := Cathedral.of(self)
	if here != null:
		here.when_unseen(self, Vector3(0, SPRING, 0), func() -> void:
			cleared = true
			_show())


func _show() -> void:
	for number: int in STONES:
		var there := number in set_stones
		_handles[number].enabled = not there
		_handles[number].collision_layer = 0 if there else Interactable.LAYER
		_handles[number].prompt = "Lift the stone" if _stones[number].get_parent() == self else "Fetch the stone back"
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and Hands.of(player).item != null:
		for number: int in STONES:
			if Hands.of(player).item == _stones[number]:
				_handles[number].prompt = "Put the stone back"
	_wedge.enabled = not stands
	_wedge.collision_layer = 0 if stands else Interactable.LAYER
	_shape.disabled = cleared
	if cleared: # Taken apart by somebody and leaned on the wall behind.
		_timber.transform = Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)) * Basis.from_euler(Vector3(0.16, 0, 0)), Vector3(4.42, 0.02, 0.0))
		for i: int in range(1, _timber.get_child_count()): # Without its props
			(_timber.get_child(i) as Node3D).hide()


func capture() -> Dictionary:
	return {"set": set_stones, "stands": stands, "cleared": cleared}


func restore(state: Dictionary) -> void:
	set_stones.clear()
	for number: Variant in state.get("set", []):
		if int(number) in STONES:
			set_stones.append(int(number))
			_stones[int(number)].transform = _in_arch(int(number))
	stands = bool(state.get("stands", false))
	cleared = bool(state.get("cleared", stands))
	_show()
