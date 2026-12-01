extends Control
class_name Minimap

# Top-left minimap (Asar; round painted look Ebain 12/01). The real area seen from above (MapArt: an orthographic
# render taken when the area loads, painted like a map), fog where you haven't been, and markers on top.
# It turns with the camera, so "up" on the minimap is the way the camera looks. The ring's N/E/S/W turn with it.
# Headless / before the picture is ready: the old plain shapes (draw_terrain).
# Marker colors (Asar): Xylo red, Skorn purple, Lykor yellow, buildings blue, NPCs white, heal spots green,
# objective = gold star, Diddy Chud Giant = big pulsing star. Points come from Level.map_points().

const SIZE := 200.0          # whole widget, ring included
const RING := 13.0           # ring thickness
const METERS := 52.0         # how much world the view shows across
const GOLD := Color("#e8b923")

const COLORS := {
	"xylo": Color("#e8413a"), "skorn": Color("#a259e8"), "lykor": Color("#f5d327"), "chief": Color("#ff9a3c"),
	"building": Color("#4a95ff"), "npc": Color("#f4efe4"), "heal": Color("#3ee66b"),
	"objective": Color("#ffd75a"), "giant": Color("#ff5a2a"),
}
const GROUND := Color("#24331f")
const WALK := Color("#34492b")
const PATH := Color("#8a7350")
const FOG := Color(0.05, 0.05, 0.07, 0.86)

var lv: Node
var mask: Control             # the round window (clip_children)
var art: Control              # map picture (MapArt material)
var view: Control             # markers on top
var hint: Label
var heading := {}             # unit -> last direction it moved (world x/z), for the leader's arrow
var fog_tex: ImageTexture
var mat: ShaderMaterial
var _fog_sum := -1
var _fog_t := 0.0
var _has_art := false

func _ready() -> void:
	position = Vector2(16, 16)
	size = Vector2(SIZE, SIZE + 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask = Control.new()
	mask.position = Vector2(RING, RING)
	mask.size = Vector2(SIZE - RING * 2, SIZE - RING * 2)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.draw.connect(func(): mask.draw_circle(mask.size * 0.5, mask.size.x * 0.5, Color.WHITE))
	add_child(mask)
	art = Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_art)
	var bg := ColorRect.new()   # under the picture: what's past its edge
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#1a2016")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(bg)
	mask.move_child(bg, 0)
	mask.add_child(art)
	view = Control.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.draw.connect(_draw_view)
	mask.add_child(view)
	mat = MapArt.make_material()
	hint = Label.new()
	hint.text = "M  ·  Map"
	hint.position = Vector2(0, SIZE + 2)
	hint.size = Vector2(SIZE, 18)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	_restyle()
	Game.ui_changed.connect(_restyle)
	_render_art.call_deferred()

func _restyle() -> void:
	if not is_instance_valid(hint):
		return
	UITheme.style_lbl(hint, 13, "dim", UITheme.row_font())
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint.add_theme_constant_override("outline_size", 4)
	if lv and fog_tex:
		MapArt.setup_material(mat, lv, fog_tex)
	queue_redraw()

# The map picture: rendered once per visit, a moment after the area is built (trees, mounds and grass placed).
func _render_art() -> void:
	if lv == null or Game.title_mode or not MapArt.can_render():
		return
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(lv) or not lv.is_inside_tree():
		return
	await MapArt.render(lv)

func _process(delta: float) -> void:
	if not visible or lv == null:
		return
	for u in lv.party:
		if is_instance_valid(u):
			var v := Vector2(u.velocity.x, u.velocity.z)
			if v.length() > 0.5:
				heading[u] = v.normalized()
	_fog_t -= delta
	if _fog_t <= 0.0:
		_fog_t = 0.4
		_update_fog()
	var want := MapArt.has(lv.area_key()) and not _inside()
	if want != _has_art:
		_has_art = want
		MapArt.setup_material(mat, lv, fog_tex)
		art.material = mat if want else null
	mat.set_shader_parameter("t", lv.t)
	art.queue_redraw()
	view.queue_redraw()
	queue_redraw()

