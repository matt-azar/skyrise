class_name DinerDish
extends Held
## One thing from the menu, on its plate or in its glass. F eats it.
##
## `data` is all there is to it, so a dish can be drawn again anywhere:
## {"item": "cheeseburger", "quality": 0.9, "eaten": false, ...} and whatever its
## maker adds, such as the layers of a burger, or a "title" for what is not on the menu. Loose dishes and trays share
## DinerFood, which draws them.

const ID := &"diner_dish"
const BITES := 4


func _init(contents: Dictionary = {}) -> void:
	super(ID, String(contents.get("title", Diner.item(contents.get("item", "")).get("title", "Plate"))), Vector3(0.24, 0.12, 0.24))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.3, -0.48))
	data = contents
	mass = 0.5
	on_use = _bite
	show_it()


func is_drink() -> bool:
	return DinerFood.is_drink(String(data.get("item", "")))


## Draws the dish again after `data` changed.
func show_it() -> void:
	for child: Node in get_children():
		child.free()
	DinerFood.draw(self, data)
	verb = "" if data.get("eaten", false) else "Drink" if is_drink() else "Eat"
	if is_inside_tree():
		Blocks.light_from_probes(self)


func _bite(player: Player) -> void:
	if data.get("eaten", false):
		return
	data["bites"] = int(data.get("bites", 0)) + 1
	Sounds.play(player.camera, "diner_sip" if is_drink() else "diner_bite", Vector3(0, -0.15, -0.3), -10.0)
	if int(data.bites) >= BITES:
		data["eaten"] = true
		var diner := Diner.of(player)
		if diner != null:
			diner.tell(&"eaten", {"item": data.item})
	show_it()
	Hands.of(player).describe()
