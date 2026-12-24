extends Prop
## A transistor radio on a crate, facing +Z. It gets what the cars get.

var _set: GarageRadio


func _ready() -> void:
	rounded(Vector3(0.2, 0.12, 0.05), 0.012, Vector3(0, 0.06, 0), "#b3482a r0.45")
	box(Vector3(0.1, 0.09, 0.004), Vector3(-0.04, 0.06, 0.026), "#c9ccd0 r0.4 m0.8")
	cylinder(0.018, 0.012, Vector3(0.06, 0.04, 0.028), "chrome").rotation.x = PI / 2.0
	tube([Vector3(0.09, 0.12, 0), Vector3(0.16, 0.42, -0.02)], 0.002, "chrome")
	_set = GarageRadio.new()
	_set.position = Vector3(0.06, 0.085, 0.034)
	add_child(_set)
	handle("Radio", Vector3(0.22, 0.14, 0.1), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("garage_click", Vector3.ZERO, -10.0, 1.3)
		if not _set.on:
			_set.toggle()
		elif _set.station == GarageRadio.STATIONS.size() - 1:
			_set.station = 0
			_set.toggle()
		else:
			_set.tune())
	Blocks.light_from_probes(self)
	remember()


func capture() -> Variant:
	return [_set.on, _set.station]


func restore(state: Variant) -> void:
	_set.station = int(state[1])
	_set.switch(state[0])
