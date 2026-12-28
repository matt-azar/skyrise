extends Prop
## The coffee fund: a glass dish of quarters.

const MOST := 4

var _left := 9
var _coins: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	for i: int in 9:
		var coin := _quarter(Vector3(sin(i * 2.2) * 0.022 * (1.0 if i < 6 else 0.5), 0.0085 + i * 0.0012, cos(i * 2.2) * 0.022))
		coin.rotation = Vector3(sin(i * 5.0) * 0.16, 0, cos(i * 3.0) * 0.16)
		_coins.append(coin)
	_handle = handle("Take some change", Vector3(0.15, 0.09, 0.15), Vector3(0, 0.03, 0), _take)


## Raised rim and a head in low relief.
func _quarter(at: Vector3) -> MeshInstance3D:
	var coin := lathe([Vector2(0.0, 0.0), Vector2(0.0121, 0.0), Vector2(0.0121, 0.0018), Vector2(0.0108, 0.0018),
		Vector2(0.0102, 0.0012), Vector2(0.0, 0.0012)], at, "#b4b2a8 r0.35 m0.85")
	cylinder(0.0055, 0.0004, Vector3(0.0, 0.0012, 0.0), "#8f8d85 r0.3 m0.9", coin)
	return coin


func _take(_player: Player) -> void:
	var wanted := mini(MOST - Office80Breaks.quarters(), _left)
	if wanted <= 0:
		Captions.say(self, Office80Breaks.purse() if _left > 0 else "The dish is empty.")
		return
	_left -= wanted
	for i: int in _coins.size():
		_coins[i].visible = i < _left
	Office80Breaks.add_quarters(wanted)
	sound("office80_coin_return", Vector3.ZERO, -10.0, 1.1)
	Captions.say(self, Office80Breaks.purse())
