extends TestSuite
## Every scale in the building gives the visitor the same weight, whatever they carry.

const HIGH := 300.0 # A floor of our own, above the building.
const APART := 6.0

## Kind of prop, how it is used, and which way its needle turns: what 0 pounds is in
## degrees, and how many degrees each pound takes.
const DIALS: Array[Array] = [
	["bowling_penny_scale", "Step on the scale", "z", 150.0, -1.0],
	["pier_story_scale", "Step on the scale", "z", 0.0, -360.0 / 200.0],
	["weighing_machine", "Step on the scale", "z", 0.0, -360.0 / 300.0],
	["haunted_nursery_bath_scale", "Step on the scale", "z", 150.0, -1.0],
	["hotel_hall_scale", "Weigh yourself", "z", 139.573, -0.697866],
	["rest_foyer_scale", "Weigh yourself", "z", 135.218, -0.67609],
	["diner_signs_scale", "Weigh yourself", "z", 140.0, -280.0 / 300.0],
	["diner_hop_scale", "Get weighed", "z", 0.0, -360.0 / 300.0],
	["sec_gate_scale", "Step on the scale", "z", 0.0, -360.0 / 240.0],
	["office80_candy_scale", "weigh", "z", 140.0, -280.0 / 300.0],
	["haunted_lab_cold_scale", "", "z", 120.0, -30.0 / 40.0],
	["bathroom_scale", "", "y", 0.0, -360.0 / 320.0],
	["wr_bath_scale", "", "y", 0.0, -360.0 / 300.0],
	["moon_suits_scale", "", "z", 120.0, -240.0 / 300.0],
]
const STAND: Dictionary[String, Vector3] = {"moon_suits_scale": Vector3(0, 0.1, 0.42), "haunted_lab_cold_scale": Vector3(0, 0.12, 0.1), "moon_living_scale": Vector3(0, 0.12, 0.06),
	"museum_scales": Vector3(0, 0.1, 0.52)}
## Scripts that speak of the visitor's weight in their own way, and why that is right.
const APART_FROM: Dictionary[String, String] = {
	"res://game/props/basement/subway/scale.gd": "its floor is changed apart from the rest",
	"res://game/props/secret_lab/life_scale.gd": "its floor is changed apart from the rest",
}

var _made := 0


func test_scales_dials_agree() -> void:
	await _begin()
	for row: Array in DIALS:
		var scale := await _put(row[0])
		_carry()
		var how := String(row[1])
		if how.is_empty():
			game.player.place(scale.to_global(STAND.get(row[0], Vector3(0, 0.08, 0))), 0.0, 0.0)
		elif scale.has_method(how):
			scale.call(how)
		else:
			_find(scale, how).use(game.player)
		var needle := scale.get(&"_needle") as Node3D
		var reads := func() -> float:
			var turn := needle.rotation_degrees.z if row[2] == "z" else needle.rotation_degrees.y
			var pounds := (turn - float(row[3])) / float(row[4])
			var once := absf(360.0 / float(row[4]))
			return fposmod(pounds, once)
		var still := [0.0]
		await wait_until(func() -> bool:
			still[0] = still[0] + get_process_delta_time() if absf(reads.call() - Player.POUNDS) < 1.0 else 0.0
			return still[0] > 0.25, 12.0, "%s to settle on %d pounds" % [row[0], Player.POUNDS])
		await _away(scale)


func test_scales_words_agree() -> void:
	await _begin()
	for kind: String in ["hotel_hall_scale", "rest_foyer_scale", "weighing_machine", "bowling_penny_scale"]: # These print it.
		var scale := await _put(kind)
		var how := "Step on the scale" if kind in ["weighing_machine", "bowling_penny_scale"] else "Weigh yourself"
		_carry()
		_find(scale, how).use(game.player)
		if kind == "weighing_machine":
			await get_tree().create_timer(0.5).timeout
			scale.call(&"print_fortune")
		elif kind == "bowling_penny_scale":
			await wait_until(func() -> bool: return scale.get(&"_card") != null, 12.0, "the card")
			_find(scale, "Take the card").use(game.player)
		await wait_until(func() -> bool:
			var item := Hands.of(game.player).item
			return item != null and item.find_children("*", "Label3D", true, false).any(func(label: Node) -> bool: return (label as Label3D).text.to_upper() == "%d LB" % Player.POUNDS), 6.0, "%s to print the weight" % kind)
		await _away(scale)
	for kind: String in ["diner_signs_scale", "diner_hop_scale", "gym_baths_scale", "gym_ring_scale", "sec_gate_scale", "haunted_nursery_bath_scale", "wr_bath_scale", "bathroom_scale"]: # These say it.
		var scale := await _put(kind)
		_carry()
		if kind.contains("bath") and not kind.contains("baths") and not kind.contains("nursery"):
			game.player.place(scale.to_global(Vector3(0, 0.08, 0)), 0.0, 0.0)
			await get_tree().create_timer(1.0).timeout
			_find(scale, "Read the scale").use(game.player)
		else:
			_find(scale, {"diner_hop_scale": "Get weighed", "diner_signs_scale": "Weigh yourself", "gym_ring_scale": "Weigh yourself"}.get(kind, "Step on the scale")).use(game.player)
		await wait_until(func() -> bool: return Captions.showing(game.player).begins_with("%d pounds" % Player.POUNDS), 8.0, "%s to say the weight" % kind)
		await _away(scale)


