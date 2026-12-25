extends Prop
## Three shovels on the wall. Take one, or hang one up.

const HOOKS := 3

var _here: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	box(Vector3(1.2, 0.1, 0.04), Vector3(0, 1.55, 0.02), PlantKit.GREEN)
	for i: int in HOOKS:
		var shovel := (load(PlantShovel.MODEL) as PackedScene).instantiate() as Node3D
		shovel.position = Vector3((i - 1) * 0.4, 0.98, 0.1)
		shovel.rotation = Vector3(PI / 2.0, 0, 0)
		add_child(shovel)
		_here.append(shovel)
	_handle = handle("Take a shovel", Vector3(1.2, 1.3, 0.2), Vector3(0, 1.0, 0.1), _on_used)


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item is PlantShovel:
		hands.discard()
	else:
		hands.take(PlantShovel.new())
	sound("plant_vise", Vector3(0, 1.4, 0), -12.0, 1.4)
	_show()


func _show() -> void:
	var mine := Hands.has(self, PlantShovel.ID)
	_here[1].visible = not mine
	_handle.prompt = "Hang up the shovel" if mine else "Take a shovel"


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 40 == 0 and PlantKit.is_near(self, 12.0):
		_show()
