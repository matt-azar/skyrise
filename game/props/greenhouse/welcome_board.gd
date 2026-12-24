extends Prop
## The board at the door. One side is for arriving and one is for leaving.


func _ready() -> void:
	var front: Array[Array] = [["THE", 0.05, 1.605, "serif"], ["VERDIGRIS", 0.125, 1.5, "serif_bold"], ["CONSERVATORY", 0.0955, 1.385, "serif_bold"],
			["A garden under glass, five hundred feet up", 0.037, 1.285, "serif"],
			["60    The Crown\n59    The Canopy Walk\n58    The Roots", 0.052, 1.115, "serif"],
			["Open every day.  An attendant will be with you.", 0.034, 0.93, "serif"], ["Please do not water the plants.  It is being seen to.", 0.034, 0.875, "serif"],
			["The Verdigris Botanical Society", 0.03, 0.795, "serif"]]
	var back: Array[Array] = [["MIND THE STEP", 0.09, 1.55, "serif_bold"], ["back into the world", 0.05, 1.455, "serif"],
			["Have you got", 0.044, 1.335, "serif"], ["your coat\nyour keys\nall of your shadow", 0.056, 1.185, "serif_bold"],
			["You have been good company.\nSeveral of them said so.", 0.044, 0.98, "serif"], ["Come back when it has grown.", 0.034, 0.82, "serif"]]
	for side: Array in [[front, 0.0], [back, PI]]:
		var face := pivot(Vector3.ZERO)
		face.rotation.y = side[1]
		for line: Array in side[0]:
			words(line[0], line[1], Vector3(0, line[2], 0.0188), Ironwork.CREAM, line[3], face).shaded = true
		for y: float in [1.325, 0.975] if side[1] == 0.0 else [1.4, 0.88]:
			box(Vector3(0.62, 0.004, 0.001), Vector3(0, y, 0.0182), Ironwork.BRASS, face)
