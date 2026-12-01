# MapArt (Ebain 12/01, map overhaul): the maps show the REAL area seen from straight above, painted like a map.
# On entering an area (Level._after_build → MapArt.render(level)) an orthographic camera looks straight down at the
# area once, characters and floating labels hidden from that camera only (render layer 20), into a SubViewport.
# The picture is kept per area for this session (`cache`) and saved to user://maps/<area>.png so the World tab can
# show thumbnails of places you've been. Headless (tests) can't render: has() stays false and the maps fall back to
# the plain shapes in Minimap.draw_terrain.
#   MapArt.get_art(area) -> Texture2D or null       MapArt.rect(area) -> Rect2 (world x/z the picture covers)
#   MapArt.thumb(area) -> Texture2D or null (from disk, for the World tab)
#   MapArt.material(level) -> the painted-map ShaderMaterial (fog + paper + ink edges), see SHADER
class_name MapArt
extends RefCounted

const MARGIN := 16.0         # metres of hills drawn past the walkable area
const MAX_PX := 1024         # long side of the picture
const HIDE_LAYER := 1 << 19  # render layer 20: things the map camera skips
const CAM_Y := 60.0          # low enough that trees/grass (they fade out with distance) still draw

static var cache := {}       # area key -> ImageTexture
static var rects := {}       # area key -> Rect2
static var _thumbs := {}
static var _busy := false

static func has(area: String) -> bool:
	return cache.has(area)

static func get_art(area: String) -> Texture2D:
	return cache.get(area)

static func rect(area: String) -> Rect2:
	return rects.get(area, Rect2())

static func can_render() -> bool:
	return DisplayServer.get_name() != "headless"

# Renders the area from above. Safe to call again (re-renders, e.g. after the village changes).
static func render(level: Node3D) -> void:
	if not can_render() or _busy or not is_instance_valid(level) or not level.is_inside_tree():
		return
	_busy = true
	var area: String = level.area_key()
	var r: Rect2 = level.map_rect()
	var R := r.grow(MARGIN)
	var aspect := R.size.x / maxf(R.size.y, 0.01)
	var px := Vector2i(MAX_PX, maxi(64, int(MAX_PX / aspect))) if aspect >= 1.0 else Vector2i(maxi(64, int(MAX_PX * aspect)), MAX_PX)
	var vp := SubViewport.new()
	vp.size = px
	vp.world_3d = level.get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_2X
	vp.transparent_bg = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = R.size.y
	cam.near = 0.5
	cam.far = CAM_Y + 40.0
	cam.cull_mask = 0xFFFFF & ~HIDE_LAYER
	var env := Environment.new()   # its own light: no fog, no night, no glow, so every area reads clearly
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2c3a24")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f4f1e6")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	cam.environment = env
	vp.add_child(cam)
	level.add_child(vp)
	cam.global_position = Vector3(R.get_center().x, CAM_Y, R.get_center().y)
	cam.rotation = Vector3(-PI / 2.0, 0.0, 0.0)   # straight down: screen up = world -z (north), right = +x
	cam.current = true
	var hidden := _hide_people(level)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_restore(hidden)
	if not is_instance_valid(vp):
		_busy = false
		return
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_busy = false
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	cache[area] = tex
	rects[area] = R
	_save_thumb(area, img)
	if is_instance_valid(level) and level.get("minimap") and is_instance_valid(level.minimap):
		level.minimap.queue_redraw()

# Characters, floating names/signs: move to layer 20 so only the map camera skips them (the game camera sees every layer).
static func _hide_people(level: Node) -> Array:
	var out := []
	var roots: Array = level.find_children("*", "Unit", true, false)
	roots.append_array(level.find_children("*", "Label3D", true, false))
	roots.append_array(level.find_children("*", "GPUParticles3D", true, false))
	roots.append_array(level.find_children("*", "CPUParticles3D", true, false))
	for n in roots:
		var vis: Array = [n] if n is VisualInstance3D else []
		vis.append_array(n.find_children("*", "VisualInstance3D", true, false))
		for v in vis:
			out.append([v, v.layers])
			v.layers = HIDE_LAYER
	return out

static func _restore(hidden: Array) -> void:
	for h in hidden:
		if is_instance_valid(h[0]):
			h[0].layers = h[1]

