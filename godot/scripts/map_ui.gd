extends Control
class_name MapUI

# M: the big map (Asar; overhaul Ebain 12/01). Two tabs:
#   Area  - the real area from above (MapArt picture, painted), north up, building names, markers, fog where you haven't
#           walked. Mouse wheel / + - zoom, drag to move, C centres on you.
#   World - a parchment map of Chudmoor: the road from the Camp to the Summit, a picture of each place you've been,
#           fog clouds over the rest.
# Q/E or ←/→ (or click a tab) switches tabs. M, Tab or Esc closes. Hover a marker to see what it is.
# Fast travel (Ebain 11/27): on the World tab, click a finished area (or ↑/↓ to pick one, Enter / F / controller X)
# to go there. Only from free roam (lv.can_resume()), only to areas whose free roam you've reached (FAST flags).

signal closed

const W := 1120.0
const H := 660.0
const SIDEBAR := 230.0
const GOLD := Color("#e8b923")
const INK := Color("#3a2513")         # world map ink
const INK_RED := Color("#8b1e1e")
const WORLD := [   # area key, name, spot on the world tab (inside the map box)
	["camp", "The Camp", Vector2(0.1, 0.8)],
	["trail", "Goblin Woods Trail", Vector2(0.25, 0.57)],
	["village", "Goblin Village", Vector2(0.42, 0.32)],
	["mart", "Metocy Mart", Vector2(0.6, 0.6)],
	["pass", "The Pass", Vector2(0.77, 0.38)],
	["summit", "Summit Path & Wizard's Lair", Vector2(0.88, 0.14)],
]
# side paths off the main road: [name, spot, the WORLD area it branches from, area keys that count as "been there"]
const SIDE := [
	["Old Ruins & Rat Cave", Vector2(0.47, 0.84), "mart", ["ruins", "cave"]],
]

# Fast travel: area key -> [scene, flag that means its free roam is open, which edge you arrive at (Level.arrival)]
const FAST := {
	"camp": ["res://main.tscn", "campDone", "trail"],
	"trail": ["res://trail.tscn", "trailDone", "camp"],
	"village": ["res://village.tscn", "villageOpen", "trail"],
	"mart": ["res://mart.tscn", "martDone", "village"],
	"pass": ["res://pass.tscn", "giantDone", "mart"],
	"ruins": ["res://ruins.tscn", "ruinsStarted", "mart"],
}

const PAPER_SHADER := """
shader_type canvas_item;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += noise(p) * a; p *= 2.07; a *= 0.5; } return v; }
void fragment() {
	vec2 uv = UV;
	vec3 base = vec3(0.92, 0.84, 0.65);
	float n = fbm(uv * vec2(7.0, 4.5));
	vec3 c = base * (0.88 + 0.16 * n);
	float st = fbm(uv * 2.6 + vec2(3.1, 7.7));
	c = mix(c, vec3(0.72, 0.55, 0.32), smoothstep(0.58, 0.82, st) * 0.32);
	c -= fbm(uv * vec2(260.0, 70.0)) * 0.045;
	float e = length((uv - 0.5) * vec2(1.45, 1.55));
	c = mix(c, vec3(0.42, 0.27, 0.12), smoothstep(0.55, 0.98, e + (n - 0.5) * 0.12) * 0.6);
	COLOR = vec4(c, 1.0);
}
"""

var lv: Node
var _ft_sel := ""          # fast-travel pick on the World tab (area key)
var _ft_busy := false
var tab := "area"
var root: Control
var box: Control          # the map window (clips)
var art: Control          # the picture (area: MapArt material; world: parchment)
var over: Control         # markers, names, decorations
var side: VBoxContainer   # legend / travel list
var keys_lbl: Label
var tabs := {}            # name -> Button
var tip: PanelContainer
var tip_lbl: Label
var fog_tex: ImageTexture
var area_mat: ShaderMaterial
var paper_mat: ShaderMaterial
var _white: ImageTexture
var _opened_at := 0
var _hits: Array = []     # [[screen pos, name, (travel key)]] for hovering
var _closing := false
# area tab zoom/pan: the world point in the middle of the window, and zoom (1 = whole area fits)
var cv := Vector2.ZERO
var cv_to := Vector2.ZERO
var zoom := 1.0
var zoom_to := 1.0
var _drag := false

static func open(parent: Node, level: Node) -> MapUI:
	var m := MapUI.new()
	m.lv = level
	parent.add_child(m)
	m._build()
	return m

