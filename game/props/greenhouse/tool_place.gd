class_name GreenhouseToolPlace
extends Prop
## Where a tool lives. It can be taken and brought back, and there is always one
## here on the next visit, so it cannot be lost.

var tool: Held

var _spot: Interactable
var _rest: Node3D
var _id: StringName
var _title := ""


## Puts a tool here. `rest` is how it lies when nobody holds it.
func keep(new_tool: Held, rest: Transform3D, reach: Vector3, middle: Vector3) -> void:
	_id = new_tool.id
	_title = new_tool.title.to_lower()
	_rest = pivot(rest.origin)
	_rest.basis = rest.basis
	_spot = handle("Take the " + _title, reach, middle, _use)
	_lay(new_tool)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, _id):
		var back := hands.give()
		if tool != null:
			tool.queue_free() # A spare. Nobody needs two.
		_lay(back)
		sound("greenhouse_tool", _rest.position, -12.0)
	elif tool != null:
		var taken := tool
		tool = null
		_rest.remove_child(taken)
		hands.take(taken)
		sound("greenhouse_tool", _rest.position, -12.0, 1.15)
	_update()


func _lay(back: Held) -> void:
	tool = back
	if back.get_parent() != null:
		back.get_parent().remove_child(back)
	_rest.add_child(back)
	back.transform = Transform3D.IDENTITY
	_update()


func _update() -> void:
	set_process(tool == null)
	_spot.enabled = tool != null or Hands.has(self, _id)
	_spot.prompt = "Put back the " + _title if Hands.has(self, _id) else "Take the " + _title


## Only runs while the tool is away.
func _process(_delta: float) -> void:
	_update()
