class_name GreenhousePlot
extends Node3D
## One pot or tray that something can grow in. A bed (bench or rack) makes it,
## tells it the time and keeps its state.
##
## A plant needs water to grow. Dry plants droop and wait. They never die, and
## they never grow while somebody is watching.

const FULL := 1.5
const POUR := 0.75
## Growth each stage takes, from seed to flower. One visit is worth 1.
const NEEDS: Array[float] = [1.0, 1.0, 1.0, 1.0, 3.0]
const DRY_SOIL := "#3b2a1f r0.98"
const DAMP_SOIL := "#1f140e r0.75"
const RICH_SOIL := "#17100d r0.85"

var soil := false
var rich := false
var kind := ""
var stage := 0
## Progress through this stage, from 0 to 1.
var grown := 0.0
## The lamp each finished stage grew under.
var lights: Array[String] = []
var water := 0.0

var spot: Interactable

var _bed: GreenhouseBed
var _seen := 0.0
var _variety := 0
var _earth: MeshInstance3D
var _plant: MeshInstance3D
var _tag: Node3D
var _tag_words: Label3D


func _init(bed: GreenhouseBed, earth: Mesh, variety: int, reach: Vector3) -> void:
	_bed = bed
	_variety = variety
	_earth = bed.part(earth, Vector3.ZERO, self)
	_plant = bed.part(null, Vector3.ZERO, self)
	_plant.rotation.y = variety * 1.3
	_tag = bed.pivot(Vector3(reach.x * 0.32, 0.012, reach.z * 0.36) if reach.x > 0.25 else Vector3(0.03, 0.008, 0.045), self)
	_tag.rotation = Vector3(-0.35, -0.12, 0.05)
	bed.box(Vector3(0.05, 0.022, 0.0016), Vector3(0, 0.03, 0), "#ece6d2 r0.7", _tag)
	bed.box(Vector3(0.007, 0.036, 0.0014), Vector3(0, 0.008, 0), "#ece6d2 r0.7", _tag)
	_tag_words = bed.words("", 0.0088, Vector3(0, 0.03, 0.0012), Color("2a2a34"), "hand", _tag)
	_tag_words.width = 0.048 / _tag_words.pixel_size
	_tag_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag_words.line_spacing = -18.0
	_tag_words.shaded = true
	_tag_words.visibility_range_end = 4.0
	spot = bed.handle("", reach, Vector3(0, reach.y / 2.0 - 0.06, 0), use, self)
	spot.set_meta(GreenhouseCan.THIRSTY, func(_player: Player) -> void: soak())
	spot.add_to_group(&"greenhouse_thirsty")


## Call once the bed is in the tree.
func begin(clock: float) -> void:
	_seen = clock
	show_state()


func form() -> String:
	if lights.is_empty():
		return _bed.light()
	var best := lights[-1]
	for light: String in lights:
		if lights.count(light) > lights.count(best):
			best = light
	return best


func is_dry() -> bool:
	return water <= 0.001


## Lets the time since the last call pass.
func catch_up(clock: float) -> void:
	var passed := maxf(clock - _seen, 0.0)
	_seen = clock
	var wet := minf(passed, water)
	var was_dry := is_dry()
	water -= wet
	var before := stage
	if kind != "":
		var growth := wet * (1.5 if rich else 1.0)
		while growth > 0.0 and stage < GreenhouseBotany.SEED_HEAD:
			grown += growth / NEEDS[stage]
			growth = 0.0
			if grown > 0.999:
				growth = maxf(grown - 1.0, 0.0) * NEEDS[stage]
				grown = 0.0
				lights.append(_bed.light())
				stage += 1
				if stage == GreenhouseBotany.FLOWERING:
					GreenhouseLedger.record(_bed, kind, form())
	if stage != before or is_dry() != was_dry:
		show_state()