func _build() -> void:
	_opened_at = Engine.get_process_frames()
	MenuUI.stack.append(self)
	UITheme.play("page")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var blur := ColorRect.new()
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = InventoryUI.BLUR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blur.material = mat
	add_child(blur)
	UITheme.fade_in(blur)

	root = Control.new()
	root.anchor_left = 0.5; root.anchor_right = 0.5; root.anchor_top = 0.5; root.anchor_bottom = 0.5
	root.offset_left = -W / 2; root.offset_right = W / 2; root.offset_top = -H / 2; root.offset_bottom = H / 2
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	root.add_child(frame)

	var title := UITheme.lbl("MAP", 30, "accent", UITheme.head_font())
	title.position = Vector2(38, 16)
	root.add_child(title)
	var tb := HBoxContainer.new()
	tb.position = Vector2(150, 22)
	tb.add_theme_constant_override("separation", 8)
	root.add_child(tb)
	for k in ["area", "world"]:
		var b := Button.new()
		b.text = "Area" if k == "area" else "World"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(116, 36)
		b.pressed.connect(func():
			if tab != k:
				_set_tab(k))
		tb.add_child(b)
		tabs[k] = b
	keys_lbl = UITheme.lbl("", 13, "dim")
	keys_lbl.position = Vector2(W - 560, 30)
	keys_lbl.size = Vector2(520, 20)
	keys_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(keys_lbl)

	var bw := W - SIDEBAR - 64
	var holder := Panel.new()   # the map's own thin inked frame
	holder.position = Vector2(30, 72) - Vector2(3, 3); holder.size = Vector2(bw, H - 104) + Vector2(6, 6)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.9), UITheme.c("edge2"), 2, 3))
	root.add_child(holder)
	box = Control.new()
	box.position = Vector2(30, 72); box.size = Vector2(bw, H - 104)
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_box_input)
	root.add_child(box)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#1a2016")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bg)
	art = Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_art)
	box.add_child(art)
	over = Control.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_over)
	box.add_child(over)

	var sp := PanelContainer.new()
	sp.position = Vector2(W - SIDEBAR - 22, 68); sp.size = Vector2(SIDEBAR, H - 96)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(UITheme.c("bg2"), 0.55)
	ssb.border_color = Color(UITheme.c("edge2"), 0.7)
	ssb.set_border_width_all(1)
	ssb.set_corner_radius_all(4)
	ssb.content_margin_left = 16; ssb.content_margin_right = 12; ssb.content_margin_top = 12; ssb.content_margin_bottom = 12
	sp.add_theme_stylebox_override("panel", ssb)
	root.add_child(sp)
	side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 7)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.add_child(side)

	tip = PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(UITheme.c("bg2"), 0.94)
	tsb.border_color = UITheme.c("edge")
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(4)
	tsb.content_margin_left = 10; tsb.content_margin_right = 10; tsb.content_margin_top = 4; tsb.content_margin_bottom = 4
	tsb.shadow_color = Color(0, 0, 0, 0.5); tsb.shadow_size = 6
	tip.add_theme_stylebox_override("panel", tsb)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.visible = false
	tip.z_index = 5
	tip_lbl = UITheme.lbl("", 15, "text", UITheme.row_font())
	tip.add_child(tip_lbl)
	root.add_child(tip)

	var wimg := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	wimg.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(wimg)
	fog_tex = Minimap.fog_texture(lv, null)
	area_mat = MapArt.make_material()
	MapArt.setup_material(area_mat, lv, fog_tex, 0.9)
	paper_mat = ShaderMaterial.new()
	var ps := Shader.new()
	ps.code = PAPER_SHADER
	paper_mat.shader = ps
	var r: Rect2 = lv.map_rect()
	cv = r.get_center()
	cv_to = cv
	_set_tab("area")
	UITheme.pop_in(root)

func _set_tab(k: String) -> void:
	tab = k
	for n in tabs:
		var on: bool = n == k
		var b: Button = tabs[n]
		UITheme.style_button(b, 17)
		if on:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(UITheme.c("hi"), 0.42)
			sb.border_color = UITheme.c("accent")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(4)
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, sb)
			b.add_theme_color_override("font_color", UITheme.c("accent"))
	art.material = (area_mat if MapArt.has(lv.area_key()) and lv.map_place() == "" else null) if k == "area" else paper_mat
	keys_lbl.text = "Scroll: zoom  ·  Drag: move  ·  C: you  ·  Q/E: tab  ·  M / Esc: close" if k == "area" \
		else "Click a gold ring to fast travel  ·  Q/E: tab  ·  M / Esc: close"
	_build_side()
	tip.visible = false
	art.queue_redraw()
	over.queue_redraw()

func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * 14.0)
	zoom = lerpf(zoom, zoom_to, k)
	cv = cv.lerp(cv_to, k)
	if area_mat:
		area_mat.set_shader_parameter("t", lv.t)
	art.queue_redraw()
	over.queue_redraw()   # pulsing stars / "you are here"

# ---------------------------------------------------------------- area tab: zoom + pan
func _base_scale() -> float:
	var r: Rect2 = lv.map_rect()
	return minf((box.size.x - 40) / r.size.x, (box.size.y - 40) / r.size.y)

