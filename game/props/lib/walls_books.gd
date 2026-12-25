class_name LibWallsBooks
extends Prop
## Augusta's own low bookcase. Nothing in it has a name on its back.


func _ready() -> void:
	var rows: Array = []
	for y: float in [0.1, 0.5]:
		rows.append_array([[y, -0.715, -0.05, 0.11, 0.3, 0.2], [y, 0.02, 0.62, 0.11, 0.3, 0.2]])
	LibWallsKit.fill(self, rows, 58 + int(absf(position.z) * 10.0), ["22355c", "2b4270", "5c7f73", "6b3a25", "a08a62", "7a5a3a"])
