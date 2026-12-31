class_name SaveGame
extends RefCounted
## Header (magic, version, checksum) then Zstandard-compressed state, written atomically.

const MAGIC := "OATH"
const VERSION := 2

static func write(world: World, path: String) -> Error:
	var raw := var_to_bytes({"scenario": world.scenario_path, "state": world.to_dict(), "log": world.entries.slice(maxi(0, world.entries.size() - 400))})
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(MAGIC.to_utf8_buffer())
	file.store_32(VERSION)
	file.store_32(raw.size())
	file.store_32(packed.size())
	file.store_buffer(_sum(packed))
	file.store_buffer(packed)
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path)

## Null when the file is missing, damaged or from a newer version.
static func read(path: String) -> World:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 48 or file.get_buffer(4).get_string_from_utf8() != MAGIC:
		return null
	var version := file.get_32()
	var raw_size := file.get_32()
	var size := file.get_32()
	var sum := file.get_buffer(32)
	var packed := file.get_buffer(size)
	if version > VERSION or packed.size() != size or _sum(packed) != sum:
		return null
	var data: Dictionary = bytes_to_var(packed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	data = _migrate(data, version)
	var world := World.from_dict(data.state, data.scenario)
	world.entries.assign(data.log)
	return world

static func _migrate(data: Dictionary, version: int) -> Dictionary:
	if version < 2:
		# Version 1 had no wars or other records.
		data.state.store = data.state.get("store", {})
	return data

static func _sum(bytes: PackedByteArray) -> PackedByteArray:
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(bytes)
	return hasher.finish()
