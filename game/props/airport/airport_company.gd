class_name AirportCompany
extends Prop
## Somebody waits here too. After the player gets up from one of this floor's seats
## and looks away, a cup of coffee is on the seat beside it, still hot.

var _last: Seat
var _cup: Interactable
var _model: Node3D
var _wait := 0.0


func _ready() -> void:
	_model = pivot(Vector3.ZERO)
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.036, 0.092), Vector2(0.033, 0.092), Vector2(0.032, 0.08), Vector2(0, 0.08)], Vector3.ZERO, "#e9e4d4 r0.7", _model)
	cylinder(0.0315, 0.002, Vector3(0, 0.081, 0), "#2a170d r0.2", _model)
	var steam := part(QuadMesh.new(), Vector3(0, 0.26, 0), _model)
	(steam.mesh as QuadMesh).size = Vector2(0.14, 0.36)
	var wisp := ShaderMaterial.new()
	wisp.shader = load("res://game/props/airport/wisp.gdshader") as Shader
	steam.material_override = wisp
	_cup = handle("Take the coffee", Vector3(0.12, 0.16, 0.12), Vector3(0, 0.06, 0), func(player: Player) -> void:
		_model.hide()
		_cup.enabled = false
		Hands.of(player).take(AirportGoods.make("warm")), _model)
	_model.hide()
	_cup.enabled = false


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	if player.seat != null:
		if player.seat != _last and player.seat.get_parent().name.begins_with("Seats"):
			_last = player.seat
			_wait = 6.0
		return
	if _last == null:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var beside := _beside(_last)
	if beside == null or player.global_position.distance_to(beside.global_position) < 3.0:
		return
	if AirportKit.watched(self, beside.global_position) or (_model.visible and AirportKit.watched(self, _model.global_position)):
		return
	_model.global_position = beside.global_position + Vector3(0, 0.005, 0)
	_model.show()
	_cup.enabled = true
	_last = null


func _beside(seat: Seat) -> Seat:
	var best: Seat
	for other: Node in seat.get_parent().get_children():
		if other is Seat and other != seat and (best == null
				or (other as Seat).position.distance_to(seat.position) < best.position.distance_to(seat.position)):
			best = other as Seat
	return best
