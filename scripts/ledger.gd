extends RefCounted
## Campaign data and independent saves for every island. Two generations
## protect the last good checkpoint if Android stops during a write.
const FILE = "user://watch"
var data: Dictionary = {
	"version": 1,
	"runs": {},
	"stars": {},
	"ranks": [0, 0, 0, 0, 0, 0, 0, 0],
	"records": {},
	"active": -1,
	"level": 1,
	"music": 0.8,
	"sound": 0.8,
	"motion": true,
	"finished": false,
	"tips": true,
	"played": 0.0,
	"hard": {}
}


func read_save(path := FILE):
	for name in [path, path + ".bak"]:
		if not FileAccess.file_exists(name):
			continue
		var f := FileAccess.open(name, FileAccess.READ)
		if not f or f.get_length() < 33:
			continue
		var checksum := f.get_buffer(32)
		var bytes := f.get_buffer(f.get_length() - 32)
		if checksum != digest(bytes):
			continue
		var saved = bytes_to_var(bytes)
		if saved is Dictionary and saved.get("version") == 1:
			data.merge(saved, true)
			return


func digest(bytes):
	var hash_state := HashingContext.new()
	hash_state.start(HashingContext.HASH_SHA256)
	hash_state.update(bytes)
	return hash_state.finish()


func save(path := FILE) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not f:
		return false
	var bytes := var_to_bytes(data)
	f.store_buffer(digest(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func unlocked(i: int) -> bool:
	if i == 0:
		return true
	if i % 4 == 3:
		return data.stars.has(i - 1) and data.stars.has(i - 2)
	return data.stars.has(i - 2 if i % 4 == 2 else i - 1)


func earned() -> int:
	var n := 0
	for mask in data.stars.values():
		for b in [1, 2, 4]:
			if mask & b:
				n += 1
	return n


func available() -> int:
	var n := earned()
	for r in data.ranks:
		n -= int(r * (r + 1) / 2.0)
	return n


func rank_up(i: int):
	var r: int = data.ranks[i]
	if r < 3 and available() > r:
		data.ranks[i] += 1


func update(sim):
	var i: int = sim.s.id
	data.active = i
	data.runs[i] = sim.report()
	if sim.s.phase == "won":
		data.stars[i] = data.stars.get(i, 0) | sim.medals()
		if sim.s.difficulty == 2:
			data.hard[i] = true
	if sim.s.endless:
		data.records[i] = maxi(data.records.get(i, 0), sim.s.night - 1)
