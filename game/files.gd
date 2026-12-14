extends RefCounted
## Two save generations per village, plus an independent morning checkpoint.
var prefix := "user://croft_"
var prefs := {"last": -1, "music": 2, "effects": 4, "ambience": 4, "motion": true, "alerts": true, "hints": true}
var index := [{}, {}, {}]


func open(base: String):
	prefix = base
	prefs.merge(read("prefs"), true)
	for i in 3:
		index[i] = read(str(i)).get("info", {})
	if prefs.last < 0 or prefs.last >= index.size() or index[prefs.last].is_empty():
		prefs.last = -1
		for i in index.size():
			if index[i]:
				prefs.last = i
				break


func digest(bytes: PackedByteArray):
	var hash_state := HashingContext.new()
	hash_state.start(HashingContext.HASH_SHA256)
	hash_state.update(bytes)
	return hash_state.finish()


func checked_bytes(path: String) -> PackedByteArray:
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f and f.get_length() >= 40:
			var sum := f.get_buffer(32)
			var bytes := f.get_buffer(f.get_length() - 32)
			f.close()
			if digest(bytes) == sum:
				return bytes
	return PackedByteArray()


func read(name: String) -> Dictionary:
	for suffix in ["", ".bak"]:
		var bytes := checked_bytes(prefix + name + suffix)
		if not bytes.is_empty():
			var d = bytes_to_var(bytes)
			if d is Dictionary:
				return d
	return {}


func store(name: String, d: Dictionary) -> bool:
	var file := prefix + name
	var buffer := var_to_bytes(d)
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if not f:
		return false
	f.store_buffer(digest(buffer))
	f.store_buffer(buffer)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	# Never rotate a corrupt primary onto the last healthy backup.
	if not checked_bytes(file).is_empty():
		if DirAccess.rename_absolute(file, file + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(file + ".new", file) == OK


func save(slot: int, sim, checkpoint := false) -> bool:
	var info = {"name": sim.s.name, "day": sim.s.day, "count": sim.s.people.size(), "seals": sim.s.seals}
	var key := str(slot)
	var data = {"info": info, "state": sim.pack()}
	if checkpoint and not store(key + "_dawn", data):
		return false
	if not store(key, data):
		return false
	index[slot] = info
	prefs.last = slot
	return store("prefs", prefs)
