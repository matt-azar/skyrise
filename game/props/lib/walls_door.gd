@tool
class_name LibWallsDoor
extends Door
## Base of the library's hidden doors. Each moves its leaf its own way in `_move`,
## opens at once from inside, and shuts by itself once nobody is near or looking.
## Its origin is the middle of the opening, and +Z is the library's side.

const SHUT_AFTER := 25.0
const NEAR := 3.2

var part := 0.0 ## 0 is shut and 1 is wide open.
var seconds := 2.4

var _unseen := 0.0


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.name = "Moving"
	_hinge.sync_to_physics = false
	add_child(_hinge)
	_build()
	_move(0.0)
	Blocks.light_from_probes(self)
	if Engine.is_editor_hint():
		return
	add_to_group(FloorManager.PERSIST)
	_equip()
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_maybe_shut)
	add_child(clock)
	_show()


## The still and moving parts.
func _build() -> void:
	pass


## The things to use.
func _equip() -> void:
	pass


func _move(_to: float) -> void:
	pass


## What it sounds like as it starts.
func _speak(_opening: bool) -> void:
	Sounds.play(self, "penthouse_library_swing", Vector3(0, 0.8, 0.2), -6.0)


func _add_leaf(kind: String, at := Vector3.ZERO) -> Node3D:
	var leaf := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	leaf.position = at
	_hinge.add_child(leaf)
	return leaf


func _make_handle(words: String, size: Vector3, at: Vector3, parent: Node3D) -> Interactable:
	var made := Interactable.new()
	made.prompt = words
	made.position = at
	parent.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.used.connect(_on_used)
	return made


static func _switch(thing: Interactable, on: bool) -> void:
	if thing != null:
		thing.enabled = on
		thing.collision_layer = Interactable.LAYER if on else 0


func open(_from: Variant = null, instant := false) -> void:
	_swing(true, 1.0, instant)


func close(instant := false) -> void:
	_swing(false, 0.0, instant)


func capture() -> Variant:
	return 1.0 if is_open else 0.0


func restore(state: Variant) -> void:
	_swing(float(state) > 0.5, 1.0 if float(state) > 0.5 else 0.0, true)


func _swing(opening: bool, to: float, instant: bool) -> void:
	var was := is_open
	is_open = opening
	_unseen = 0.0
	_show()
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0 # It passes through the player instead of trapping them.
	if was != opening:
		var library := Lanthorn.of(self)
		if library != null:
			library.tell(&"passage", {"open": opening, "door": String(name)})
	if instant:
		part = to
		_move(to)
		_settle()
		return
	_speak(opening)
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void:
		part = now
		_move(now), part, to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_settle)


func _maybe_shut() -> void:
	if not is_open or (_tween != null and _tween.is_running()):
		return
	var library := Lanthorn.of(self)
	if library == null or LibWallsKit.player_near(self, NEAR) or library.is_any_watched([to_global(Vector3(0, 1.2, 0.2)), to_global(Vector3(0, 1.2, -0.3))]):
		_unseen = 0.0
		return
	_unseen += 1.0
	if _unseen >= SHUT_AFTER:
		close()


func _show() -> void:
	pass
