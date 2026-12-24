extends Prop
## A cot or examination couch. The still parts are the prop's boxes, head at -Z.

@export var high := 0.55
@export var long := 1.9
@export var wide := 0.7
@export var says := ""


func _ready() -> void:
	var bunk := VaultBunk.new()
	bunk.position = Vector3(0, high, -long / 2.0 + 0.25)
	bunk.size = Vector3(wide, 0.4, long)
	bunk.says = says
	add_child(bunk)
	(bunk.get_child(0) as CollisionShape3D).position = Vector3(0, 0, long / 2.0 - 0.25)
