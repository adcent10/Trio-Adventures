# In-game updater (Ebain 11/27, shipping polish). On the title screen the Windows build asks GitHub whether a newer build
# is up (the release `latest-windows` has a small version.json next to the zip, written by windows-build.yml). If there
# is one, the title menu gets an "Update available" row: it downloads the new TrioAdventures.pck (plus any .dll the build lists
# in version.json "extras", e.g. Terrain3D, 11/30) next to the game
# (as TrioAdventures.pck.new), writes a tiny update.bat that waits for the game to close, swaps the file in and starts
# the game again, then quits. Saves/settings live in AppData and aren't touched.
# Only runs in an exported Windows build with a real stamp (BuildStamp.COMMIT != "dev"). If the engine version changed
# (the .exe would need replacing too) it opens the release page instead.
class_name Updater
extends Node

signal checked(available: bool)
signal progress(frac: float)

const REPO := "adcent10/Trio-Adventures"
const BASE := "https://github.com/" + REPO + "/releases/download/latest-windows/"
const PAGE := "https://github.com/" + REPO + "/releases/tag/latest-windows"

var info := {}            # version.json of the newest build
var available := false
var _http: HTTPRequest

static func enabled() -> bool:
	return OS.has_feature("windows") and OS.has_feature("template") and BuildStamp.COMMIT != "dev"

func check() -> void:
	if not enabled():
		checked.emit(false)
		return
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	if _http.request(BASE + "version.json") != OK:
		checked.emit(false)
		return
	var r: Array = await _http.request_completed
	_http.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		checked.emit(false)
		return
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary) or str(j.get("commit", "")) == "":
		checked.emit(false)
		return
	info = j
	available = str(j["commit"]) != BuildStamp.COMMIT or not _missing_extras().is_empty()
	checked.emit(available)

# (11/30) files next to the .exe that the build lists in version.json "extras" (GDExtension .dlls like Terrain3D's)
# and this install doesn't have yet, or has at a different size
func _missing_extras() -> Array:
	var out := []
	var dir := OS.get_executable_path().get_base_dir()
	for e in info.get("extras", []):
		if not (e is Dictionary) or str(e.get("name", "")) == "":
			continue
		var path := dir.path_join(str(e["name"]))
		var f := FileAccess.open(path, FileAccess.READ)
		var size := f.get_length() if f else -1
		f = null
		if size != int(e.get("size", -2)):
			out.append(str(e["name"]))
	return out

func _download(url: String, to: String, want_size: int) -> String:   # "" or an error message
	_http = HTTPRequest.new()
	_http.download_file = to
	_http.download_chunk_size = 1 << 20
	add_child(_http)
	if _http.request(url) != OK:
		return "Couldn't start the download."
	var done := { "r": null }
	_http.request_completed.connect(func(a, b, c, d): done["r"] = [a, b])
	while done["r"] == null:
		await get_tree().process_frame
		var total := _http.get_body_size()
		if total > 0:
			progress.emit(float(_http.get_downloaded_bytes()) / total)
	_http.queue_free()
	var res: Array = done["r"]
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200 or not FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
		return "Download failed. Check your internet and try again."
	if want_size > 0:
		var f := FileAccess.open(to, FileAccess.READ)
		var got := f.get_length() if f else 0
		f = null
		if got != want_size:
			DirAccess.remove_absolute(to)
			return "Download was incomplete. Try again."
	return ""

func needs_full_download() -> bool:
	return str(info.get("engine", "")) != "" and str(info.get("engine", "")) != _engine()

static func _engine() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d" % [v["major"], v["minor"], v["patch"]]

# Downloads the new .pck and restarts into it. Returns an error message, or "" (then the game quits).
func install() -> String:
	if needs_full_download():
		OS.shell_open(PAGE)
		return "This update needs a fresh download. The release page is open in your browser."
	var dir := OS.get_executable_path().get_base_dir()
	var exe := OS.get_executable_path().get_file()
	var pck := exe.get_basename() + ".pck"
	var moves := []   # [from .new, to] swapped in by update.bat once the game has closed
	if str(info.get("commit", "")) != BuildStamp.COMMIT:
		var err: String = await _download(BASE + "TrioAdventures.pck", dir.path_join(pck + ".new"), int(info.get("pck_size", 0)))
		if err != "":
			return err
		moves.append([pck + ".new", pck])
	for name in _missing_extras():   # .dlls are locked while the game runs, so they're swapped in by the .bat too
		var size := 0
		for e in info.get("extras", []):
			if e is Dictionary and str(e.get("name", "")) == name:
				size = int(e.get("size", 0))
		var err2: String = await _download(BASE + name.uri_encode(), dir.path_join(name + ".new"), size)
		if err2 != "":
			return err2
		moves.append([name + ".new", name])
	var move_lines := ""
	for m in moves:
		move_lines += "move /y \"%s\" \"%s\" >nul\r\n" % [m[0], m[1]]
	var bat := dir.path_join("update.bat")
	var pid := OS.get_process_id()
	var f2 := FileAccess.open(bat, FileAccess.WRITE)
	if f2 == null:
		return "Can't write to the game folder. Move the game somewhere you can write to (like Documents)."
	f2.store_string("@echo off\r\ncd /d \"%s\"\r\n:wait\r\ntimeout /t 1 /nobreak >nul\r\ntasklist /fi \"PID eq %d\" | find \"%d\" >nul && goto wait\r\n%sstart \"\" \"%s\"\r\n(goto) 2>nul & del \"%%~f0\"\r\n" % [dir, pid, pid, move_lines, exe])
	f2.close()
	OS.create_process("cmd.exe", ["/c", bat])
	get_tree().quit()
	return ""