func test_scales_beams_agree() -> void:
	await _begin()
	var training := await _put("gym_training_scale")
	_carry()
	_find(training, "Step on the scale").use(game.player)
	training.call(&"_slide", Player.POUNDS / 50, Player.POUNDS % 50)
	await wait_until(func() -> bool: return Captions.showing(game.player) == "Level at %d pounds." % Player.POUNDS, 8.0, "the beam to be level")
	await _away(training)
	var measure := await _put("hospital_consulting_scale") as HospitalConsultingMeasure
	_carry()
	_find(measure, "Step on the scale").use(game.player)
	measure.move_big(Player.POUNDS / 50)
	measure.set_small(Player.POUNDS % 50)
	await wait_until(func() -> bool: return measure.phase == &"weighed", 8.0, "the hospital's beam to be level")
	check(measure.result().ends_with(", %d lb" % Player.POUNDS), "the chart would say " + measure.result())
	await _away(measure)


func test_scales_elsewhere_agree() -> void:
	await _begin()
	var living := await _put("moon_living_scale")
	_carry()
	game.player.place(living.to_global(STAND["moon_living_scale"]), 0.0, 0.0)
	await wait_until(func() -> bool: return absf(float(living.get(&"_shown")) - Player.POUNDS) < 1.0 and absf(float(living.get(&"_speed"))) < 2.0, 8.0, "the dial for the Earth")
	await _away(living)
	var museum := await _put("museum_scales")
	museum.call(&"choose", 0, true)
	museum.call(&"step_on", true)
	await wait_until(func() -> bool: return is_equal_approx(float(museum.call(&"reading")), Player.POUNDS), 8.0, "the museum's scales")
	await _away(museum)
	var golf := await _put("mall_golf_scale")
	golf.set(&"_which", 4)
	_find(golf, "Weigh yourself").use(game.player)
	await wait_until(func() -> bool: return (golf.get(&"_pounds") as Label3D).text == "%d LB" % Player.POUNDS, 5.0, "the weight on the Earth")
	await _away(golf)
	var talking := await _put("mall_plug_scale")
	talking.call(&"step_on")
	await wait_until(func() -> bool: return (talking.get(&"_screen") as Label3D).text == str(Player.POUNDS), 5.0, "the talking scale")
	equal(Building.read_json("res://data/voices/mall_west16.json").lines["scale_1"].text, "One hundred and fifty-two pounds.", "what it says")
	equal(Player.POUNDS, 152, "the weight in the recording")
	await _away(talking)
	var freight := await _put("freight_platform_scale")
	_carry()
	game.player.place(freight.global_position + Vector3.UP * 0.1, 0.0, 0.0)
	await wait_until(func() -> bool: return int(freight.get(&"pounds")) == Player.POUNDS, 5.0, "the freight scale")
	await _away(freight)


## A new scale has to use the shared weight too.
func test_scales_scripts_use_the_shared_weight() -> void:
	var speaks := RegEx.create_from_string("Weigh yourself|Get weighed|Step on the scale|YOUR WEIGHT|[Yy]ou weigh |Stand on it to")
	var found := 0
	for path: String in _scripts("res://game/props"):
		var text := FileAccess.get_file_as_string(path)
		if speaks.search(text) == null or APART_FROM.has(path):
			continue
		found += 1
		check(text.contains("Player.POUNDS"), path + " weighs the visitor without Player.POUNDS")
	check(found >= 17, "only %d scales found" % found)


func _scripts(folder: String) -> Array[String]:
	var all: Array[String] = []
	for name_: String in DirAccess.get_files_at(folder):
		if name_.ends_with(".gd"):
			all.append(folder.path_join(name_))
	for name_: String in DirAccess.get_directories_at(folder):
		all.append_array(_scripts(folder.path_join(name_)))
	return all


func _begin() -> void:
	await start_on(1)
	_made = 0
	var ground := StaticBody3D.new()
	Blocks.add_shape(ground, "Shape", Vector3(400, 1, 20), Vector3(0, HIGH - 0.5, 0))
	game.floors.floor_root.add_child(ground)
	game.player.place(Vector3(-20, HIGH + 0.05, 5), 0.0, 0.0)


func _put(kind: String) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	made.position = Vector3(_made * APART, HIGH, 0)
	_made += 1
	game.floors.floor_root.add_child(made)
	await physics_frames(3)
	return made


## Something heavy in the hands, which no scale counts.
func _carry() -> void:
	var item := Held.new(&"brick", "Brick")
	item.mass = 10.0
	Hands.of(game.player).take(item)


func _away(scale: Node3D) -> void:
	if game.player.station != null:
		game.player.station.leave()
		await get_tree().create_timer(Player.STATION_SECONDS + 0.1).timeout
	Hands.of(game.player).discard()
	Captions.hush(game.player)
	game.player.place(Vector3(-20, HIGH + 0.05, 5), 0.0, 0.0)
	await physics_frames(3)
	scale.queue_free()


func _find(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing called %s" % [prop.name, prompt])
	return null