# ---- shared helpers (MapUI uses them too)
static func fog_texture(level: Node, old: ImageTexture) -> ImageTexture:
	var g: Vector2i = level.seen_grid()
	var a: PackedByteArray = level.seen_cells()
	var img := Image.create(maxi(g.x, 1), maxi(g.y, 1), false, Image.FORMAT_RGBA8)
	for y in g.y:
		for x in g.x:
			img.set_pixel(x, y, Color(FOG, 0.0) if a[y * g.x + x] != 0 else FOG)
	if old and old.get_width() == img.get_width() and old.get_height() == img.get_height():
		old.update(img)
		return old
	return ImageTexture.create_from_image(img)

func _update_fog() -> void:
	var a: PackedByteArray = lv.seen_cells()
	var sum := 0
	for b in a:
		sum += b
	if sum == _fog_sum and fog_tex:
		return
	_fog_sum = sum
	fog_tex = fog_texture(lv, fog_tex)
	MapArt.setup_material(mat, lv, fog_tex)

# The plain fallback (no picture yet / headless): ground, clearing, paths and fog in world x/z units.
# Call after draw_set_transform_matrix(world -> screen).
static func draw_terrain(c: CanvasItem, level: Node, fog: ImageTexture, _px_per_m: float) -> void:
	var r: Rect2 = level.map_rect()
	c.draw_rect(r.grow(60.0), GROUND)
	c.draw_rect(r, WALK)
	if level.clear_radius > 0.0:
		c.draw_circle(level.clear_center, level.clear_radius, PATH.darkened(0.15))
	var pts: PackedVector2Array = level.path_pts
	if pts.size() >= 2:
		c.draw_polyline(pts, PATH, level.path_width * 2.0, true)
		for p in pts:
			c.draw_circle(p, level.path_width, PATH)
	if fog:
		c.draw_texture_rect(fog, Rect2(r.position, Vector2(fog.get_width(), fog.get_height()) * level.SEEN_CELL), false)

