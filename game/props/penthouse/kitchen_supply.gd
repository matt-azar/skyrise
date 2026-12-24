extends PenthouseKitchenProp
## A few things to take. What has gone is back once the player has been away.

@export var item := "apple"
## Where each one stands, as "x y z turn", parted by "|". Ending a spot with a
## name puts that there instead of `item`.
@export var spots := "0 0 0 0"

var _here: Array[bool] = []


func _ready() -> void:
	for i: int in spots.split("|").size():
		_here.append(false)
	_fill()
	mind_visits()


func _left_alone() -> void:
	_fill()


func _fill() -> void:
	var list := spots.split("|")
	for i: int in list.size():
		if _here[i]:
			continue
		_here[i] = true
		var at := list[i].split(" ")
		var kind := at[4] if at.size() > 4 else item
		PenthouseLarder.offer(self, PenthouseLarder.make(kind), Vector3(at[0].to_float(), at[1].to_float(), at[2].to_float()), self, deg_to_rad(at[3].to_float()),
				func() -> void: _here[i] = false)
