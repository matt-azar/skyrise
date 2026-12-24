extends Prop
## Holds the card room's ledger, open on a slope.


func _ready() -> void:
	var slope := pivot(Vector3(0, 1.075, 0.02))
	slope.rotation.x = 0.38
	slope.add_child(HotelCardLedger.new())