func _area_xf() -> Array:   # [Transform2D world->box, px per meter]
	var s := _base_scale() * zoom
	return [Transform2D(0.0, Vector2(s, s), 0.0, box.size * 0.5 - cv * s), s]

func _clamp_cv(p: Vector2, z: float) -> Vector2:
	var r: Rect2 = lv.map_rect()
	var half := box.size * 0.5 / (_base_scale() * z)
	var lo := r.position + half - Vector2(20, 20) / (_base_scale() * z)
	var hi := r.end - half + Vector2(20, 20) / (_base_scale() * z)
	return Vector2(clampf(p.x, minf(lo.x, r.get_center().x), maxf(hi.x, r.get_center().x)), clampf(p.y, minf(lo.y, r.get_center().y), maxf(hi.y, r.get_center().y)))

func _zoom_at(screen: Vector2, factor: float) -> void:
	var nz := clampf(zoom_to * factor, 1.0, 4.0)
	var s_old := _base_scale() * zoom_to
	var s_new := _base_scale() * nz
	var w := cv_to + (screen - box.size * 0.5) / s_old
	cv_to = _clamp_cv(w - (screen - box.size * 0.5) / s_new, nz)
	if not is_equal_approx(nz, zoom_to):
		UITheme.play("move", 1.0 + (nz - 1.0) * 0.08)
	zoom_to = nz

func _center_on_you() -> Vector2:
	if lv.leader == null:
		return lv.map_rect().get_center()
	var p: Vector3 = lv.leader.global_position
	if lv.map_place() != "" and lv.map_place_door() != Vector3.INF:
		p = lv.map_place_door()
	return Vector2(p.x, p.z)

# ---------------------------------------------------------------- drawing
func _draw_art() -> void:
	if tab == "world":
		art.draw_texture_rect(_white, Rect2(Vector2.ZERO, box.size), false)
		return
	var a := _area_xf()
	Minimap.draw_map(art, lv, fog_tex, a[0], a[1])

func _draw_over() -> void:
	_hits = []
	if tab == "area":
		_draw_area()
	else:
		_draw_world()

func _text(c: CanvasItem, at: Vector2, s: String, size: int, col: Color, font: Font = null, outline := 5, outline_col := Color(0, 0, 0, 0.85), align := HORIZONTAL_ALIGNMENT_CENTER, width := 260.0) -> void:
	var f := font if font else UITheme.row_font()
	var x := at.x - width * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	if outline > 0:
		c.draw_string_outline(f, Vector2(x, at.y), s, align, width, size, outline, outline_col)
	c.draw_string(f, Vector2(x, at.y), s, align, width, size, col)

func _draw_area() -> void:
	var place: String = lv.map_place()
	var a := _area_xf()
	var xf: Transform2D = a[0]
	var seen: PackedByteArray = lv.seen_cells()
	var r: Rect2 = lv.map_rect()
	var g: Vector2i = lv.seen_grid()
	var pts: Array = lv.map_points()
	pts.sort_custom(func(p, q): return Minimap._order(p) < Minimap._order(q))
	var labels := []
	for pt in pts:
		var kind: String = pt["kind"]
		var p: Vector3 = pt["pos"]
		if place != "" and kind in ["skorn", "lykor", "xylo", "chief"]:
			p = lv.map_place_door()   # inside a building: show the party at its door
			if p == Vector3.INF: continue
		var c := Vector2i(int((p.x - r.position.x) / lv.SEEN_CELL), int((p.z - r.position.y) / lv.SEEN_CELL))
		var hidden := c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y and seen[c.y * g.x + c.x] == 0
		if hidden and kind in ["building", "npc", "heal"]:
			continue
		var at := xf * Vector2(p.x, p.z)
		if not Rect2(Vector2.ZERO, box.size).grow(20).has_point(at):
			continue
		var dir := Vector2.UP
		if pt.get("leader", false) and lv.minimap:
			dir = lv.minimap.heading.get(pt["unit"], Vector2(0, -1))
		Minimap.draw_point(over, kind, at, 1.35 + (zoom - 1.0) * 0.12, lv.t, pt.get("leader", false), dir)
		_hits.append([at, pt.get("name", "")])
		if kind == "building" and pt.get("name", "") != "":
			labels.append([at, pt["name"]])
	for l in labels:   # building names, on top of everything
		_text(over, l[0] + Vector2(0, 26), l[1], UITheme.fs(14), Color("#fff4d6"), UITheme.row_font(), 5)
	# the area's name on a banner, top middle
	var nm: String = _area_name(lv.area_key())
	var hf := UITheme.head_font()
	var fsz := UITheme.fs(20)
	var tw := hf.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 56.0
	_banner(over, Vector2(box.size.x * 0.5, 26), tw, 34.0)
	_text(over, Vector2(box.size.x * 0.5, 33), nm, fsz, UITheme.c("accent"), hf, 0, Color.BLACK, HORIZONTAL_ALIGNMENT_CENTER, tw)
	if place != "":
		_text(over, Vector2(box.size.x * 0.5, 64), "inside " + place, UITheme.fs(15), Color("#fff4d6"), UITheme.row_font(), 5)
	_compass(over, Vector2(46, box.size.y - 50), 30.0, UITheme.c("edge"), Color(0, 0, 0, 0.6), Color.WHITE)
	# scale bar
	var s: float = a[1]
	var m := 10.0 if s * 10.0 > 40.0 else 25.0
	var bx := Vector2(box.size.x - 26 - m * s, box.size.y - 26)
	over.draw_rect(Rect2(bx - Vector2(8, 22), Vector2(m * s + 16, 32)), Color(0, 0, 0, 0.45))
	over.draw_line(bx, bx + Vector2(m * s, 0), Color.WHITE, 3.0)
	over.draw_line(bx + Vector2(0, -5), bx + Vector2(0, 5), Color.WHITE, 2.0)
	over.draw_line(bx + Vector2(m * s, -5), bx + Vector2(m * s, 5), Color.WHITE, 2.0)
	_text(over, bx + Vector2(m * s * 0.5, -8), "%d m" % int(m), UITheme.fs(12), Color.WHITE, null, 3)

