class_name Feature
extends Node
## A full-length film. It is too big to come with the game, so the player orders
## it once from the film locker in the booth, and it stays in the save folder.
##
## Its entry in data/theater/films.json has `url`, `bytes` and `sha256`. The file
## comes in pieces, added to a ".part" file, so an order that stops carries on
## where it was. Orders keep running while the player is on another floor.

signal changed

enum {IDLE, FETCHING, CHECKING, DONE, STOPPED}

const PIECE := 8 * 1024 * 1024
const CHECK := 4 * 1024 * 1024 # Bytes checked each frame.
const SPARE := 64 * 1024 * 1024 # Disk space to leave free.
const PATIENCE := 20.0 # Seconds without a byte before giving up on a piece.
const TRIES := 3
const OFFLINE := "The line is dead. Check the internet connection and call again."
const NO_ROOM := "There isn't enough disk space. %d MB is needed."
const DAMAGED := "The film was damaged on the way. Order it again."
const NO_WRITING := "The film can't be saved on this computer."

var id := ""
var stage := IDLE
## What went wrong, in words for the player.
var trouble := ""

var _request: HTTPRequest
var _have := 0
var _tries := 0
var _quiet := 0.0
var _heard := 0
var _hash: HashingContext
var _reading: FileAccess


static func entry(film: String) -> Dictionary:
	return FilmPrint.films().get(film, {})


## True for films that have to be ordered.
static func is_feature(film: String) -> bool:
	return entry(film).has("url")


static func path(film: String) -> String:
	return Save.directory.path_join("films").path_join(String(entry(film).file))


static func megabytes(film: String) -> int:
	return ceili(float(entry(film).bytes) / 1000000.0)


## True if the whole film is on this computer. It was checked when it arrived.
static func is_here(film: String) -> bool:
	return is_feature(film) and _size(path(film)) == int(entry(film).bytes)


## The order for a film. There is one for each, whoever asks.
static func order(film: String) -> Feature:
	var known := Save.get_node_or_null("Feature_" + film) as Feature
	if known != null:
		return known
	var made := Feature.new()
	made.name = "Feature_" + film
	made.id = film
	made._have = _size(path(film) + ".part")
	made.stage = DONE if is_here(film) else IDLE
	Save.add_child(made)
	return made


static func _size(file: String) -> int:
	return FileAccess.get_size(file) if FileAccess.file_exists(file) else 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.use_threads = true
	_request.download_chunk_size = 256 * 1024
	_request.body_size_limit = PIECE
	_request.request_completed.connect(_on_piece)
	add_child(_request)


func is_busy() -> bool:
	return stage == FETCHING or stage == CHECKING


## How much of the film has come, from 0 to 1.
func progress() -> float:
	if stage == DONE:
		return 1.0
	var coming := maxi(_request.get_downloaded_bytes(), 0) if stage == FETCHING else 0
	return clampf(float(_have + coming) / float(entry(id).bytes), 0.0, 1.0)


func start() -> void:
	if is_busy():
		return
	trouble = ""
	_tries = 0
	if is_here(id):
		_become(DONE)
		return
	var folder := path(id).get_base_dir()
	DirAccess.make_dir_recursive_absolute(folder)
	var place := DirAccess.open(folder)
	if place == null:
		_stop(NO_WRITING)
		return
	_have = _size(_part())
	if _have > _bytes():
		DirAccess.remove_absolute(_part())
		_have = 0
	var needed := _bytes() - _have + SPARE
	if place.get_space_left() < needed:
		_stop(NO_ROOM % ceili(needed / 1000000.0))
		return
	_become(FETCHING)
	_next()


## Stops the order. What has come is kept for next time.
func cancel() -> void:
	if is_busy():
		_request.cancel_request()
		_reading = null
		_become(IDLE)


func _bytes() -> int:
	return int(entry(id).bytes)


func _part() -> String:
	return path(id) + ".part"


func _next() -> void:
	if _have >= _bytes():
		_hash = HashingContext.new()
		_hash.start(HashingContext.HASH_SHA256)
		_reading = FileAccess.open(_part(), FileAccess.READ)
		if _reading == null:
			_stop(NO_WRITING)
		else:
			_become(CHECKING)
		return
	_quiet = 0.0
	_heard = 0
	var last := mini(_have + PIECE, _bytes()) - 1
	var asked := _request.request(String(entry(id).url), ["User-Agent: Skyrise", "Range: bytes=%d-%d" % [_have, last]])
	if asked != OK:
		_again()


func _on_piece(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if stage != FETCHING:
		return
	var wanted := mini(PIECE, _bytes() - _have)
	# A server that sends the whole file instead of a piece is only good for a small file.
	var good := result == HTTPRequest.RESULT_SUCCESS and body.size() == wanted and (code == 206 or (code == 200 and _have == 0))
	if not good:
		_again()
		return
	var file := FileAccess.open(_part(), FileAccess.READ_WRITE if FileAccess.file_exists(_part()) else FileAccess.WRITE)
	if file == null:
		_stop(NO_WRITING)
		return
	file.seek(_have)
	var stored := file.store_buffer(body)
	file.close()
	if not stored:
		_stop(NO_WRITING)
		return
	_have += body.size()
	_tries = 0
	_next()


func _again() -> void:
	_tries += 1
	if _tries >= TRIES:
		_stop(OFFLINE)
		return
	await get_tree().create_timer(float(_tries)).timeout
	if stage == FETCHING and _request.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_next()


func _process(delta: float) -> void:
	if stage == FETCHING:
		var heard := _request.get_downloaded_bytes()
		_quiet = 0.0 if heard != _heard else _quiet + delta
		_heard = heard
		if _quiet > PATIENCE:
			_quiet = 0.0
			_request.cancel_request()
			_again()
	elif stage == CHECKING:
		var piece := _reading.get_buffer(CHECK)
		if not piece.is_empty():
			_hash.update(piece)
		if piece.size() < CHECK:
			_finish()


func _finish() -> void:
	_reading = null
	if _hash.finish().hex_encode() != String(entry(id).sha256):
		DirAccess.remove_absolute(_part())
		_have = 0
		_stop(DAMAGED)
	elif DirAccess.rename_absolute(_part(), path(id)) != OK:
		_stop(NO_WRITING)
	else:
		_become(DONE)


func _stop(words: String) -> void:
	trouble = words
	_become(STOPPED)


func _become(new_stage: int) -> void:
	stage = new_stage
	changed.emit()
