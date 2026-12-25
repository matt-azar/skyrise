class_name LabHangarScale
extends Prop
## The floor scale. It weighs what the crane sets on it, and shows how much of that
## weight the lifting field has taken away. It hardly notices the player.

const HEIGHT := 0.045
const PLATFORM := Rect2(-17.35, -11.35, 1.5, 1.5) # On the plan
const TONS := 2.0

var shown := 0.0

var _needle: Node3D
var _rest := 0.0


func _ready() -> void:
	var face := pivot(Vector3(-0.98, 1.36, 0))
	face.rotation_degrees = Vector3(0, 90, 0)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.27, 0), Vector2(0.27, 0.1), Vector2(0.25, 0.12), Vector2(0.235, 0.12), Vector2(0.235, 0.105), Vector2(0, 0.105)], Vector3(0, 0, -0.105), LabHangarKit.SAND, Vector3(90, 0, 0), 32)
	part(made.build(), Vector3.ZERO, face)
	LabHangarKit.faces(face, [["scale", Vector2(0.33, 0.33), Vector3(0, 0, 0.004)]])
	_needle = LabHangarKit.needle(face, Vector2.ZERO, 0.165, 0.0)
	handle("Tap the dial", Vector3(0.5, 0.5, 0.2), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		sound("plant_gauge_tap", Vector3(-0.9, 1.4, 0), -8.0)
		shown += 0.05, face)
	_point()


func wanted() -> float:
	var crane := LabHangarCrane.on(self)
	var console := LabHangarConsole.on(self)
	var tons := crane.tons_on(PLATFORM) if crane != null else 0.0
	return tons * (1.0 - 0.97 * console.power if console != null else 1.0)


func _process(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0 or not LabHangarKit.is_near(self, 14.0):
		return
	var goal := wanted()
	if goal == 0.0 and _is_stood_on():
		goal = 0.004
	if absf(goal - shown) < 0.0005:
		_rest = 0.25
		return
	shown = lerpf(shown, goal, 1.0 - exp(-3.0 * delta))
	_point()


func _is_stood_on() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := to_local(player.global_position)
	return absf(at.x) < 0.75 and absf(at.z) < 0.75


func _point() -> void:
	LabHangarKit.point(_needle, shown / TONS, 150.0)