# A ribbon behind a name: a dark strip with notched ends and a gold rim.
func _banner(c: CanvasItem, mid: Vector2, w: float, h: float, fill := Color(-1, 0, 0), rim := Color(-1, 0, 0)) -> void:
	var f: Color = Color(UITheme.c("bg"), 0.92) if fill.r < 0 else fill
	var e: Color = UITheme.c("edge") if rim.r < 0 else rim
	var x0 := mid.x - w * 0.5
	var x1 := mid.x + w * 0.5
	var y0 := mid.y - h * 0.5
	var y1 := mid.y + h * 0.5
	var nk := h * 0.32
	var pts := PackedVector2Array([Vector2(x0 - 10, y0), Vector2(x1 + 10, y0), Vector2(x1 + 10 - nk, mid.y), Vector2(x1 + 10, y1), Vector2(x0 - 10, y1), Vector2(x0 - 10 + nk, mid.y)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, 3))
	c.draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	c.draw_colored_polygon(pts, f)
	var loop := pts.duplicate()
	loop.append(pts[0])
	c.draw_polyline(loop, e, 1.6, true)
	c.draw_line(Vector2(x0 + 2, y0 + 4), Vector2(x1 - 2, y0 + 4), Color(e, 0.4), 1.0)
	c.draw_line(Vector2(x0 + 2, y1 - 4), Vector2(x1 - 2, y1 - 4), Color(e, 0.4), 1.0)

# An 8-point compass rose, north up.
func _compass(c: CanvasItem, at: Vector2, r: float, col: Color, back: Color, letter: Color) -> void:
	c.draw_circle(at, r + 6, back)
	c.draw_arc(at, r + 6, 0, TAU, 48, col, 1.5, true)
	c.draw_arc(at, r * 0.55, 0, TAU, 32, Color(col, 0.6), 1.0, true)
	for i in 8:
		var a := -PI / 2.0 + i * PI / 4.0
		var d := Vector2.RIGHT.rotated(a)
		var sd := Vector2(-d.y, d.x)
		var len := r if i % 2 == 0 else r * 0.55
		var w := r * 0.16 if i % 2 == 0 else r * 0.1
		c.draw_colored_polygon(PackedVector2Array([at, at + sd * w, at + d * len]), col)
		c.draw_colored_polygon(PackedVector2Array([at, at - sd * w, at + d * len]), col.darkened(0.45))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.16, 0), at + Vector2(0, -r), at + Vector2(r * 0.16, 0)]), Color("#c8322b"))
	c.draw_circle(at, 2.5, col)
	_text(c, at + Vector2(0, -r - 10), "N", 14, letter, UITheme.head_font(), 3, Color(0, 0, 0, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 40)

# ---------------------------------------------------------------- world tab (parchment)
func _world_pt(v: Vector2) -> Vector2:
	return Vector2(v.x * box.size.x, v.y * box.size.y)

func _curve(a: Vector2, b: Vector2, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mid := (a + b) * 0.5
	var n := (b - a).orthogonal().normalized()
	var ctrl := mid + n * rng.randf_range(-0.22, 0.22) * a.distance_to(b)
	var out := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		out.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return out

func _dashed(c: CanvasItem, pts: PackedVector2Array, col: Color, w: float, dash := 11.0, gap := 7.0, trim := 0.0) -> void:
	var acc := 0.0
	var on := true
	var left := dash
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	for i in pts.size() - 1:
		var p := pts[i]
		var q := pts[i + 1]
		var seg := p.distance_to(q)
		var u := 0.0
		while u < seg:
			var step := minf(left, seg - u)
			var a := p.lerp(q, u / seg)
			var b := p.lerp(q, (u + step) / seg)
			if on and acc > trim and acc + step < total - trim:
				c.draw_line(a, b, col, w, true)
			u += step
			acc += step
			left -= step
			if left <= 0.001:
				on = not on
				left = dash if on else gap

func _mountain(c: CanvasItem, at: Vector2, s: float) -> void:
	var p := PackedVector2Array([at + Vector2(-s, 0), at + Vector2(-s * 0.1, -s * 1.25), at + Vector2(s, 0)])
	c.draw_colored_polygon(p, Color(INK, 0.12))
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 0.1, -s * 1.25), at + Vector2(s, 0), at + Vector2(s * 0.15, 0)]), Color(INK, 0.22))
	c.draw_polyline(PackedVector2Array([p[0], p[1], p[2]]), Color(INK, 0.75), 1.6, true)
	c.draw_polyline(PackedVector2Array([at + Vector2(-s * 0.1, -s * 1.25), at + Vector2(-s * 0.25, -s * 0.85), at + Vector2(-s * 0.05, -s * 0.9)]), Color("#f6eedb"), 1.4, true)

