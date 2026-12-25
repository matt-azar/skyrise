class_name DinerHopTub
extends Prop
## The wash-up tub. Trays and plates that are done with go in here, and are gone the
## next time nobody looks. The clean trays turn up in the rack.

const MOST := 7

var plates := 0

var _handle: Interactable
var _shown: Array[MeshInstance3D] = []
var _taking := false


func _ready() -> void:
	remember()
	for i: int in MOST:
		var one := BowlingAssembly.new()
		one.lathe([Vector2(0.05, 0), Vector2(0.09, 0.004), Vector2(0.1, 0.012), Vector2(0.097, 0.013), Vector2(0.06, 0.007), Vector2(0, 0.006)], Vector3.ZERO, "#f4f1e8 r0.25", Vector3.ZERO, 20)
		var node := part(one.build(), Vector3(-0.12 + 0.045 * i, 0.72, 0.02 * sin(i * 2.0)))
		node.rotation = Vector3(0.1 * sin(i * 1.3), 0, -1.15)
		_shown.append(node)
	_handle = handle("", Vector3(0.56, 0.3, 0.42), Vector3(0, 0.82, 0), _use)
	DinerHopNear.watch(self, 3.0, _describe)
	_show()


func _describe(player: Player) -> void:
	var held := Hands.of(player).item
	var tray := held as DinerTray
	var word := ""
	if tray != null:
		var left := tray.dishes().any(func(dish: Dictionary) -> bool: return not dish.get("eaten", false))
		word = "Scrape the plates and wash up" if left else "Put the tray in to wash"
	elif held is DinerDish:
		word = "Put it in to wash"
	DinerHopStand.enable(_handle, word)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var tray := hands.item as DinerTray
	if tray != null:
		plates += tray.dishes().size()
		DinerHop.add(self, "washed")
		get_tree().call_group(&"diner_hop_racks", &"add_clean")
	elif hands.item is DinerDish:
		plates += 1
	else:
		return
	hands.discard()
	plates = mini(plates, MOST)
	sound("diner_hop_wash", Vector3(0, 0.75, 0), -5.0)
	_describe(player)
	_show()
	if plates > 0 and not _taking:
		_taking = true
		Diner.when_unseen(self, Vector3(0, 0.8, 0), func() -> void:
			_taking = false
			plates = 0
			_show())


func _show() -> void:
	for i: int in MOST:
		_shown[i].visible = i < plates


func capture() -> Variant:
	return 0 # Whoever does the dishes has done them.


func restore(_state: Variant) -> void:
	plates = 0
	_show()
