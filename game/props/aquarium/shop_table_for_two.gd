extends Prop
## A cafe table still set for two. One cup is warm.

var _lit := true
var _flame: MeshInstance3D
var _candle: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var cup := ShopCup.china()
		cup.position = Vector3(side * 0.19, 0.754, side * 0.1)
		cup.rotation.y = 1.1 + side
		add_child(cup)
		part(Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0, 0.0004)]), Blocks.material("#8a4a1c r0.06" if side > 0 else "#3a2418 r0.3"), 20), cup.position + Vector3(0, 0.05 if side > 0 else 0.03, 0))
		handle("Feel the cup", Vector3(0.12, 0.12, 0.12), cup.position + Vector3(0, 0.04, 0), func(_player: Player) -> void:
			Captions.say(self, "Still warm." if side > 0 else "Stone cold. The same tea."))
	var haze := ShopCup.steam(0.07, 0.13)
	haze.position = Vector3(0.19, 0.81, 0.1)
	add_child(haze)
	_flame = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.007), Vector2(0.0035, 0.015), Vector2(0, 0.028)]), Blocks.material("#ffc870 g5"), 10), Vector3(0, 0.854, 0))
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_candle = handle("Blow out the candle", Vector3(0.1, 0.16, 0.1), Vector3(0, 0.82, 0), func(_player: Player) -> void:
		_set_lit(not _lit)
		sound("click" if _lit else "page", Vector3(0, 0.85, 0), -18.0, 1.5))
	var card := ShopMesh.new()
	for side: float in [-1.0, 1.0]:
		card.block(Vector3(0.09, 0.05, 0.0015), Vector3(-0.2, 0.764, 0.16 + side * 0.011), Color("efe8d2"), Vector3(-side * 0.42, 0, 0))
	part(card.commit(ShopMesh.finish(0.8)), Vector3.ZERO)
	var line := words("RESERVED", 0.014, Vector3(-0.2, 0.7645, 0.1722), Color("1c4a4c"), "deco")
	line.rotation.x = -0.42


func _set_lit(now: bool) -> void:
	_lit = now
	_flame.visible = now
	_candle.prompt = "Blow out the candle" if now else "Light the candle"


func _process(_delta: float) -> void:
	if _lit:
		var time := Time.get_ticks_msec() / 1000.0
		_flame.scale = Vector3(1.0 + 0.08 * sin(time * 9.0), 1.0 + 0.1 * sin(time * 7.3) + 0.06 * sin(time * 17.0), 1.0)


func capture() -> Variant:
	return _lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))
