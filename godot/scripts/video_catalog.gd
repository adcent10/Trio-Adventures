# VideoCatalog (Ebain 11/30): every video in the game in one list, for the Library's Videos page, Boolage Mode's TV and
# the Cave TV's Download button. A video shows once you've seen it (in any save, or Game.progress "video_<id>",
# set by Boolage.mark_seen when a cutscene or TV episode plays); until then it's ??? (Ebain: "only ones you've seen").
# Download = an .mp4 into Downloads/Trio Adventures Videos. The .mp4s live on the GitHub release "videos"
# (MP4_URL; made by tools/tv_render/make_mp4s.sh); offline, or if that fails, the game's own .ogv is copied instead.
class_name VideoCatalog
extends RefCounted

const SAVE_DIR := "Trio Adventures Videos"
const MP4_URL := "https://github.com/adcent10/Trio-Adventures/releases/download/videos/%s.mp4"

# Story scenes (cutscenes): [id, title, story flag that means you saw it ("" = only Game.progress)]
const SCENES := [
	["intro_caelid", "The Opening · Chudmoor", "campLit"],   # (12/02) the New Game intro (camp.gd INTRO_VIDEO)
	["map_burn", "Scene 1 · The Map Burns", "campLit"],
	["troll_hut_in", "The Troll's Hut", "xyloInHut"],
	["troll_hut_love", "Love & Light", "xyloInHut"],
	["pipe_ride", "Down the Outhouse Pipe", "libEntered"],
	["neuralink", "The Deloye Lore Neuralink", "deloyeGift"],
	["pipe_exit", "Out the Other End", "deloyeMet"],
	["f80_fix", "Charis Fixes the F80", "f80Fixed"],   # (Ebain 12/02)
	["dulbmeethus_strike", "Dulbmeethus Strikes", ""],
	["squeak_easy", "The Squeak Easy, Ep. 412", "podcastWatched"],
]

# [{ id, title, path, kind "scene"|"tv", flag }]: scenes first, then the TV channels in channel order
static func all() -> Array:
	var out := []
	for s in SCENES:
		out.append({ "id": s[0], "title": s[1], "path": "res://assets/video/%s.ogv" % s[0], "kind": "scene", "flag": s[2] })
	var tv := []
	for c in CaveTV.CHANNELS:
		var p: String = c["path"]
		if p.begins_with("res://"):
			tv.append({ "id": p.get_file().get_basename(), "title": "Ch %d · %s" % [c["ch"], c["name"]], "path": p, "kind": "tv",
				"flag": "tvWatched" if p.ends_with("tv_weather.ogv") else "", "ch": c["ch"] })
	tv.sort_custom(func(a, b): return a["ch"] < b["ch"])
	out.append_array(tv)
	return out.filter(func(v): return ResourceLoader.exists(v["path"]))

static func seen(v: Dictionary) -> bool:
	if Game.progress.has("video_" + String(v["id"])):
		return true
	var f: String = v.get("flag", "")
	if f == "":
		return false
	if Game.flags.get(f, false):
		return true
	for s in Game.SLOTS:
		var d := Game.read_save(s)
		if not d.is_empty() and d.get("state", {}).get("flags", {}).get(f, false):
			return true
	return false

static func seen_list() -> Array:
	return all().filter(func(v): return seen(v))

static func by_path(path: String) -> Dictionary:
	for v in all():
		if v["path"] == path:
			return v
	return {}

static func _out_dir() -> String:
	var base := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if base == "":
		base = OS.get_user_data_dir()
	var dir := base.path_join(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	return dir

# Save one video to the PC. `say` gets progress text (a note line / toast). Returns the saved path, or "".
static func download(host: Node, v: Dictionary, say: Callable) -> String:
	var name := String(v["title"]).replace("·", "-").validate_filename()
	var url := MP4_URL % v["id"]
	if OS.has_feature("web"):   # browser build: let the browser fetch the mp4
		JavaScriptBridge.eval("window.open('%s', '_blank')" % url)
		say.call("Downloading \"%s\" in your browser." % v["title"])
		return url
	var out := _out_dir().path_join(name + ".mp4")
	say.call("Downloading \"%s\"…" % v["title"])
	var req := HTTPRequest.new()
	req.download_file = out + ".part"
	req.max_redirects = 10
	req.timeout = 600.0
	host.add_child(req)
	var t := host.create_tween().set_loops()
	t.tween_callback(func():
		if is_instance_valid(req) and req.get_body_size() > 0:
			say.call("Downloading \"%s\"… %d%%" % [v["title"], int(100.0 * req.get_downloaded_bytes() / maxf(1.0, req.get_body_size()))])
	).set_delay(0.5)
	var err := req.request(url)
	var res: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0]
	if err == OK:
		res = await req.request_completed
	t.kill()
	req.queue_free()
	if res[0] == HTTPRequest.RESULT_SUCCESS and int(res[1]) == 200 and FileAccess.file_exists(out + ".part"):
		DirAccess.remove_absolute(out)
		DirAccess.rename_absolute(out + ".part", out)
		say.call("Saved \"%s\" to Downloads → %s." % [v["title"], SAVE_DIR])
		return out
	DirAccess.remove_absolute(out + ".part")
	# offline / not on the release yet: the game's own copy (.ogv plays in VLC and most browsers)
	var bytes := FileAccess.get_file_as_bytes(v["path"])
	if bytes.is_empty():
		say.call("Couldn't save that one. Try again?")
		return ""
	var out2 := _out_dir().path_join(name + ".ogv")
	var f := FileAccess.open(out2, FileAccess.WRITE)
	if f == null:
		say.call("Couldn't save that one. Try again?")
		return ""
	f.store_buffer(bytes)
	f.close()
	say.call("Saved \"%s\" (.ogv, couldn't reach the .mp4) to Downloads → %s." % [v["title"], SAVE_DIR])
	return out2