# The painted picture (or the fallback), under xf = world x/z -> this canvas item. Used by both maps.
# The canvas item should carry the MapArt material only while the picture exists (callers swap it in _process).
static func draw_map(c: CanvasItem, level: Node, fog: ImageTexture, xf: Transform2D, s: float) -> void:
	var area: String = level.area_key()
	var tex: Texture2D = MapArt.get_art(area)
	c.draw_set_transform_matrix(xf)
	if tex:
		c.draw_texture_rect(tex, MapArt.rect(area), false)
	else:
		draw_terrain(c, level, fog, s)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func star_points(center: Vector2, r_out: float, r_in: float, rot := -PI / 2.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		var r := r_out if i % 2 == 0 else r_in
		out.append(center + Vector2.RIGHT.rotated(rot + i * PI / 5.0) * r)
	return out

static func _ring(c: CanvasItem, at: Vector2, r: float, fill: Color, rim := Color.WHITE, rim_w := 1.6) -> void:
	c.draw_circle(at + Vector2(0, 1.5), r + rim_w + 1.0, Color(0, 0, 0, 0.45))   # soft drop shadow
	c.draw_circle(at, r + rim_w, Color(0.06, 0.05, 0.04, 0.95))
	c.draw_circle(at, r + rim_w * 0.55, rim)
	c.draw_circle(at, r - rim_w * 0.45, fill)

# One marker. at = screen position, dir = screen direction the leader faces (arrow), t = time for pulsing.
static func draw_point(c: CanvasItem, kind: String, at: Vector2, scale: float, t: float, leader := false, dir := Vector2.UP) -> void:
	var col: Color = COLORS.get(kind, COLORS["npc"])
	match kind:
		"objective":
			var p := fmod(t * 0.9, 1.0)
			c.draw_arc(at, (8.0 + 12.0 * p) * scale, 0, TAU, 32, Color(col, 0.7 * (1.0 - p)), 2.0 * scale, true)
			c.draw_colored_polygon(star_points(at + Vector2(0, 1.5), 9.5 * scale, 4.2 * scale), Color(0, 0, 0, 0.5))
			c.draw_colored_polygon(star_points(at, 9.0 * scale, 4.0 * scale), Color(0.08, 0.06, 0.03))
			c.draw_colored_polygon(star_points(at, 7.2 * scale, 3.1 * scale), col)
		"giant":
			var p := 1.0 + 0.22 * sin(t * 5.0)
			c.draw_circle(at, 15.0 * scale * p, Color(col, 0.22))
			c.draw_colored_polygon(star_points(at, 13.0 * scale * p, 5.6 * scale * p), Color.BLACK)
			c.draw_colored_polygon(star_points(at, 11.0 * scale * p, 4.6 * scale * p), col)
		"building":   # a little house: roof + walls
			var w := 5.0 * scale
			var house := PackedVector2Array([at + Vector2(-w, w * 0.9), at + Vector2(-w, -w * 0.1), at + Vector2(0, -w * 1.1), at + Vector2(w, -w * 0.1), at + Vector2(w, w * 0.9)])
			var big := PackedVector2Array()
			for q in house:
				big.append(at + (q - at) * 1.45)
			c.draw_colored_polygon(big, Color(0.06, 0.05, 0.04, 0.95))
			var mid := PackedVector2Array()
			for q in house:
				mid.append(at + (q - at) * 1.22)
			c.draw_colored_polygon(mid, Color.WHITE)
			c.draw_colored_polygon(house, col)
		"heal":   # a plus
			_ring(c, at, 5.6 * scale, col)
			var a := 3.2 * scale
			var b := 1.0 * scale
			c.draw_rect(Rect2(at - Vector2(a, b), Vector2(a * 2, b * 2)), Color.WHITE)
			c.draw_rect(Rect2(at - Vector2(b, a), Vector2(b * 2, a * 2)), Color.WHITE)
		"npc":
			_ring(c, at, 3.0 * scale, col, Color(0.15, 0.12, 0.1), 1.2)
		_:   # party members
			if leader:
				var d := dir.normalized() if dir.length() > 0.01 else Vector2.UP
				var side := Vector2(-d.y, d.x)
				var g := 0.5 + 0.5 * sin(t * 4.0)
				c.draw_circle(at, (11.0 + 2.0 * g) * scale, Color(col, 0.18 + 0.12 * g))
				var tri := PackedVector2Array([at + d * 9.5 * scale, at - d * 5.5 * scale + side * 7.0 * scale, at - d * 2.5 * scale, at - d * 5.5 * scale - side * 7.0 * scale])
				for k in [[1.55, Color(0, 0, 0, 0.45), Vector2(0, 1.5)], [1.45, Color(0.06, 0.05, 0.04)], [1.25, Color.WHITE]]:
					var big := PackedVector2Array()
					for q in tri:
						big.append(at + (q - at) * k[0] + (k[2] if k.size() > 2 else Vector2.ZERO) * scale)
					c.draw_colored_polygon(big, k[1])
				c.draw_colored_polygon(tri, col)
			else:
				_ring(c, at, 4.4 * scale, col)

# ---- the minimap itself
func _xf(center: Vector3, s: float) -> Transform2D:
	# world (x, z) -> view: translate, rotate with the camera, scale
	return Transform2D(lv.yaw, Vector2(s, s), 0.0, mask.size * 0.5) * Transform2D(0.0, Vector2(-center.x, -center.z))

func _world_to_view(p: Vector3, center: Vector3, s: float) -> Vector2:
	return Vector2(p.x - center.x, p.z - center.z).rotated(lv.yaw) * s + mask.size * 0.5

func _inside() -> bool:
	return lv.map_place() != ""

func _draw_art() -> void:
	if lv == null or lv.leader == null:
		return
	var vs := mask.size
	if _inside():   # inside a building: no world map, just where you are
		art.draw_rect(Rect2(Vector2.ZERO, vs), UITheme.c("bg2"))
		return
	var s := vs.x / METERS
	draw_map(art, lv, fog_tex, _xf(lv.leader.global_position, s), s)

func _draw_view() -> void:
	if lv == null or lv.leader == null:
		return
	var vs := mask.size
	var mid := vs * 0.5
	if _inside():
		var place: String = lv.map_place()
		view.draw_string(UITheme.row_font(), Vector2(0, vs.y * 0.44), "Inside", HORIZONTAL_ALIGNMENT_CENTER, vs.x, UITheme.fs(14), UITheme.c("dim"))
		view.draw_string(UITheme.head_font(), Vector2(10, vs.y * 0.44 + 26), place, HORIZONTAL_ALIGNMENT_CENTER, vs.x - 20, UITheme.fs(16), UITheme.c("accent"))
		return
	var s := vs.x / METERS
	var center: Vector3 = lv.leader.global_position
	# the camera's view: a soft cone pointing up from you
	var cone := PackedVector2Array([mid, mid + Vector2(-0.62, -1).normalized() * vs.x * 0.55, mid + Vector2(0.62, -1).normalized() * vs.x * 0.55])
	view.draw_colored_polygon(cone, Color(1, 0.97, 0.85, 0.09))
	var rad := vs.x * 0.5 - 9.0
	var tt: float = lv.t
	var seen: PackedByteArray = lv.seen_cells()
	var pts: Array = lv.map_points()
	pts.sort_custom(func(a, b): return _order(a) < _order(b))   # buildings under people, you on top
	for pt in pts:
		var at := _world_to_view(pt["pos"], center, s)
		var kind: String = pt["kind"]
		if at.distance_to(mid) > rad:
			if kind in ["objective", "giant"]:   # off the minimap: pin to the rim so you know which way to go
				at = mid + (at - mid).normalized() * rad
			else:
				continue
		if kind in ["building", "npc", "heal"] and not _seen_at(pt["pos"], seen):
			continue   # still in the fog
		var dir := Vector2.UP
		if pt.get("leader", false):
			var h: Vector2 = heading.get(pt["unit"], Vector2(0, -1))
			dir = h.rotated(lv.yaw)
		draw_point(view, kind, at, 1.0, tt, pt.get("leader", false), dir)

static func _order(pt: Dictionary) -> int:
	if pt.get("leader", false): return 9
	return { "building": 0, "heal": 1, "npc": 2, "objective": 5, "giant": 5 }.get(pt["kind"], 4)

func _seen_at(p: Vector3, seen: PackedByteArray) -> bool:
	var r: Rect2 = lv.map_rect()
	var g: Vector2i = lv.seen_grid()
	var c := Vector2i(int((p.x - r.position.x) / lv.SEEN_CELL), int((p.z - r.position.y) / lv.SEEN_CELL))
	if c.x < 0 or c.y < 0 or c.x >= g.x or c.y >= g.y:
		return true
	return seen[c.y * g.x + c.x] != 0

# The ring: a themed bezel (follows Settings → Menu theme) with tick marks and N/E/S/W that turn with the camera.
func _draw() -> void:
	var cc := Vector2(SIZE, SIZE) * 0.5
	var R := SIZE * 0.5
	var edge := UITheme.c("edge")
	var edge2 := UITheme.c("edge2")
	var bg := UITheme.c("bg")
	draw_circle(cc + Vector2(0, 3), R + 1, Color(0, 0, 0, 0.45))   # drop shadow
	draw_circle(cc, R, UITheme.c("bg2"))
	draw_circle(cc, R - 2.5, bg)
	draw_arc(cc, R - 1.5, 0, TAU, 96, edge, 2.5, true)
	draw_arc(cc, R - RING + 1.0, 0, TAU, 96, edge, 2.0, true)
	draw_arc(cc, R - RING + 3.5, 0, TAU, 96, Color(edge2, 0.6), 1.0, true)
	draw_arc(cc, R - RING, 0, TAU, 96, Color(0, 0, 0, 0.9), 1.5, true)
	var yaw: float = lv.yaw if lv else 0.0
	for i in 24:   # ticks
		var a := -PI / 2.0 + yaw + i * TAU / 24.0
		var dv := Vector2.RIGHT.rotated(a)
		var long := i % 6 == 0
		draw_line(cc + dv * (R - RING + 3.0), cc + dv * (R - RING + (7.0 if long else 5.0)), Color(edge, 0.9 if long else 0.45), 1.5, true)
	var f := UITheme.head_font()
	for k in [["N", 0.0], ["E", PI / 2.0], ["S", PI], ["W", PI * 1.5]]:
		var a: float = -PI / 2.0 + yaw + k[1]
		var p := cc + Vector2.RIGHT.rotated(a) * (R - RING * 0.5 - 0.5)
		var n: bool = k[0] == "N"
		if n:   # north gets a little red gem
			draw_circle(p, 8.0, Color(0.06, 0.03, 0.03))
			draw_circle(p, 6.8, Color("#c8322b"))
		var fsz := 11 if n else 9
		var sz := f.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		draw_string(f, p - Vector2(sz.x * 0.5, -fsz * 0.36), k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE if n else UITheme.c("accent"))