static func _save_thumb(area: String, img: Image) -> void:
	var t := img.duplicate() as Image
	var s := 256.0 / maxf(t.get_width(), t.get_height())
	t.resize(maxi(8, int(t.get_width() * s)), maxi(8, int(t.get_height() * s)), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("user://maps")
	t.save_png("user://maps/%s.png" % area)
	_thumbs[area] = ImageTexture.create_from_image(t)

static func thumb(area: String) -> Texture2D:
	if _thumbs.has(area):
		return _thumbs[area]
	var p := "user://maps/%s.png" % area
	if not FileAccess.file_exists(p):
		return null
	var img := Image.load_from_file(p)
	if img == null:
		return null
	_thumbs[area] = ImageTexture.create_from_image(img)
	return _thumbs[area]

# ---------------------------------------------------------------- the painted look
# Draw the art with this material on its own CanvasItem (Minimap/MapUI give it a child Control). UV 0..1 covers
# MapArt.rect(area); uniforms say where the walkable area and the fog grid sit inside it.
const SHADER := """
shader_type canvas_item;
uniform sampler2D fog_tex : filter_linear;   // alpha 1 = unexplored (Minimap.fog_texture)
uniform vec4 play_uv = vec4(0.0, 0.0, 1.0, 1.0);   // walkable area inside the art: xy = start, zw = size (uv)
uniform vec2 fog_fill = vec2(1.0);            // how much of the fog texture the walkable area uses
uniform vec2 fog_texel = vec2(0.05);          // one fog cell in fog-texture uv
uniform vec4 fog_col : source_color = vec4(0.08, 0.06, 0.05, 1.0);
uniform vec4 paper : source_color = vec4(0.96, 0.9, 0.76, 1.0);
uniform float paper_mix = 0.18;
uniform float ink = 0.35;
uniform vec2 texel = vec2(0.001);
uniform float t = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += noise(p) * a; p *= 2.03; a *= 0.5; } return v; }
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
vec3 soft(sampler2D tx, vec2 uv, float lod) { return textureLod(tx, uv, lod).rgb; }

void fragment() {
	vec2 uv = UV;
	// paint: a blurred copy smooths grass noise into flat colour, the sharp copy keeps a little detail
	vec3 sharp = texture(TEXTURE, uv).rgb;
	vec3 blur = soft(TEXTURE, uv, 2.2);
	vec3 c = mix(blur, sharp, 0.35);
	// ink only on big shapes (edges of the blurred picture: paths, buildings, tree canopies)
	vec2 o = texel * 3.0;
	float gx = lum(soft(TEXTURE, uv + vec2(o.x, 0), 2.5)) - lum(soft(TEXTURE, uv - vec2(o.x, 0), 2.5));
	float gy = lum(soft(TEXTURE, uv + vec2(0, o.y), 2.5)) - lum(soft(TEXTURE, uv - vec2(0, o.y), 2.5));
	float edge = smoothstep(0.08, 0.2, length(vec2(gx, gy)));
	float l = lum(c);
	c = mix(vec3(l), c, 1.12);                       // a touch more colour
	c = (c - 0.5) * 1.06 + 0.5;                       // and contrast
	c = mix(c, c * paper.rgb * 1.06, paper_mix);      // warmed toward parchment
	c += (fbm(uv * 120.0) - 0.5) * 0.035;             // paper grain
	c = mix(c, c * 0.45, edge * ink);
	// outside the walkable area: the hills, faded back
	vec2 pu = (uv - play_uv.xy) / play_uv.zw;
	float inside = step(0.0, pu.x) * step(0.0, pu.y) * step(pu.x, 1.0) * step(pu.y, 1.0);
	vec2 d2 = max(max(-pu, pu - 1.0), 0.0) * play_uv.zw;
	c = mix(c, mix(vec3(lum(c)), c, 0.55) * 0.66, smoothstep(0.0, 0.04, length(d2)));
	// fog of war: blurred over a few cells, cloudy edges, a slow drift; faint map shows through
	vec2 fu = clamp(pu, 0.0, 1.0) * fog_fill;
	float n = fbm(uv * 11.0 + vec2(t * 0.02, -t * 0.015));
	fu += (vec2(n, fbm(uv * 11.0 + 5.3)) - 0.5) * fog_texel * 2.5;
	float f = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			f += texture(fog_tex, fu + vec2(float(x), float(y)) * fog_texel * 0.7).a;
		}
	}
	f = f / 25.0 * inside;
	float fog = smoothstep(0.3, 0.7, f);
	vec3 mist = mix(fog_col.rgb, vec3(lum(c)) * 0.5 + fog_col.rgb * 0.5, 0.35);
	mist += (n - 0.5) * 0.08;
	c = mix(c, mist, fog * fog_col.a);
	COLOR = vec4(c, COLOR.a);
}
"""

static var _shader: Shader

static func make_material() -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	return m

# Fill in the uniforms for this level's art (call when the fog texture changes, cheap).
static func setup_material(m: ShaderMaterial, level: Node, fog: Texture2D, fog_alpha := 0.88) -> void:
	var area: String = level.area_key()
	var R := rect(area)
	var r: Rect2 = level.map_rect()
	if R.size == Vector2.ZERO:
		return
	m.set_shader_parameter("play_uv", Vector4((r.position.x - R.position.x) / R.size.x, (r.position.y - R.position.y) / R.size.y, r.size.x / R.size.x, r.size.y / R.size.y))
	if fog:
		var g: Vector2i = level.seen_grid()
		var cell: float = level.SEEN_CELL
		m.set_shader_parameter("fog_tex", fog)
		m.set_shader_parameter("fog_fill", Vector2(r.size.x / (g.x * cell), r.size.y / (g.y * cell)))
		m.set_shader_parameter("fog_texel", Vector2(1.0 / maxf(g.x, 1), 1.0 / maxf(g.y, 1)))
	var tex: Texture2D = get_art(area)
	if tex:
		m.set_shader_parameter("texel", Vector2(1.0 / tex.get_width(), 1.0 / tex.get_height()))
	var fc := UITheme.c("bg2")
	m.set_shader_parameter("fog_col", Color(fc.r, fc.g, fc.b, fog_alpha))
