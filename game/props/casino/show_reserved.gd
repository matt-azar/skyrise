class_name CasinoShowReserved
extends CasinoShowTable
## The table that is always set for one. Its lamp can be put out, and is on again once
## nobody is looking. Nothing in the game mentions it.

var _wait := 0.0


func _make() -> void:
	super()
	remove_from_group(&"casino_show_tables") # It counts for nobody else.
	on = true
	cylinder(0.12, 0.012, Vector3(0, 0.746, 0.2), "#f4efe2 r0.3")
	lathe([Vector2(0.035, 0.0), Vector2(0.006, 0.01), Vector2(0.006, 0.09), Vector2(0.05, 0.14), Vector2(0.052, 0.17)], Vector3(0.17, 0.74, 0.1), "#dfeaf0 r0.05 a0.35")
	box(Vector3(0.012, 0.004, 0.17), Vector3(0.155, 0.744, 0.22), "chrome")
	box(Vector3(0.012, 0.004, 0.17), Vector3(-0.155, 0.744, 0.22), "chrome")
	part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.1)]), 0.05, Blocks.material("#c8452f r0.8")), Vector3(0, 0.752, 0.2))


func show_lamp(now: bool) -> void:
	super(now)
	set_process(not on)
	_wait = 1.5


func _process(delta: float) -> void:
	_wait -= delta
	var casino := Casino.of(self)
	if _wait <= 0.0 and (casino == null or not casino.is_watched(to_global(lamp_at + Vector3(0, 0.15, 0)))):
		show_lamp(true)


func capture() -> Dictionary:
	return {"on": true}


func restore(_state: Dictionary) -> void:
	show_lamp(true)
