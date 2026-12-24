extends DrawerUnit
## A four-drawer steel cabinet. Every other drawer has a file worth reading.


func _drawers() -> Array[Drawer]:
	var made: Array[Drawer] = []
	for i: int in 4:
		made.append(Drawer.new(Vector3(0.86, 0.295, 0.016), Vector3(0, 1.1275 - 0.31 * i, 0.22), "files"))
	return made


func _find_in(drawer: int) -> String:
	var finds: Array = OfficeItems.data().finds["cabinet" if OfficeItems.floor_of(self) == "office" else "locker"]
	var number := OfficeItems.number_of(self) * 4 + drawer
	return finds[floori(number / 2.0) % finds.size()] if number % 2 == 0 else ""
