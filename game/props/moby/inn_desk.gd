extends Prop
## The landlord's desk: the register to read and sign, and the slate over it.

var is_signed := false

var _name: Label3D
var _sign: Interactable
var _slate: Label3D


func _ready() -> void:
	remember()
	add_to_group(MobyInnParts.SLATE)
	var book := pivot(Vector3(-0.06, 1.065, 0.0))
	book.rotation.x = deg_to_rad(10)
	part(HotelParts.shared("moby_inn_register", func() -> Array:
		var parts: Array = [HotelParts.box(0.52, 0.012, 0.35, 0, 0, 0, "#3a2119 r0.7")]
		for side: float in [-1.0, 1.0]:
			parts.append(HotelParts.box(0.245, 0.018, 0.325, side * 0.124, 0.01, 0, "#d9cdae r0.95", 0.006))
			for i: int in 9:
				parts.append(HotelParts.box(0.21, 0.0006, 0.0012, side * 0.124, 0.0283, -0.12 + i * 0.03, "#8a7d66 r1"))
		return parts), Vector3.ZERO, book)
	var column := words("J. Bulkington, Va.\nCrew of the Grampus (7)\nMr. Coffin's cousin, again\nA harpooneer. His mark ∞\nIvy L., one night. Paid in\n   buttons. Took no room.", 0.0135, Vector3(-0.225, 0.0292, -0.128), Color("35291d"), "hand", book)
	column.rotation.x = -PI / 2.0
	column.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_name = words("", 0.017, Vector3(0.03, 0.0292, -0.128), Color("1d2a44"), "hand", book)
	_name.rotation.x = -PI / 2.0
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	handle("Read the register", Vector3(0.26, 0.1, 0.36), Vector3(-0.19, 1.11, 0.0), func(player: Player) -> void: HotelParts.read(self, player, "moby_inn/register", Vector3(-0.19, 1.14, 0)))
	_sign = handle("Sign for a bed", Vector3(0.26, 0.1, 0.36), Vector3(0.07, 1.11, 0.0), _on_sign)
	# The slate
	part(HotelParts.shared("moby_inn_slate", func() -> Array:
		return [HotelParts.box(0.62, 0.52, 0.02, 0, 0, 0, "#25282a r0.8"), HotelParts.box(0.70, 0.045, 0.034, 0, -0.04, 0.004, "#5a3a20 r0.7"), HotelParts.box(0.70, 0.045, 0.034, 0, 0.515, 0.004, "#5a3a20 r0.7"), HotelParts.box(0.045, 0.60, 0.034, -0.33, -0.04, 0.004, "#5a3a20 r0.7"), HotelParts.box(0.045, 0.60, 0.034, 0.33, -0.04, 0.004, "#5a3a20 r0.7")]), Vector3(0, 1.45, -0.262))
	_slate = words("", 0.040, Vector3(0, 1.71, -0.249), Color("d8dad2"), "hand")
	handle("Read the slate", Vector3(0.7, 0.6, 0.06), Vector3(0, 1.71, -0.24), func(_player: Player) -> void:
		var owed := MobyInnParts.tally(self, "pence")
		Captions.say(self, "Nothing against you yet." if owed == 0 else "You owe %s. He'll take it out of your three hundredth lay." % money(owed)))
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(refresh)
	refresh()


func capture() -> Variant:
	return is_signed


func restore(state: Variant) -> void:
	is_signed = bool(state)
	refresh()


## Writes the slate again.
func refresh() -> void:
	var owed := 0
	var ship := Pequod.of(self)
	if ship != null:
		owed = int(ship.memory.get("inn_pence", 0))
	_slate.text = "ON THE SLATE\nThe Grampus   £4 11s\nBulkington   nothing\nThe one in the green coat   2s 6d\nYou   %s" % (money(owed) if owed > 0 else "–")
	_name.text = "You.\nHalf a bed." if is_signed else ""
	_sign.prompt = "Look at your name" if is_signed else "Sign for a bed"


func _on_sign(_player: Player) -> void:
	if is_signed:
		Captions.say(self, "Your name, and the ink not dry. It dries slowly here.")
		return
	is_signed = true
	refresh()
	sound("moby_inn_scrape", Vector3(0, 1.1, 0), -16.0, 2.0)
	Captions.say(self, "“I s’pose you are goin’ a-whalin’, so you’d better get used to that sort of thing.” Up the stairs, along to the front, last door.")


static func money(pence: int) -> String:
	var shillings := pence / 12
	return ("%ds " % shillings if shillings > 0 else "") + ("%dd" % (pence % 12) if pence % 12 > 0 or shillings == 0 else "")