func soak() -> void:
	if not soil:
		Captions.say(_bed, "The water runs straight out of the bottom.")
		return
	if is_dry() and kind != "":
		var garden := Garden.of(_bed)
		garden.put(&"watered", int(garden.value(&"watered", 0)) + 1)
	water = minf(water + POUR, FULL)
	show_state()


func use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	var id := String(held.id) if held != null else ""
	if id == "greenhouse_can" and soil:
		GreenhouseCan.pour(player, held, spot)
	elif id == "greenhouse_scoop" and int(held.data.soil) > 0 and (not soil or bool(held.data.rich) and not rich):
		rich = bool(held.data.rich)
		soil = true
		GreenhouseScoop.spend(held)
		_did("greenhouse_soil")
	elif not soil:
		if _bed.has_heap():
			soil = true
			_did("greenhouse_soil")
		else:
			Captions.say(_bed, "Empty. It needs a scoop of soil.")
	elif kind == "":
		if id.begins_with("greenhouse_seed:"):
			_sow(id.get_slice(":", 1))
			held.data["seeds"] = int(held.data.get("seeds", 1)) - 1
			if int(held.data.seeds) <= 0:
				hands.discard()
				Captions.say(_bed, "That was the last of the packet.")
			_did("greenhouse_sow")
		elif id.begins_with("greenhouse_plant:"):
			_settle(held.data)
			hands.discard()
			_did("greenhouse_soil")
		else:
			Captions.say(_bed, "Good dark soil, waiting for a seed.")
	elif id == "greenhouse_scoop" and int(held.data.soil) == 0:
		var dug := _dug()
		_clear()
		_did("greenhouse_soil")
		hands.take(dug) # The scoop goes down beside the pot.
	elif id == "greenhouse_snips" and stage >= GreenhouseBotany.FLOWERING:
		_cut(player, held)
	elif stage == GreenhouseBotany.SEED_HEAD:
		var seeds := GreenhouseBotany.packet(kind)
		Captions.say(_bed, "A pinch of seeds. The rest of the plant comes away like paper.")
		_clear()
		_did("greenhouse_leaves")
		hands.take(seeds)
	elif id == "greenhouse_snips":
		Captions.say(_bed, "Nothing to cut yet.")
	elif stage < GreenhouseBotany.BUDDING:
		Captions.say(_bed, ["The soil has closed over it.", "It was not there a moment ago.", "Growing well."][stage] if not is_dry() else "It wants water.")
	else:
		Captions.say(_bed, GreenhouseBotany.KINDS[kind].note if form() != "off" else "It grew in the dark, just as fast. You can see your hand through it.")
	refresh(Hands.of(player).item)


## Puts what can be done here into words.
func refresh(held: Held) -> void:
	var id := String(held.id) if held != null else ""
	var full := id == "greenhouse_scoop" and int(held.data.soil) > 0
	var words := _state()
	if not soil:
		words = "Fill with soil" if full or _bed.has_heap() else "Empty tray. It needs soil."
	elif id == "greenhouse_can":
		words = "Water the " + (GreenhouseBotany.title(kind).to_lower() if kind != "" else "soil") + (". Dry." if is_dry() else ". Damp.")
	elif full and bool(held.data.rich) and not rich:
		words = "Work in the compost"
	elif kind == "":
		if id.begins_with("greenhouse_seed:"):
			words = "Plant the " + held.title.to_lower()
		elif id.begins_with("greenhouse_plant:"):
			words = "Plant the " + held.title.to_lower()
	elif id == "greenhouse_scoop" and not full:
		words = "Dig up the " + GreenhouseBotany.title(kind).to_lower()
	elif stage == GreenhouseBotany.FLOWERING and id == "greenhouse_snips":
		words = "Cut the " + GreenhouseBotany.title(kind).to_lower()
	elif stage == GreenhouseBotany.SEED_HEAD:
		words = "Cut back the " + GreenhouseBotany.title(kind).to_lower() if id == "greenhouse_snips" else "Gather the seeds. " + _state()
	spot.prompt = words


