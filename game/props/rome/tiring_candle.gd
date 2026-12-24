extends RomeFlame
## A candle in a brass pan, for a table.


func _init() -> void:
	at = Vector3(0, 0.126, 0)
	height = 0.05
	energy = 0.0


func _ready() -> void:
	part(RomeTiringTabletop.item("candle"), Vector3.ZERO)
	super()
