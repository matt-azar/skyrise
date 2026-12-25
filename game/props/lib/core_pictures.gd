class_name LibPictures
## The pictures in books. Each is read when it is nearly in sight, and only the last
## few are held.

const HELD := 8

static var _held: Dictionary[String, Texture2D] = {}
static var _asked: Dictionary[String, bool] = {}


## A picture, at once. Null if there is no such file.
static func now(path: String) -> Texture2D:
	if not _held.has(path):
		if not ResourceLoader.exists(path):
			return null
		if _asked.has(path):
			_asked.erase(path)
			_held[path] = ResourceLoader.load_threaded_get(path) as Texture2D
		else:
			_held[path] = load(path) as Texture2D
	var picture := _held[path]
	_held.erase(path) # The last one asked for is the last to go.
	_held[path] = picture
	while _held.size() > HELD:
		_held.erase(_held.keys()[0])
	return picture


## Starts to read a picture that will be wanted soon.
static func soon(path: String) -> void:
	if not _held.has(path) and not _asked.has(path) and ResourceLoader.exists(path):
		_asked[path] = true
		ResourceLoader.load_threaded_request(path)


## Lets all of them go when a book is closed.
static func let_go() -> void:
	for path: String in _asked:
		ResourceLoader.load_threaded_get(path)
	_asked.clear()
	_held.clear()


static func held() -> int:
	return _held.size()
