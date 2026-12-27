class_name CathedralTranseptScope
extends Prop
## A brass telescope on the bridge, for looking at the seven carved bosses in the vault.

const EYES := Vector3(0, 1.5, 0.1)
const ZOOMS: Array[float] = [34.0, 14.0, 7.0]
const NEAR := 3.2 ## How close to the middle of the view a boss has to be, in degrees.
const BOSSES := 7
const HEIGHT := 8.45 ## Of the bosses, over the bridge.

## z of the first boss and how far apart they are, on the floor's plan. They hang over x = 12.4.
@export var first := -1.07
@export var apart := -1.99
@export var over := 12.4

var seen: Array = []

var _station: PropStation
var _head: Node3D
var _aim := Vector2(0, 22)
var _zoom := 0
var _mask: CanvasLayer
var _last := -1


func _ready() -> void:
	remember()
	_head = pivot(Vector3(0, 1.4, 0))
	var barrel := pivot(Vector3.ZERO, _head)
	barrel.rotation.x = -PI / 2.0 # Its length along -Z, away from the eye.
	lathe([Vector2(0, -0.26), Vector2(0.018, -0.26), Vector2(0.021, -0.23), Vector2(0.016, -0.22), Vector2(0.016, -0.1), Vector2(0.026, -0.095), Vector2(0.026, 0.1), Vector2(0.034, 0.105), Vector2(0.034, 0.34), Vector2(0.04, 0.35), Vector2(0.04, 0.4), Vector2(0.035, 0.4), Vector2(0.034, 0.37), Vector2(0, 0.37)], Vector3.ZERO, CathedralTransept.BRASS, barrel)
	lathe([Vector2(0.0345, 0.14), Vector2(0.037, 0.142), Vector2(0.037, 0.3), Vector2(0.0345, 0.302)], Vector3.ZERO, "cathedral_transept_blue", barrel)
	_station = station("Look at the roof bosses", "Move the mouse, or [WASD]  Turn      [Space]  Closer, wider      [Esc]  Step away", Vector3(0.3, 0.4, 0.5), Vector3(0, 1.42, 0.05), EYES, EYES + Vector3.FORWARD)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % ZOOMS.size()
			sound("cathedral_transept_turn", EYES, -18.0, 1.8)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	turn(Vector2.ZERO)
	set_process(false)


## Where a boss hangs, from the telescope's foot.
func place(which: int) -> Vector3:
	var floors := FloorManager.containing(self)
	var root := floors.floor_root if floors != null else get_parent() as Node3D
	var ground := root.to_local(global_position).y
	return to_local(root.to_global(Vector3(over, ground + HEIGHT, first + apart * which)))


## How far left and up, in degrees, the telescope has to turn to see a boss.
func toward(which: int) -> Vector2:
	var way := place(which) - EYES
	return Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))


func _begin() -> void:
	_mask = CanvasLayer.new()
	_mask.layer = -1
	add_child(_mask)
	var ring := ColorRect.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/cathedral/transept_eyepiece.gdshader") as Shader
	ring.material = look
	_mask.add_child(ring)
	_mask.hide()
	_station.field_of_view = ZOOMS[_zoom]
	_last = -1
	set_process(true)
	turn(Vector2.ZERO)
	await get_tree().create_timer(0.4, false).timeout
	if _station.in_use() and _mask != null:
		_mask.show()


func _end() -> void:
	if _mask != null:
		_mask.queue_free()
		_mask = null
	set_process(false)
	_head.show()


func _process(delta: float) -> void:
	_station.field_of_view = lerpf(_station.field_of_view, ZOOMS[_zoom], 1.0 - exp(-9.0 * delta))
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		turn(Vector2(-stick.x, -stick.y) * delta * _station.field_of_view)
	if _zoom == 0:
		return
	for i: int in BOSSES:
		var goal := toward(i)
		var off := Vector2(angle_difference(deg_to_rad(_aim.x), deg_to_rad(goal.x)) * cos(deg_to_rad(goal.y)), deg_to_rad(goal.y - _aim.y))
		if rad_to_deg(off.length()) < NEAR and _last != i:
			_find(i)


func _find(boss: int) -> void:
	_last = boss
	var words: String = (CathedralTransept.data().bosses as Array)[boss]
	if not boss in seen:
		seen.append(boss)
		if seen.size() == BOSSES:
			words += " You have found all seven."
			fact("cathedral_bosses")
	Captions.say(self, words, 5.0)


func turn(by: Vector2) -> void:
	_aim = Vector2(wrapf(_aim.x + by.x, -180.0, 180.0), clampf(_aim.y + by.y, -35.0, 86.0))
	_head.rotation = Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)
	if _station.in_use():
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)), EYES))
		_head.hide()
	else:
		_head.show()


func capture() -> Dictionary:
	return {"seen": seen}


func restore(state: Dictionary) -> void:
	seen = (state.get("seen", []) as Array).filter(func(one: Variant) -> bool: return one is float or one is int).map(func(one: Variant) -> int: return int(one))
