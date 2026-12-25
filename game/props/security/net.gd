class_name SecurityNet
extends Prop
## The wiring of the security floor: which camera shows in which cell, the
## stills, the switches for each tier, and what is being watched.
##
## Everything here finds it with `SecurityNet.of(node)`.

## All stills are ready to look at. Small ones come in over the first seconds.
signal loaded
## Somebody is watching a camera, on any screen.
signal watched(index: int)
signal tier_switched(tier: int, on: bool)

const GROUP := &"security_net"
const TIERS := 4
const SIDES := 24
const SCREENS := 12 # In each cell.
const ROOMY := 9 # As many cameras as a cell gets while there are cells to spare.
const THUMB := Vector2i(320, 200)

## Every camera in the building, as `Cctv.all` gives them. The elevator's comes last.
var cameras: Array[Dictionary] = []
## The cells in order. Each has number (1 is the first), tier, side (0 faces
## east, 6 south), title, and first and count into `cameras`.
var cells: Array[Dictionary] = []
var tiers_on: Array[bool] = [true, true, true, true]
var is_loaded := false
## The camera somebody is watching, or -1.
var now_watching := -1

var _task := -1
var _lock := Mutex.new()
var _ready_small: Array[Array] = [] # Pairs of a camera's index and its Image.
var _small_done := false
var _stop := false
var _packed: Dictionary[String, Dictionary] = {}
var _full: Dictionary[int, ImageTexture] = {}
var _unpacked: Dictionary[int, Image] = {} # Ready to become one of `_full`.
var _jobs: Array[int] = []


static func of(node: Node) -> SecurityNet:
	return node.get_tree().get_first_node_in_group(GROUP) as SecurityNet


func _enter_tree() -> void:
	add_to_group(GROUP)
	if cameras.is_empty():
		cameras = Cctv.known()
		cameras.append({"key": "elevator/cab", "floor": "elevator", "id": "cab", "name": "Elevator car", "level": 0, "storey": 0})
		_deal()


func _ready() -> void:
	remember()
	var ours: Dictionary[String, bool] = {}
	for camera: Dictionary in cameras:
		ours[camera.floor] = Cctv.is_ours(camera.floor)
	_task = WorkerThreadPool.add_task(_load.bind(ours))


func _exit_tree() -> void:
	_stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	for job: int in _jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()


## Divides cameras among cells, as the first of each and how many. Each floor has
## its own cells while there are enough, with more cameras in each as they run out.
## Then the neighbors with the fewest cameras move in together.
static func share(all: Array[Dictionary], slots: int) -> Array[Vector2i]:
	var groups: Array[Vector2i] = []
	for most: int in range(ROOMY, SCREENS + 1):
		groups = _by_floor(all, most)
		if groups.size() <= slots:
			break
	while groups.size() > slots:
		var best := -1
		for i: int in groups.size() - 1:
			var both := groups[i].y + groups[i + 1].y
			if both <= SCREENS and (best < 0 or both < groups[best].y + groups[best + 1].y):
				best = i
		if best < 0: # No two fit together any more, so fill every cell in turn.
			groups.clear()
			for first: int in range(0, all.size(), SCREENS):
				groups.append(Vector2i(first, mini(SCREENS, all.size() - first)))
			break
		groups[best].y += groups[best + 1].y
		groups.remove_at(best + 1)
	return groups


## Each floor's cameras in as few cells as `most` in each allows, evenly.
static func _by_floor(all: Array[Dictionary], most: int) -> Array[Vector2i]:
	var groups: Array[Vector2i] = []
	var first := 0
	for i: int in all.size():
		if i + 1 < all.size() and all[i + 1].floor == all[i].floor:
			continue
		var count := i + 1 - first
		var parts := ceili(count / float(most))
		for part: int in parts:
			var from := count * part / parts
			groups.append(Vector2i(first + from, count * (part + 1) / parts - from))
		first = i + 1
	return groups


## Spreads the empty cells between the others.
func _deal() -> void:
	var slots := TIERS * (SIDES - 2)
	var groups := share(cameras, slots)
	if groups.size() > slots:
		push_warning("%d cells are not enough for every camera" % slots)
	var taken: Dictionary[int, int] = {}
	var used := mini(groups.size(), slots)
	for i: int in used:
		taken[i * slots / used] = i
	var number := 0
	for tier: int in TIERS:
		for step: int in SIDES:
			var side := (step + 6) % SIDES # Starting at the south, opposite the elevator's doors.
			if side % 12 == 0:
				continue
			var cell := {"number": number + 1, "tier": tier, "side": side, "title": "VACANT", "first": 0, "count": 0}
			if taken.has(number):
				var group := groups[taken[number]]
				cell.title = title_for(cameras.slice(group.x, group.x + group.y))
				cell.first = group.x
				cell.count = group.y
			cells.append(cell)
			number += 1


## What a cell's sign says. Floors that share one are on lines of their own.
static func title_for(shown: Array[Dictionary]) -> String:
	var floors: Array[String] = []
	var titles: Array[String] = []
	for camera: Dictionary in shown:
		if camera.floor not in floors:
			floors.append(camera.floor)
			titles.append(title_of(camera))
	return " / ".join(titles)


