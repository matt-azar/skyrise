class_name MobyTownRecipe
extends Prop
## The table where the clam chowder is made, by the book: small juicy clams, pounded ship biscuit,
## salted pork cut up into little flakes, butter, and pepper and salt. Any order will do. When all
## are in, the crock goes to the fire.

const CROCK := Vector3(0.02, 0.86, 0.16)
const BLOWS := 3
## What each thing is, where it stands, what to do with it and the book's words for it.
const THINGS: Dictionary[String, Array] = {
	"clams": [Vector3(-0.62, 0.86, 0.1), "Put in the clams", "“It was made of small juicy clams, scarcely bigger than hazel nuts...”"],
	"biscuit": [Vector3(-0.33, 0.86, -0.12), "Pound the ship biscuit", "“...mixed with pounded ship biscuit...”"],
	"pork": [Vector3(0.38, 0.86, -0.08), "Cut up the salted pork", "“...and salted pork cut up into little flakes...”"],
	"butter": [Vector3(0.66, 0.86, 0.13), "Put in the butter", "“...the whole enriched with butter...”"],
	"pepper": [Vector3(0.07, 0.86, -0.22), "Pepper and salt it", "“...and plentifully seasoned with pepper and salt.”"],
}

var added: Dictionary[String, bool] = {}
var made_times := 0

var _handles: Dictionary[String, Interactable] = {}
var _shown: Dictionary[String, MeshInstance3D] = {}
var _in: Dictionary[String, MeshInstance3D] = {}
var _tools: Dictionary[String, Node3D] = {}
var _blows := 0
var _busy := false


func _ready() -> void:
	var clay := "#7a5b43 r0.85"
	var still := BowlingAssembly.new()
	still.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.135, 0.07), Vector2(0.14, 0.14), Vector2(0.15, 0.15), Vector2(0.13, 0.15), Vector2(0.122, 0.07), Vector2(0.08, 0.02), Vector2(0, 0.02)], CROCK, clay, Vector3.ZERO, 22)
	still.lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.125, 0.09), Vector2(0.118, 0.09), Vector2(0.094, 0.012), Vector2(0, 0.012)], THINGS.clams[0], "#6b5138 r0.9", Vector3.ZERO, 18)
	still.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.075, 0.11), Vector2(0.066, 0.11), Vector2(0.05, 0.02), Vector2(0, 0.02)], THINGS.biscuit[0], "#4b4f52 r0.6", Vector3.ZERO, 16)
	still.rounded(Vector3(0.3, 0.022, 0.2), 0.006, (THINGS.pork[0] as Vector3) + Vector3(0, 0.011, 0), "#8a7049 r0.85")
	still.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.015), Vector2(0.086, 0.016), Vector2(0, 0.006)], THINGS.butter[0], "#8f8b7c r0.35", Vector3.ZERO, 18)
	for side: float in [-1.0, 1.0]:
		still.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.026, 0.05), Vector2(0.016, 0.07), Vector2(0.018, 0.085), Vector2(0, 0.09)], (THINGS.pepper[0] as Vector3) + Vector3(side * 0.035, 0, 0), "#7d7f80 r0.45 m0.7", Vector3.ZERO, 12)
	part(still.build(), Vector3.ZERO)
	for id: String in THINGS:
		var at: Vector3 = THINGS[id][0]
		var heap := BowlingAssembly.new()
		var inside := BowlingAssembly.new()
		var dice := RandomNumberGenerator.new()
		dice.seed = id.hash()
		for i: int in 22:
			var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf())
			match id:
				"clams":
					heap.ball(Vector3(0.028, 0.018, 0.024), at + Vector3(way.x * 0.09, 0.055 + (1.0 - way.length()) * 0.035, way.y * 0.09), "#9c9079 r0.5", Vector3(20, i * 50.0, 10), 8)
					inside.ball(Vector3(0.024, 0.014, 0.02), CROCK + Vector3(way.x * 0.1, 0.076, way.y * 0.1), "#cbbd9c r0.4", Vector3.ZERO, 7)
				"biscuit":
					if i < 3:
						heap.rounded(Vector3(0.07, 0.016, 0.07), 0.005, at + Vector3(0, 0.075 + i * 0.02, 0), "#9c7a4b r0.95", Vector3(i * 12.0 - 10.0, i * 33.0, 14))
					inside.ball(Vector3(0.017, 0.012, 0.014), CROCK + Vector3(way.x * 0.105, 0.08, way.y * 0.105), "#a8875a r0.95", Vector3.ZERO, 6)
				"pork":
					if i < 5:
						heap.box(Vector3(0.036, 0.05, 0.11), at + Vector3(-0.08 + i * 0.037, 0.047, 0), "#b98a78 r0.5" if i % 2 else "#d1b9a0 r0.45")
					inside.box(Vector3(0.018, 0.005, 0.011), CROCK + Vector3(way.x * 0.1, 0.086, way.y * 0.1), "#a86a55 r0.5", Vector3(0, i * 40.0, 0))
				"butter":
					if i == 0:
						heap.rounded(Vector3(0.09, 0.045, 0.06), 0.012, at + Vector3(0, 0.028, 0), "#d9b85a r0.4")
						inside.rounded(Vector3(0.05, 0.026, 0.036), 0.009, CROCK + Vector3(0.02, 0.093, 0.01), "#d9b85a r0.4")
				"pepper":
					inside.box(Vector3(0.0035, 0.002, 0.0035), CROCK + Vector3(way.x * 0.1, 0.091, way.y * 0.1), "#17130f r1" if i % 2 else "#e0dccb r1")
		_shown[id] = part(heap.build(), Vector3.ZERO)
		_in[id] = part(inside.build(), Vector3.ZERO)
		_in[id].visibility_range_end = 6.0
		_handles[id] = handle(String(THINGS[id][1]), Vector3(0.25, 0.2, 0.22) if id != "pepper" else Vector3(0.14, 0.13, 0.08), at + Vector3(0, 0.08, 0), func(_player: Player) -> void: use_thing(id))
	var pestle := BowlingAssembly.new()
	pestle.lathe([Vector2(0, 0), Vector2(0.022, 0.006), Vector2(0.024, 0.03), Vector2(0.011, 0.06), Vector2(0.013, 0.17), Vector2(0, 0.18)], Vector3.ZERO, "#4b4f52 r0.6", Vector3.ZERO, 12)
	_tools["biscuit"] = pivot((THINGS.biscuit[0] as Vector3) + Vector3(0.02, 0.05, 0))
	part(pestle.build(), Vector3.ZERO, _tools["biscuit"])
	_tools["biscuit"].rotation.z = -0.35
	var knife := BowlingAssembly.new()
	knife.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0.012), Vector2(0.165, 0.028), Vector2(0, 0.034)]), 0.0025, Vector3.ZERO, "#8c8e8e r0.3 m0.85")
	knife.rounded(Vector3(0.1, 0.026, 0.018), 0.007, Vector3(-0.05, 0.018, 0), "#33241a r0.6")
	_tools["pork"] = pivot((THINGS.pork[0] as Vector3) + Vector3(-0.02, 0.028, 0.08))
	part(knife.build(), Vector3.ZERO, _tools["pork"])
	_tools["pork"].rotation.x = -PI / 2.0
	_show()
	Blocks.light_from_probes(self)