## The unnamed plant turns to face whoever is not looking at it.
func turn_to(point: Vector3) -> void:
	if kind != "nameless" or stage < GreenhouseBotany.FLOWERING:
		return
	var way := to_local(point)
	_plant.rotation.y = atan2(way.x, way.z)


func capture() -> Dictionary:
	return {"soil": soil, "rich": rich, "kind": kind, "stage": stage, "grown": grown, "lights": lights.duplicate(), "water": water, "seen": _seen}


func restore(state: Dictionary) -> void:
	soil = bool(state.get("soil", false))
	rich = bool(state.get("rich", false))
	_seen = float(state.get("seen", _seen))
	water = float(state.get("water", 0.0))
	_settle(state)


func show_state() -> void:
	_earth.visible = soil
	_earth.material_override = Blocks.material(DRY_SOIL if is_dry() else (RICH_SOIL if rich else DAMP_SOIL))
	_plant.visible = kind != ""
	_tag.visible = kind != ""
	if kind != "":
		_plant.mesh = GreenhouseBotany.plant(kind, stage, form(), _variety, is_dry() and stage > GreenhouseBotany.SEED)
		_tag_words.text = GreenhouseBotany.title(kind) if kind != "nameless" else ""


func _state() -> String:
	var wet := " Dry." if is_dry() else " Damp."
	if kind == "":
		return "Bare soil." + wet
	return "%s, %s.%s" % [GreenhouseBotany.title(kind), GreenhouseBotany.STAGES[stage], wet]


func _sow(new_kind: String) -> void:
	kind = new_kind
	stage = GreenhouseBotany.SEED
	grown = 0.0
	lights.clear()


## Takes on a plant's life from a save, or from a plant that was dug up.
func _settle(state: Dictionary) -> void:
	kind = String(state.get("kind", ""))
	if not GreenhouseBotany.KINDS.has(kind):
		kind = ""
	stage = clampi(int(state.get("stage", 0)), 0, GreenhouseBotany.SEED_HEAD)
	grown = float(state.get("grown", 0.0))
	lights.clear()
	for light: Variant in state.get("lights", []):
		if String(light) in GreenhouseBotany.FORMS:
			lights.append(String(light))
	show_state()


func _clear() -> void:
	kind = ""
	stage = 0
	grown = 0.0
	lights.clear()


func _cut(player: Player, snips: Held) -> void:
	GreenhouseSnips.snip(snips)
	var cut := GreenhouseBotany.flower(kind, form())
	if stage == GreenhouseBotany.SEED_HEAD:
		cut.free()
		cut = _dug()
		cut.title = "Dry " + cut.title.to_lower()
		_clear()
	else:
		stage = GreenhouseBotany.YOUNG
		grown = 0.0
		lights.resize(mini(lights.size(), 2))
	_did("greenhouse_leaves")
	_bed.fact("greenhouse_harvest")
	Hands.of(player).take(cut)


## The plant out of its pot, in the hand, with its roots in a ball of soil.
func _dug() -> Held:
	var held := Held.new(StringName("greenhouse_plant:" + kind), GreenhouseBotany.title(kind), Vector3(0.12, 0.2, 0.12))
	held.data = {"kind": kind, "stage": stage, "grown": grown, "lights": lights.duplicate()}
	_bed.ball(0.045, Vector3(0, 0.03, 0), DAMP_SOIL, held).scale.y = 0.75
	_bed.part(GreenhouseBotany.plant(kind, stage, form(), _variety, false), Vector3(0, 0.05, 0), held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.3, 0)), Vector3(0.18, -0.36, -0.5))
	return held


func _did(noise: String) -> void:
	Sounds.play(self, noise, Vector3.ZERO, -8.0, randf_range(0.92, 1.08))
	show_state()
