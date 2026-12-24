class_name LullKitchenCrank
extends Prop
## Two things with a handle to turn. The coffee mill fills its drawer with coffee for the
## pot. The meat grinder has nothing in it, and turns anyway.

const TURNS := 4
const GRINDER_LINES: Array[String] = ["Nothing in it but good intentions.", "It squeaks in F. Vane has complained.", "Clamped to the bench since 1928. It isn’t going anywhere."]

@export var grinder := false

var turned := 0

var _crank: Node3D
var _drawer: Node3D
var _heap: MeshInstance3D
var _handle: Interactable
var _busy := false
var _said := 0


func _ready() -> void:
	remember()
	if grinder:
		_crank = pivot(Vector3(0, 0.27, 0.13))
		part(PenthouseLarder.cached("lull_grinder_crank", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.slab(Vector3(0.022, 0.17, 0.012), 0.004, "#a9aaa4 r0.4 m0.85"), Vector3(0, -0.07, 0)], [PenthouseLarder.disc(0.018, 0.025, "#a9aaa4 r0.4 m0.85"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3.ZERO)],
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.015, 0.03), Vector2(0.014, 0.07), Vector2(0, 0.08)], LullKitchenFood.WOOD, 14), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, -0.145, 0.005))]])), Vector3.ZERO, _crank)
		_handle = handle("Turn the grinder", Vector3(0.24, 0.42, 0.34), Vector3(0, 0.23, 0.04), _turn)
	else:
		_crank = pivot(Vector3(0, 0.252, 0))
		part(PenthouseLarder.cached("lull_mill_crank", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.bent([Vector3(0, 0, 0), Vector3(0, 0.012, 0), Vector3(0.06, 0.03, 0), Vector3(0.12, 0.016, 0)], 0.005, "#b8924e r0.32 m0.9", 7), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0, 0), Vector2(0.01, 0.004), Vector2(0.014, 0.022), Vector2(0, 0.036)], "#d9694f r0.4", 14), Vector3(0.12, 0.014, 0)]])), Vector3.ZERO, _crank)
		_handle = handle("Grind the coffee", Vector3(0.28, 0.13, 0.26), Vector3(0, 0.25, 0), _turn)
		_drawer = pivot(Vector3(0, 0.05, 0.0))
		part(PenthouseLarder.cached("lull_mill_drawer", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.slab(Vector3(0.12, 0.05, 0.01), 0.003, "#84532a r0.42"), Vector3(0, 0, 0.09)], [PenthouseLarder.orb(Vector3.ONE * 0.017, "#b8924e r0.32 m0.9", 10), Vector3(0, 0, 0.1)], [Blocks.box_mesh(Vector3(0.11, 0.004, 0.13), "#84532a r0.6"), Vector3(0, -0.022, 0.025)]])), Vector3.ZERO, _drawer)
		_heap = LullKitchenFood.lump(_drawer, "coffee_heap", [[Vector3.ZERO, Vector3(0.1, 0.03, 0.11)]], Vector3(0, -0.01, 0.025), Color("3a2012"), 0.95)
		handle("Take the ground coffee", Vector3(0.15, 0.09, 0.06), Vector3(0, 0.055, 0.1), func(player: Player) -> void:
			if turned < TURNS:
				Captions.say(self, "Not enough for a pot. Keep turning." if turned > 0 else "Empty. The beans are in the hopper.")
				return
			turned = 0
			sound("cupboard_open", _drawer.position, -14.0, 1.6)
			Hands.of(player).take(grounds_held())
			_show())
	Blocks.light_from_probes(self)
	_show()


static func grounds_held() -> Held:
	var held := Held.new(&"lull_grounds", "Fresh ground coffee", Vector3(0.09, 0.05, 0.09))
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_tin_cup", func() -> Mesh: return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.036, 0.04), Vector2(0.038, 0.041), Vector2(0.033, 0.041), Vector2(0.028, 0.003), Vector2(0, 0.003)], "#b9bab4 r0.35 m0.85", 20)), Vector3.ZERO, held)
	LullKitchenFood.lump(held, "coffee_cup", [[Vector3.ZERO, Vector3(0.066, 0.022, 0.066)]], Vector3.UP * 0.033, Color("3a2012"), 0.95)
	held.verb = "Smell it"
	held.on_use = func(player: Player) -> void: Captions.say(player, "That would wake a bass player.")
	return held


func _turn(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("jazz_kitchen_grinder" if grinder else "jazz_kitchen_mill", Vector3(0, 0.25, 0), -8.0, randf_range(0.96, 1.04))
	var round_ := create_tween()
	round_.tween_property(_crank, "rotation:z" if grinder else "rotation:y", -TAU, 1.0).as_relative().set_trans(Tween.TRANS_SINE)
	round_.tween_callback(func() -> void:
		_busy = false
		turned += 1
		if grinder:
			if turned % 3 == 1:
				Captions.say(self, GRINDER_LINES[_said % GRINDER_LINES.size()])
				_said += 1
		elif turned == TURNS:
			Captions.say(self, "That’s a pot’s worth. It’s in the drawer.")
		elif turned > TURNS:
			turned = TURNS
			Captions.say(self, "The drawer is full.")
		_show())


func _show() -> void:
	if _heap != null:
		var share := clampf(float(turned) / TURNS, 0.0, 1.0)
		_heap.visible = turned > 0
		_heap.scale = Vector3(0.6 + 0.4 * share, 0.3 + 0.7 * share, 0.6 + 0.4 * share)
		create_tween().tween_property(_drawer, "position:z", 0.045 if turned >= TURNS else 0.0, 0.2)


func capture() -> Variant:
	return turned


func restore(state: Variant) -> void:
	turned = int(state)
	_show()