func _tree(c: CanvasItem, at: Vector2, s: float) -> void:
	c.draw_line(at, at + Vector2(0, -s * 0.6), Color(INK, 0.7), 1.4, true)
	c.draw_circle(at + Vector2(0, -s * 0.95), s * 0.5, Color("#5d6b37", 0.55))
	c.draw_arc(at + Vector2(0, -s * 0.95), s * 0.5, 0, TAU, 16, Color(INK, 0.7), 1.2, true)

func _medallion(c: CanvasItem, p: Vector2, r: float, key: String, here: bool) -> void:
	c.draw_circle(p + Vector2(0, 4), r + 6, Color(0, 0, 0, 0.28))
	c.draw_circle(p, r + 5, INK)
	c.draw_circle(p, r + 3, Color("#c9a14a"))
	c.draw_circle(p, r + 0.5, INK)
	var tex := MapArt.thumb(key)
	if tex:   # the area's own map picture, cropped to a circle
		var poly := PackedVector2Array()
		var uvs := PackedVector2Array()
		var asp := float(tex.get_width()) / tex.get_height()
		var k := Vector2(0.5 / asp, 0.5) if asp > 1.0 else Vector2(0.5, 0.5 * asp)
		for i in 48:
			var d := Vector2.RIGHT.rotated(i * TAU / 48.0)
			poly.append(p + d * r)
			uvs.append(Vector2(0.5, 0.5) + d * k * 0.82)
		c.draw_colored_polygon(poly, Color(1.05, 0.98, 0.86), uvs, tex)
	else:
		c.draw_circle(p, r, Color("#6d7a45"))
	c.draw_arc(p, r - 2, 0, TAU, 48, Color(1, 1, 1, 0.25), 1.5, true)
	if here:
		var pulse := 0.5 + 0.5 * sin(lv.t * 4.0)
		c.draw_arc(p, r + 9 + pulse * 4.0, 0, TAU, 48, Color(INK_RED, 0.6 - pulse * 0.4), 3.0, true)

func _pin(c: CanvasItem, tip: Vector2, col: Color) -> void:
	var top := tip + Vector2(0, -30)
	c.draw_circle(top + Vector2(1, 2), 11, Color(0, 0, 0, 0.3))
	c.draw_colored_polygon(PackedVector2Array([tip, top + Vector2(-9, 4), top + Vector2(9, 4)]), INK)
	c.draw_circle(top, 11, INK)
	c.draw_circle(top, 8.5, col)
	c.draw_circle(top + Vector2(-2.5, -2.5), 2.5, Color(1, 1, 1, 0.6))

