extends PenthouseKitchenProp
## One place at the table. A.'s wine can be drunk. The wine
## at the other place goes down very slightly between visits.

@export var guest := "A."

## How often the player has come back, which sets how much wine is left.
var visits := 0

var _glass: Held


func _ready() -> void:
	var card := pivot(Vector3(0, 0.026, -0.27))
	show_mesh(PenthouseLarder.cached("tent card", func() -> Mesh: return PenthouseLarder.gather([
		[Blocks.box_mesh(Vector3(0.09, 0.05, 0.0012), "#efe6cc r0.9"), PenthouseLarder.tilted(Vector3(-0.35, 0, 0), Vector3(0, 0, 0.0085))],
		[Blocks.box_mesh(Vector3(0.09, 0.05, 0.0012), "#efe6cc r0.9"), PenthouseLarder.tilted(Vector3(0.35, 0, 0), Vector3(0, 0, -0.0085))],
		[Blocks.box_mesh(Vector3(0.08, 0.0015, 0.0014), "pent_brass"), PenthouseLarder.tilted(Vector3(-0.35, 0, 0), Vector3(0, -0.018, 0.0155))]])), Vector3.ZERO, card)
	var front := words(guest, 0.034, Vector3(0, 0.001, 0.0095), Color("25356b"), "script", card)
	front.rotation.x = -0.35
	front.pixel_size = 0.00045
	_glass = PenthouseLarder.glass()
	add_child(_glass)
	_glass.position = Vector3(0.17, 0, -0.2)
	if guest != "Ivy":
		PenthouseLarder.pour(_glass, "wine", 0.6)
		remove_child(_glass)
		PenthouseLarder.offer(self, _glass, Vector3(0.17, 0, -0.2), self)
		return
	remember()
	handle("Look at the glass", Vector3(0.1, 0.2, 0.1), Vector3(0.17, 0.1, -0.2), func(_player: Player) -> void:
		Captions.say(self, "A glass of red wine."))
	_show()
	mind_visits()


func capture() -> Variant:
	return visits


func restore(state: Variant) -> void:
	visits = int(state) + 1 # Coming back to the floor counts too.
	_show()


func _left_alone() -> void:
	visits += 1
	_show()


func _show() -> void:
	PenthouseLarder.pour(_glass, "wine", maxf(0.9 - 0.04 * visits, 0.3))
