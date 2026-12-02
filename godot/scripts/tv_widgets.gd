# TvWidgets (TV redesign, Ebain 12/01: "make the TV UI amazing looking like the remote and everything"):
# the drawn bits of the Cave TV set, all code, no image files: 7-segment LCD digits, the speaker grille, the knobs,
# the cabinet (wood + bevel, rounded) and the screen glass. cave_tv.gd builds the set out of these.
class_name TvWidgets
extends RefCounted


## 7-segment LCD readout ("076", "1:02"). Unlit segments show faintly, like a real LCD.
class SevenSeg:
	extends Control
	var text := "000":
		set(v):
			text = v
			queue_redraw()
	var on_color := Color("#7dff9a")
	var off_color := Color(0.49, 1.0, 0.6, 0.08)
	var digit_w := 18.0
	var gap := 5.0
	var thick := 3.4
	const SEG := {   # a b c d e f g
		"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc",
		"8": "abcdefg", "9": "abcdfg", "-": "g", " ": "", "A": "abcefg", "P": "abefg", "L": "fed", "U": "bcdef",
		"S": "afgcd", "E": "afged", "F": "afge", "O": "abcdef", "N": "abcef", "H": "bcefg", "R": "eg", "C": "afed",
	}

	func _get_minimum_size() -> Vector2:
		var w := 0.0
		for ch in text:
			w += (digit_w * 0.35 if ch == ":" or ch == "." else digit_w) + gap
		return Vector2(w, digit_w * 1.9)

	func _draw() -> void:
		var h := size.y
		var x := (size.x - _get_minimum_size().x) * 0.5
		for ch in text:
			if ch == ":" or ch == ".":
				var r := thick * 0.6
				if ch == ":":
					draw_circle(Vector2(x + digit_w * 0.17, h * 0.33), r, on_color)
				draw_circle(Vector2(x + digit_w * 0.17, h * 0.72), r, on_color)
				x += digit_w * 0.35 + gap
				continue
			var lit: String = SEG.get(ch.to_upper(), "")
			for s in "abcdefg":
				_seg(s, x, h, on_color if lit.contains(s) else off_color)
			x += digit_w + gap

	func _seg(s: String, x: float, h: float, c: Color) -> void:
		var w := digit_w
		var t := thick
		var m := h * 0.5
		var sk := 0.1 * w   # a little italic lean, like a real LCD
		var a: Vector2
		var b: Vector2
		match s:
			"a": a = Vector2(x + t, t * 0.5); b = Vector2(x + w - t, t * 0.5)
			"g": a = Vector2(x + t, m); b = Vector2(x + w - t, m)
			"d": a = Vector2(x + t, h - t * 0.5); b = Vector2(x + w - t, h - t * 0.5)
			"f": a = Vector2(x + t * 0.5, t); b = Vector2(x + t * 0.5, m - t * 0.6)
			"b": a = Vector2(x + w - t * 0.5, t); b = Vector2(x + w - t * 0.5, m - t * 0.6)
			"e": a = Vector2(x + t * 0.5, m + t * 0.6); b = Vector2(x + t * 0.5, h - t)
			"c": a = Vector2(x + w - t * 0.5, m + t * 0.6); b = Vector2(x + w - t * 0.5, h - t)
		a.x += sk * (1.0 - a.y / h)
		b.x += sk * (1.0 - b.y / h)
		var dir := (b - a).normalized()
		var n := Vector2(-dir.y, dir.x) * t * 0.5
		var tip := dir * t * 0.5
		draw_colored_polygon(PackedVector2Array([a, a + n + tip, b + n - tip, b, b - n - tip, a - n + tip]), c)


## Round holes in a dark plate: the TV's speaker.
class Grille:
	extends Control
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141110"))
		var step := 9.0
		var r := 2.4
		var y := step * 0.7
		var row := 0
		while y < size.y - 3.0:
			var x := step * (0.7 if row % 2 == 0 else 1.2)
			while x < size.x - 3.0:
				draw_circle(Vector2(x, y), r, Color("#050404"))
				draw_circle(Vector2(x - 0.6, y - 0.6), r * 0.45, Color(1, 1, 1, 0.04))
				x += step
			y += step * 0.86
			row += 1