func _fog_cloud(c: CanvasItem, p: Vector2, key: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for k in 16:
		var o := Vector2(rng.randf_range(-66, 66), rng.randf_range(-32, 32))
		c.draw_circle(p + o, rng.randf_range(20, 36), Color(INK, 0.07))
	for k in 6:
		var o := Vector2(rng.randf_range(-40, 40), rng.randf_range(-18, 18))
		c.draw_arc(p + o, rng.randf_range(16, 26), PI * 1.05, PI * 1.95, 12, Color(INK, 0.35), 1.4, true)
	_text(c, p + Vector2(0, 12), "?", 34, Color(INK, 0.6), UITheme.head_font(), 0)

func _draw_world() -> void:
	var bs := box.size
	var hf := UITheme.head_font()
	var here: String = lv.area_key()
	var pts := []
	for w in WORLD:
		pts.append(_world_pt(w[2]))
	# scenery: mountains toward the Pass and Summit, woods round the Camp and Trail (kept off the places and their names)
	var keep := []
	for p in pts:
		keep.append(p)
		keep.append(p + Vector2(0, 52))
	for sd in SIDE:
		keep.append(_world_pt(sd[1]))
		keep.append(_world_pt(sd[1]) + Vector2(0, 40))
	var clear := func(q: Vector2, r: float) -> bool:
		if q.x < 300 and q.y < 96: return false   # the title
		if q.x > bs.x - 110 and q.y > bs.y - 120: return false   # the compass
		for k in keep:
			if q.distance_to(k) < r: return false
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in 40:
		var q := Vector2(bs.x * rng.randf_range(0.6, 0.98), bs.y * rng.randf_range(0.1, 0.55))
		var sz := rng.randf_range(16, 28)
		if clear.call(q, 70.0):
			_mountain(over, q, sz)
	for i in 50:
		var q := Vector2(bs.x * rng.randf_range(0.03, 0.36), bs.y * rng.randf_range(0.36, 0.97))
		if clear.call(q, 62.0):
			_tree(over, q, rng.randf_range(9, 14))
	for i in 14:
		var q := Vector2(bs.x * rng.randf_range(0.5, 0.75), bs.y * rng.randf_range(0.7, 0.97))
		if clear.call(q, 58.0):
			_tree(over, q, rng.randf_range(8, 12))
	# the road
	for i in pts.size() - 1:
		var been: bool = (Game.visited.has(WORLD[i + 1][0]) or WORLD[i + 1][0] == here)
		_dashed(over, _curve(pts[i], pts[i + 1], i * 31 + 7), Color(INK, 0.8 if been else 0.3), 3.0, 11.0, 7.0, 40.0)
	# side paths: a thinner dotted branch, only once you've been there (a secret until then)
	var sides := []
	for sd in SIDE:
		var keys: Array = sd[3]
		var is_here := keys.has(here)
		if not is_here and not keys.any(func(k): return Game.visited.has(k)):
			continue
		var p := _world_pt(sd[1])
		var from: Vector2 = pts[WORLD.map(func(w): return w[0]).find(sd[2])]
		_dashed(over, _curve(from, p, 99), Color(INK, 0.7), 2.2, 4.0, 5.0, 34.0)
		sides.append([sd, p, is_here])
	var labels := []
	for i in WORLD.size():
		var key: String = WORLD[i][0]
		var p: Vector2 = pts[i]
		var been: bool = Game.visited.has(key) or key == here
		if been:
			_medallion(over, p, 32.0, key, key == here)
			labels.append([p + Vector2(0, 54), WORLD[i][1]])
			_hits.append([p, WORLD[i][1], key])
			if key != here and can_travel(key):
				_draw_travel_badge(p, 38.0, key)
			if key == here:
				_pin(over, p + Vector2(0, -36), Minimap.COLORS.get(lv.leader.id if lv.leader else "skorn", GOLD))
		else:
			_fog_cloud(over, p, key)
	for s in sides:
		var sd: Array = s[0]
		var p: Vector2 = s[1]
		_medallion(over, p, 22.0, "cave" if here == "cave" or (MapArt.thumb("ruins") == null) else "ruins", s[2])
		labels.append([p + Vector2(0, 42), sd[0]])
		_hits.append([p, sd[0], "ruins"])
		if not s[2] and can_travel("ruins"):
			_draw_travel_badge(p, 28.0, "ruins")
		if s[2]:
			_pin(over, p + Vector2(0, -26), Minimap.COLORS.get(lv.leader.id if lv.leader else "skorn", GOLD))
	for l in labels:   # names on little parchment ribbons
		var fsz := UITheme.fs(14)
		var tw := hf.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 18.0
		_banner(over, l[0] + Vector2(0, -5), tw, 24.0, Color("#efe0b8"), INK)
		_text(over, l[0] + Vector2(0, 1), l[1], fsz, INK, hf, 0, Color.BLACK, HORIZONTAL_ALIGNMENT_CENTER, tw + 40)
	# title cartouche + compass
	_text(over, Vector2(26, 46), "CHUDMOOR", 34, INK, hf, 0, Color.BLACK, HORIZONTAL_ALIGNMENT_LEFT, 400)
	over.draw_line(Vector2(26, 56), Vector2(250, 56), Color(INK, 0.7), 1.5, true)
	_text(over, Vector2(26, 76), "the known lands, as walked by the trio", UITheme.fs(13), Color(INK, 0.75), null, 0, Color.BLACK, HORIZONTAL_ALIGNMENT_LEFT, 400)
	_compass(over, Vector2(bs.x - 58, bs.y - 62), 34.0, INK, Color(0.95, 0.88, 0.7, 0.6), INK)
	if not travel_ok() and not travel_targets().is_empty():
		_text(over, Vector2(bs.x * 0.5, bs.y - 14), "Fast travel works when you're free to walk around.", UITheme.fs(14), Color(INK, 0.75), null, 0)

# ---------------------------------------------------------------- fast travel
func travel_ok() -> bool:
	return lv != null and not Game.title_mode and lv.can_resume() and not lv.get_children().any(func(c): return c is BattleView)

func can_travel(key: String) -> bool:
	if not FAST.has(key) or key == lv.area_key():
		return false
	if not (Game.visited.has(key)):
		return false
	return Game.flag(FAST[key][1])

func travel_targets() -> Array:
	var out := []
	for w in WORLD:
		if can_travel(w[0]): out.append(w[0])
	if can_travel("ruins"): out.append("ruins")
	return out

func _draw_travel_badge(p: Vector2, r: float, key: String) -> void:
	if not travel_ok():
		return
	var on := key == _ft_sel
	var spin: float = lv.t * (0.9 if on else 0.35)
	var n := 16
	for i in n:   # a slowly turning ring of gold dashes
		var a0: float = spin + i * TAU / n
		over.draw_arc(p, r, a0, a0 + TAU / n * 0.55, 6, Color("#b8860b") if not on else Color("#e8b923"), 4.0 if on else 2.5, true)
	if on:
		var tw := 120.0
		_banner(over, p + Vector2(0, -r - 22), tw, 24.0, INK_RED, Color("#e8b923"))
		_text(over, p + Vector2(0, -r - 16), "Travel here", UITheme.fs(14), Color("#ffe9b0"), UITheme.row_font(), 0)

func _travel(key: String) -> void:
	if _ft_busy or not can_travel(key) or not travel_ok():
		return
	_ft_busy = true
	UITheme.play("pick")
	var ok: bool = await MenuUI.confirm(self, "Travel to %s?" % _area_name(key), "Go", "Stay")
	_ft_busy = false
	if not ok or not is_instance_valid(lv):
		return
	var who: String = lv.leader.id if lv.leader else "skorn"
	var from: String = FAST[key][2]
	close()
	Game.travel(FAST[key][0], from, who)

func _area_name(k: String) -> String:
	for w in WORLD:
		if w[0] == k: return w[1]
	if k == "ruins": return "The Old Ruins"
	if k == "cave": return "Rat Cave"
	if k == "library": return "Deloye Lore Library"
	if k == "boolage": return "The Boolage Spot"
	return k.capitalize()

# ---------------------------------------------------------------- sidebar
func _build_side() -> void:
	for c in side.get_children():
		c.queue_free()
	if tab == "world":
		side.add_child(UITheme.lbl("Journey", 20, "accent", UITheme.head_font()))
		side.add_child(_divider())
		var n := 0
		for w in WORLD:
			if Game.visited.has(w[0]) or w[0] == lv.area_key(): n += 1
		side.add_child(_wrap("%d of %d places found." % [n, WORLD.size()], 15, "text"))
		var t := travel_targets()
		if t.is_empty():
			side.add_child(_wrap("Finish a place and it gets a gold ring: click it to fast travel back.", 14, "dim"))
			return
		side.add_child(UITheme.lbl("Fast travel", 17, "accent", UITheme.row_font()))
		for k in t:
			var b := UITheme.button(_area_name(k), 15)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.disabled = not travel_ok()
			b.mouse_entered.connect(func(): _ft_sel = k)
			b.pressed.connect(func(): _ft_sel = k; _travel(k))
			side.add_child(b)
		if not travel_ok():
			side.add_child(_wrap("Works when you're free to walk around.", 13, "dim"))
		else:
			side.add_child(_wrap("↑/↓ pick · Enter go", 13, "dim"))
		return
	side.add_child(UITheme.lbl("Legend", 20, "accent", UITheme.head_font()))
	side.add_child(_divider())
	var have := {}
	for pt in lv.map_points():
		have[pt["kind"]] = true
	var rows := [["skorn", "Skorn"], ["lykor", "Lykor"], ["xylo", "Xylo"], ["chief", "Chief Bogdrinker"], ["npc", "People"],
		["building", "Buildings"], ["heal", "Heal / rest spot"], ["objective", "Objective"], ["giant", "Diddy Chud Giant"]]
	for r in rows:
		if not have.has(r[0]):
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(26, 24)
		var kind: String = r[0]
		var lead: bool = lv.leader != null and kind == lv.leader.id
		icon.draw.connect(func(): Minimap.draw_point(icon, kind, Vector2(13, 12), 1.0 if kind != "giant" else 0.75, lv.t, lead))
		h.add_child(icon)
		h.add_child(UITheme.lbl(r[1] + ("  (you)" if lead else ""), 15, "text"))
		side.add_child(h)
	var seen: PackedByteArray = lv.seen_cells()
	var got := 0
	for b in seen:
		got += 1 if b != 0 else 0
	side.add_child(_divider())
	side.add_child(_wrap("Explored: %d%%" % roundi(100.0 * got / maxf(1.0, seen.size())), 15, "text"))
	side.add_child(_wrap("Dark clouds = places you haven't walked yet.", 13, "dim"))

func _wrap(t: String, size: float, col: String) -> Label:
	var l := UITheme.lbl(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = SIDEBAR - 32
	return l

func _divider() -> Control:
	var d := UITheme.Divider.new(SIDEBAR - 32)
	return d

# ---------------------------------------------------------------- input
func _box_input(ev: InputEvent) -> void:
	if tab == "area" and ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(ev.position, 1.2)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(ev.position, 1.0 / 1.2)
			return
	if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_drag = ev.pressed and tab == "area"
	if tab == "world" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for h in _hits:
			if h.size() > 2 and h[0].distance_to(ev.position) < 44.0 and can_travel(h[2]):
				_ft_sel = h[2]
				_travel(h[2])
				return
	if ev is InputEventMouseMotion:
		if _drag and tab == "area":
			cv_to = _clamp_cv(cv_to - ev.relative / (_base_scale() * zoom_to), zoom_to)
			cv = cv_to
			tip.visible = false
			return
		var best := ""
		var bd := 16.0 if tab == "area" else 44.0
		var key := ""
		for h in _hits:
			var d: float = h[0].distance_to(ev.position)
			if d < bd and h[1] != "":
				bd = d
				best = h[1]
				key = h[2] if h.size() > 2 else ""
		if tab == "world" and key != "" and can_travel(key) and travel_ok():
			if _ft_sel != key:
				UITheme.play("move")
			_ft_sel = key
			best += "  ·  click to travel"
		tip.visible = best != ""
		if best != "":
			tip_lbl.text = best
			tip.reset_size()
			tip.position = box.position + ev.position + Vector2(16, -34)
			if tip.position.x + tip.size.x > W - 10:
				tip.position.x = box.position.x + ev.position.x - tip.size.x - 16

func _input(ev: InputEvent) -> void:
	if MenuUI.stack.is_empty() or MenuUI.stack.back() != self or _closing:
		return
	if Engine.get_process_frames() - _opened_at < 2:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and not box.get_global_rect().has_point(ev.position):
		close()   # right-click outside the map = back, like every other screen
		get_viewport().set_input_as_handled()
		return
	if not ev.is_pressed() or ev.is_echo() or ev is InputEventMouse:
		return
	if ev.is_action_pressed("map") or ev.is_action_pressed("party_menu") or ev.is_action_pressed("pause") or ev.is_action_pressed("ui_cancel") \
			or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B):
		close()
	elif tab == "area" and ev is InputEventKey and ev.physical_keycode in [KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		_zoom_at(box.size * 0.5, 1.25 if ev.physical_keycode in [KEY_EQUAL, KEY_KP_ADD] else 0.8)
	elif tab == "area" and ev is InputEventKey and ev.physical_keycode == KEY_C:
		zoom_to = maxf(zoom_to, 2.2)
		cv_to = _clamp_cv(_center_on_you(), zoom_to)
		UITheme.play("move")
	elif tab == "world" and travel_ok() and not travel_targets().is_empty() and (ev.is_action_pressed("ui_up") or ev.is_action_pressed("ui_down") \
			or (ev is InputEventKey and ev.physical_keycode in [KEY_W, KEY_S])):
		var t := travel_targets()
		var i := t.find(_ft_sel)
		var down: bool = ev.is_action_pressed("ui_down") or (ev is InputEventKey and ev.physical_keycode == KEY_S)
		_ft_sel = t[posmod(i + (1 if down else -1), t.size()) if i >= 0 else 0]
		UITheme.key_nav()
		UITheme.play("move")
	elif tab == "world" and _ft_sel != "" and ((ev is InputEventKey and ev.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_F]) \
			or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_X)):
		_travel(_ft_sel)
	elif ev.is_action_pressed("switch") or ev.is_action_pressed("interact") or ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right") \
			or (ev is InputEventKey and ev.physical_keycode in [KEY_E, KEY_Q]) \
			or (ev is InputEventJoypadButton and ev.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
		_set_tab("world" if tab == "area" else "area")
		UITheme.play("page")
	get_viewport().set_input_as_handled()

func close() -> void:
	if not is_inside_tree() or _closing:
		return
	_closing = true
	MenuUI.stack.erase(self)
	UITheme.play("back")
	closed.emit()
	UITheme.fade_free(self)

func _exit_tree() -> void:
	MenuUI.stack.erase(self)

# ---------------------------------------------------------------- helpers
func _box(bg: Color, border: Color, w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.draw_center = bg.a > 0.0
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(radius)
	return sb
