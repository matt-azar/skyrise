extends DrawerUnit
## A cubicle's desk. Each has one find of its own in one of its three drawers.


func _drawers() -> Array[Drawer]:
	var made: Array[Drawer] = [
		Drawer.new(Vector3(0.36, 0.17, 0.014), Vector3(0.6, 0.6, 0.287), "pens"),
		Drawer.new(Vector3(0.36, 0.17, 0.014), Vector3(0.6, 0.424, 0.287), "bulk"),
		Drawer.new(Vector3(0.36, 0.24, 0.014), Vector3(0.6, 0.213, 0.287), "files"),
	]
	for drawer: Drawer in made:
		drawer.deep = 0.5
		drawer.travel = 0.4
	return made


func _find_in(drawer: int) -> String:
	var finds: Array = OfficeItems.data().finds.cubicle
	var number := OfficeItems.number_of(self)
	# Seven shares no factor with the list's length, so it visits every find once.
	return finds[number * 7 % finds.size()] if number % 3 == drawer else ""
