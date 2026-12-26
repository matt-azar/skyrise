class_name LostSkates
extends Prop
## A pair of roller skates beside a chair. They can be worn anywhere on these two
## storeys, and stand here again once they come off.

var roll: DinerHopRoll

var _pair: Node3D
var _handle: Interactable


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	part(DinerHopSkates.boot(), Vector3(-0.062, 0, 0), _pair)
	part(DinerHopSkates.boot(), Vector3(0.07, 0, 0.035), _pair).rotation.y = -0.22
	Blocks.light_from_probes(_pair)
	_handle = handle("", Vector3(0.28, 0.28, 0.32), Vector3(0, 0.14, 0), _use)
	_show()


func _use(player: Player) -> void:
	if is_instance_valid(roll):
		roll.end()
		return
	if player.seat != null:
		player.stand()
	var feet := Node3D.new()
	for i: int in 2:
		part(DinerHopSkates.boot(), Vector3.ZERO, feet).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roll = DinerHopRoll.begin("skates", player, self, feet)
	roll.ended.connect(_ended)
	sound("diner_hop_laces", Vector3.UP * 0.2, -8.0)
	_show()


func _ended() -> void:
	roll = null
	sound("diner_hop_laces", Vector3.UP * 0.2, -12.0, 0.9)
	_show()


func _show() -> void:
	var worn := is_instance_valid(roll)
	_pair.visible = not worn
	_handle.prompt = "Put back the skates" if worn else "Put on roller skates"


func _exit_tree() -> void:
	if is_instance_valid(roll):
		roll.ended.disconnect(_ended)
		roll.end()
