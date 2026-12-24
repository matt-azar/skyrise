class_name DinerHopBell
extends Prop
## The "Order up" lamp by the street door. It lights and rings when a tray somewhere
## holds all that a car asked for, and goes out when the car has it.

const LAMP := Vector3(0, 0, 0.05)

var _on: Node3D
var _space: Label3D
var _bell: Node3D
var _ready_for := ""


func _ready() -> void:
	add_to_group(DinerHopStand.LISTENERS)
	_on = pivot(LAMP)
	rounded(Vector3(0.36, 0.15, 0.012), 0.005, Vector3.ZERO, "#ffb43c r0.4 g2.2", _on)
	words("ORDER UP", 0.075, Vector3(0, 0.022, 0.0075), Color("5a120e"), "sign", _on).shaded = false
	_space = words("", 0.036, Vector3(0, -0.045, 0.0075), Color("5a120e"), "sign", _on)
	_space.shaded = false
	var dark := words("ORDER UP", 0.075, LAMP + Vector3(0, 0.022, 0.0), Color("caa27a"), "sign")
	dark.shaded = true
	_bell = pivot(Vector3(0, -0.19, 0.07))
	var gong := BowlingAssembly.new()
	gong.lathe([Vector2(0.062, 0.0), Vector2(0.065, 0.004), Vector2(0.058, 0.024), Vector2(0.036, 0.04), Vector2(0.012, 0.046), Vector2(0.0, 0.046)], Vector3.ZERO, "chrome", Vector3(90, 0, 0), 24)
	gong.ball(Vector3.ONE * 0.016, Vector3(0, 0, 0.05), "#c4202b r0.3")
	part(gong.build(), Vector3.ZERO, _bell)
	handle("Ring the bell", Vector3(0.18, 0.18, 0.12), Vector3(0, -0.19, 0.08), func(_player: Player) -> void: _ring())
	FloorManager.when_complete(_look)
	_show()


func _ring() -> void:
	sound("diner_hop_bell", Vector3(0, -0.19, 0.07), -3.0)
	var tween := create_tween()
	for i: int in 5:
		tween.tween_property(_bell, "rotation:z", (0.16 - i * 0.03) * (1.0 if i % 2 == 0 else -1.0), 0.05)
	tween.tween_property(_bell, "rotation:z", 0.0, 0.08)


func tray_changed(_stand: DinerHopStand) -> void:
	_look()


func calls_changed() -> void:
	_look.call_deferred()


func _look() -> void:
	var diner := Diner.of(self)
	var found := ""
	if diner != null:
		for order: Dictionary in diner.orders():
			for stand: Node in get_tree().get_nodes_in_group(DinerHopStand.STANDS):
				if String(order.place).begins_with("car:") and (stand as DinerHopStand).holds(order):
					found = String(order.place)
	if not found.is_empty() and found != _ready_for:
		_ring()
	# Once ready it stays lit while the tray is on its way.
	if found.is_empty() and diner != null and not _ready_for.is_empty() and not diner.order_at(_ready_for).is_empty():
		return
	_ready_for = found
	_show()


func _show() -> void:
	_on.visible = not _ready_for.is_empty()
	_space.text = "SPACE " + _ready_for.trim_prefix("car:")