func is_ready() -> bool:
	return added.size() == THINGS.size()


func use_thing(id: String) -> void:
	if _busy or added.has(id):
		return
	match id:
		"biscuit":
			_blows += 1
			sound("moby_town_pestle", THINGS.biscuit[0], -5.0, randf_range(0.94, 1.06))
			var pestle := _tools["biscuit"]
			var high := (THINGS.biscuit[0] as Vector3).y + 0.05
			var blow := create_tween()
			blow.tween_property(pestle, "position:y", high + 0.1, 0.12)
			blow.tween_property(pestle, "position:y", high, 0.07)
			if _blows < BLOWS:
				return
		"pork":
			_busy = true
			var knife := _tools["pork"]
			var from := knife.transform
			for i: int in 4:
				knife.position = (THINGS.pork[0] as Vector3) + Vector3(-0.07 + i * 0.04, 0.1, 0.1)
				knife.rotation = Vector3(0, PI / 2.0, 0)
				sound("moby_town_chop", THINGS.pork[0], -7.0, randf_range(0.95, 1.08))
				var cut := create_tween()
				cut.tween_property(knife, "position:y", 0.9, 0.1)
				await cut.finished
			knife.transform = from
			_busy = false
		"pepper":
			sound("moby_town_shake", THINGS.pepper[0], -6.0)
		_:
			sound("moby_town_tip", THINGS[id][0], -6.0, 1.0 if id == "clams" else 1.3)
	added[id] = true
	_show()
	Captions.say(self, String(THINGS[id][2]))
	if is_ready():
		_finish()


func _finish() -> void:
	_busy = true
	await get_tree().create_timer(3.4, false).timeout
	made_times += 1
	sound("moby_town_tip", CROCK, -4.0, 0.7)
	for pots: Node in get_parent().get_children():
		if pots is MobyTownPots:
			(pots as Prop).sound("moby_town_hiss", MobyTownPots.POTS.clam, -4.0)
	Captions.say(self, "Into the pot with it. The chowder is surpassingly excellent." if made_times == 1 else "Into the pot. There is always room for more.")
	added.clear()
	_blows = 0
	_busy = false
	_show()


func _show() -> void:
	for id: String in THINGS:
		_shown[id].visible = not added.has(id)
		_in[id].visible = added.has(id)
		_handles[id].enabled = not added.has(id)
