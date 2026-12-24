class_name CasinoSlotsBoard
extends Prop
## The board on the wall that counts the hall's jackpots, and says who paid the last one.
## Its frame is boxes in tools/floors/casino_slots.py.

const OPENING := 1961 ## The house's own count, before the player came.

var count := OPENING
var last := "Prickly Pete"
var chips := 40

var _count: Label3D
var _last: Label3D


func _ready() -> void:
	words("JACKPOTS PAID TONIGHT", 0.13, Vector3(0, 0.86, 0.066), Color("ffe2a4"), "sign")
	_count = words("", 0.34, Vector3(0, 0.56, 0.066), Color(2.0, 1.1, 0.5), "sign")
	words("LAST ONE", 0.07, Vector3(0, 0.31, 0.066), Color("8fe0da"), "sign")
	_last = words("", 0.12, Vector3(0, 0.17, 0.066), Color("ffe2a4"), "sign")
	CasinoBulbs.along(self, PackedVector3Array([Vector3(-0.96, 0.98, 0.06), Vector3(0.96, 0.98, 0.06), Vector3(0.96, 0.05, 0.06), Vector3(-0.96, 0.05, 0.06)]), 0.1, CasinoBulbs.AMBER, 2.0, 0.015, true)
	remember()
	_show()
	FloorManager.when_complete(func() -> void:
		var casino := Casino.of(self)
		if casino != null:
			casino.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"slots_jackpot":
					count += 1
					last = String(about.name)
					chips = int(about.chips)
					_show()))


func _show() -> void:
	_count.text = "%05d" % count
	_last.text = "%s, %d chips" % [last, chips]
	var wide := _last.get_aabb().size.x
	_last.pixel_size = 0.12 / 64.0 * minf(1.0, 1.7 / maxf(wide / (_last.pixel_size / (0.12 / 64.0)), 0.01))


func capture() -> Dictionary:
	return {"count": count, "last": last, "chips": chips}


func restore(state: Dictionary) -> void:
	count = int(state.get("count", count))
	last = String(state.get("last", last))
	chips = int(state.get("chips", chips))
	_show()
