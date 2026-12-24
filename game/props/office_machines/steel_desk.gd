extends DrawerUnit
## The steel desk's own six drawers, which are separate parts of its model.

const MODEL := "MetalOfficeDesk/metal_office_desk_drawer_"
const PARTS: Array[String] = ["04", "03", "06", "01", "02", "05"]


func _drawers() -> Array[Drawer]:
	var made: Array[Drawer] = []
	for i: int in 6:
		var drawer := Drawer.new(Vector3(0.41, 0.16, 0.02), Vector3(-0.718 if i < 3 else 0.718, 0.629 - 0.163 * (i % 3), 0.45),
				["pens", "bulk", "files"][i % 3], floori(i / 3.0))
		drawer.part = NodePath(MODEL + PARTS[i])
		drawer.deep = 0.68
		drawer.travel = 0.42
		made.append(drawer)
	return made


func _find_in(drawer: int) -> String:
	var office := OfficeItems.floor_of(self) == "office"
	var finds: Array = OfficeItems.data().finds["desk" if office else "building"]
	var desk := OfficeItems.number_of(self)
	if office: # The three alike are 0 to 2, and the corner office has the last finds.
		desk = mini(desk, 3)
	var number := desk % 8 * 2 + floori(drawer / 3.0)
	return finds[number % finds.size()] if (number + drawer) % 3 == 0 else ""