## A chunky chrome-ringed knob with a pointer; `value` 0..1 turns it through 270°.
class Knob:
	extends Control
	var value := 0.0:
		set(v):
			value = v
			queue_redraw()
	var label := ""
	func _draw() -> void:
		var c := size * 0.5 - Vector2(0, 6)
		var r := minf(size.x, size.y - 14.0) * 0.5 - 2.0
		draw_circle(c + Vector2(0, 3), r + 2, Color(0, 0, 0, 0.55))      # shadow
		draw_circle(c, r + 2, Color("#b8a27a"))                           # brass ring
		draw_circle(c, r, Color("#2a2420"))
		for i in 24:   # grip ridges
			var a := TAU * i / 24.0
			draw_line(c + Vector2.from_angle(a) * (r - 4.0), c + Vector2.from_angle(a) * r, Color("#3d3530"), 2.0)
		draw_circle(c - Vector2(r, r) * 0.18, r * 0.62, Color("#332c27"))
		var ang := deg_to_rad(135.0 + value * 270.0)
		draw_line(c, c + Vector2.from_angle(ang) * (r - 5.0), Color("#f2e6c8"), 3.0, true)
		if label != "":
			var f := ThemeDB.fallback_font
			var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(f, Vector2(size.x * 0.5 - w * 0.5, size.y - 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#c9b27c"))


const CABINET_SHADER := """
shader_type canvas_item;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 px = vec2(900.0, 560.0);
uniform float radius = 30.0;
uniform vec4 tint : source_color = vec4(0.50, 0.33, 0.22, 1.0);
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * px;
	float d = box(p, px * 0.5, radius);
	if (d > 0.0) discard;
	vec3 w = texture(wood, UV * vec2(px.x / 512.0, px.y / 512.0 * 0.35)).rgb * tint.rgb * 1.25;
	float edge = clamp(-d / 14.0, 0.0, 1.0);
	float lit = smoothstep(0.0, 1.0, edge) ;
	vec3 col = w * (0.55 + 0.45 * lit);
	col += vec3(0.25, 0.18, 0.1) * (1.0 - smoothstep(0.0, 3.0, -d)) * step(p.y, 0.0);   // top edge catch-light
	col *= 0.86 + 0.14 * (1.0 - UV.y);
	COLOR = vec4(col, 1.0);
}
"""

const GLASS_SHADER := """
shader_type canvas_item;
uniform vec2 px = vec2(800.0, 450.0);
uniform float radius = 22.0;
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * px;
	float d = box(p, px * 0.5, radius);
	vec2 uv = UV - 0.5;
	float bulge = dot(uv, uv);
	float a = smoothstep(-26.0, 0.0, d) * 0.85;                       // dark rounded tube corners
	a += smoothstep(0.08, 0.5, bulge) * 0.35;                         // edge falloff (curved glass)
	float sheen = smoothstep(0.32, 0.0, length(UV - vec2(0.28, 0.12))) * 0.10;   // a soft reflection, top left
	float dark = clamp(a, 0.0, 1.0);
	float al = dark + sheen * (1.0 - dark);
	COLOR = vec4(vec3(sheen * (1.0 - dark) / max(al, 0.001)), al);
	if (d > 0.0) COLOR = vec4(0.0, 0.0, 0.0, 1.0);
}
"""

static func shader_rect(code: String) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	r.material = m
	return r

## Keep a shader's px uniform in step with the control's size (radius etc. stay in pixels).
static func track_size(r: Control) -> void:
	var upd := func():
		if r.material:
			(r.material as ShaderMaterial).set_shader_parameter("px", r.size)
	r.resized.connect(upd)
	upd.call()

static func mono_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Menlo", "monospace"])
	return f