## Such as "22  THE EVENHOLM", or "LEVEL 22" before the player has been there.
static func title_of(camera: Dictionary) -> String:
	if camera.floor == "elevator":
		return "ELEVATOR"
	var stop := Building.stop_at(int(camera.level))
	return Visited.line_of(stop).to_upper()


## Where a cell stands: its middle on the floor, with +Z toward the tower.
func place_of(cell: Dictionary) -> Transform3D:
	var angle := TAU * int(cell.side) / SIDES
	var out := Vector3(cos(angle), 0, sin(angle))
	return Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), out * 13.45 + Vector3.UP * Building.lift("security", cell.tier))


## The cell a camera shows in, or an empty dictionary.
func cell_of(index: int) -> Dictionary:
	for cell: Dictionary in cells:
		if index >= int(cell.first) and index < int(cell.first) + int(cell.count):
			return cell
	return {}


func index_of(key: String) -> int:
	for i: int in cameras.size():
		if cameras[i].key == key:
			return i
	return -1


## True for cameras that can be seen as they are now: this floor's and the elevator's.
func is_live(index: int) -> bool:
	return cameras[index].floor in ["security", "elevator"]


## The camera itself, if it is live.
func body_of(index: int) -> SecurityCamera:
	if cameras[index].floor == "elevator":
		return get_tree().root.find_child("Elevator", true, false).get_node_or_null(^"Camera") as SecurityCamera
	var floors := FloorManager.containing(self)
	if floors == null or cameras[index].floor != "security":
		return null
	return floors.floor_root.get_node_or_null("Cameras/" + String(cameras[index].id).to_pascal_case()) as SecurityCamera


## A camera's wide still at full size, or null if it has none.
func still(index: int) -> ImageTexture:
	if not _full.has(index):
		if _full.size() > 12: # Each is about 2 MB.
			_full.clear()
		var image: Image = _unpacked[index] if _unpacked.has(index) else picture_of(index)
		_unpacked.erase(index)
		if image == null:
			return null
		_full[index] = ImageTexture.create_from_image(image)
	return _full[index]


## The same still as an Image, or null.
func picture_of(index: int) -> Image:
	_lock.lock()
	var packed: PackedByteArray = (_packed.get(cameras[index].floor, {}) as Dictionary).get(cameras[index].id, PackedByteArray())
	_lock.unlock()
	return Cctv.unpack(packed)


## Unpacks stills away from the main thread, then calls `action`, which can have
## them from `still` without holding up a frame. Each takes about 10 ms.
func when_unpacked(indexes: Array[int], action: Callable) -> void:
	in_background(_unpack.bind(indexes), func(images: Dictionary[int, Image]) -> void:
		_unpacked.merge(images, true)
		action.call())


func _unpack(indexes: Array[int]) -> Dictionary[int, Image]:
	var images: Dictionary[int, Image] = {}
	for index: int in indexes:
		var image := picture_of(index)
		if image != null:
			image.convert(Image.FORMAT_RGBA8) # The card has no other, and converting there takes the main thread's time.
			images[index] = image
	return images


## Runs `work` away from the main thread, then gives what it returns to `action`
## on it. `work` must belong to this net or be static, as other props may go first.
func in_background(work: Callable, action: Callable) -> void:
	_jobs.append(WorkerThreadPool.add_task(func() -> void: _hand_over.call_deferred(work.call(), action)))


func _hand_over(result: Variant, action: Callable) -> void:
	if is_inside_tree() and action.is_valid():
		action.call(result)


## The next small stills that are ready, at most `most`: pairs of index and Image.
func take_small(most: int) -> Array[Array]:
	var given: Array[Array] = []
	if is_loaded:
		return given
	_lock.lock()
	while given.size() < most and not _ready_small.is_empty():
		given.append(_ready_small.pop_front())
	var done := _small_done and _ready_small.is_empty()
	_lock.unlock()
	if done:
		is_loaded = true
		loaded.emit()
	return given


## Unpacks everything away from the main thread.
func _load(ours: Dictionary[String, bool]) -> void:
	for i: int in cameras.size():
		if _stop:
			return
		var floor_id: String = cameras[i].floor
		if not _packed.has(floor_id):
			var stills := Cctv.packed_stills(floor_id, ours[floor_id])
			_lock.lock()
			_packed[floor_id] = stills
			_lock.unlock()
		var image := Cctv.unpack(_packed[floor_id].get(cameras[i].id, PackedByteArray()))
		if image == null:
			continue
		image.resize(THUMB.x, THUMB.y, Image.INTERPOLATE_BILINEAR)
		image.convert(Image.FORMAT_RGB8)
		image.generate_mipmaps()
		image.convert(Image.FORMAT_RGB565)
		_lock.lock()
		_ready_small.append([i, image])
		_lock.unlock()
	_lock.lock()
	_small_done = true
	_lock.unlock()


func watch(index: int) -> void:
	if now_watching != index:
		now_watching = index
		watched.emit(index)


## Switches all the screens on a tier on or off.
func switch_tier(tier: int, on: bool) -> void:
	if tiers_on[tier] != on:
		tiers_on[tier] = on
		tier_switched.emit(tier, on)


func capture() -> Dictionary:
	return {"tiers": tiers_on.duplicate()}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("tiers", [])
	for tier: int in mini(was.size(), TIERS):
		switch_tier(tier, bool(was[tier]))
