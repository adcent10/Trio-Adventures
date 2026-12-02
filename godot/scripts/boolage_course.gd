# Boolage Mode driving course (Ebain 12/02, option C): a dirt race track loop with a stunt park in the middle, just
# south of the spot (follow the dirt road). Goblin-built: tire-stack walls outside, hay bales round the infield,
# floodlights (it's night), goblins in the stands. Name on the arch is DRAFT.
#
# Laps: drive the F80 through the START arch, hit the east, south and west sides of the loop, back through the arch =
# a lap. Timer top-centre while you're at the course in the car; best lap saved in user://boolage_course.cfg (Boolage
# never saves the run, so it lives outside it). On foot nothing counts.
# Stunt park (enter through the two gaps on the infield's north side): the big jump (kicker + gap + landing), a small
# kicker, a cone slalom (cones fly when you hit them, come back later) and a tire donut circle.
# Jumps: the kicker's lip gives the driver a launch (KICKS); car_drive.gd keeps the car at the driver's height.
#
# Test: BOOLAGE_TOUR=1 on boolage.tscn (headless) also runs the course: a jump and a timed lap.
extends Node3D
class_name BoolageCourse

const C := Vector3(0, 0, 74)          # middle of the course
const OUT := Vector2(34, 22)          # outer wall half size (x, z)
const IN := Vector2(20, 10)           # infield (hay bales) half size
const OUT_R := 9.0                    # corner rounding
const IN_R := 4.0
const ENTRY := Vector2(-8.5, -0.5)    # gap in the outer north wall (x from, x to): the road comes in here
const INFIELD_GAPS := [Vector2(-16.5, -11.0), Vector2(11.0, 16.5)]   # gaps in the infield's north side
const START_X := 8.0                  # the START/FINISH arch across the north straight
const RECT := Rect2(-40, 46, 80, 56)  # the whole course (trees/mounds stay out, dirt painted)
const SAVE := "user://boolage_course.cfg"
const NAME := "CHUDMOOR SPEEDWAY"     # DRAFT (Ebain names it)
const BIG_JUMP := { "from": Vector3(-13, 0, 74), "len": 6.0, "w": 4.6, "h": 1.5, "gap": 6.0, "land": 8.0 }
const SMALL_KICK := { "from": Vector3(9, 0, 70), "len": 3.5, "w": 3.2, "h": 0.7 }
const DONUT := Vector3(12.5, 0, 78.0)

var lv: Level
var kicks: Array = []                 # [{ lip: Vector3, dir: Vector3, w, vy }]: launch when you cross a kicker's lip
var cones: Array = []                 # [{ node, home, down_t }]
var fans: Array = []                  # [Sprite3D, phase]
var hud: Label
var lap_t := -1.0                     # running lap time (-1 = not started)
var visited := {}
var in_start := false
var best := 0.0
var last := 0.0
var laps := 0
var _cheer := 0.0
var _kick_cd := 0.0

static func build(level: Level) -> BoolageCourse:
	var c := BoolageCourse.new()
	c.name = "Course"
	level.add_child(c)
	c.lv = level
	c._build()
	return c

func _build() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		best = float(cf.get_value("course", "best", 0.0))
	_walls(OUT, OUT_R, [ENTRY], true)
	_walls(IN, IN_R, INFIELD_GAPS, false)
	_arch()
	_lights()
	_stands()
	_ramp_line(BIG_JUMP, true)
	_ramp_line(SMALL_KICK, false)
	_slalom()
	_donut()
	_build_hud()

# ---------------------------------------------------------------- walls
# A rounded rectangle round C, cut into ~1.6 m pieces: collision boxes + tire stacks (outer) or hay bales (inner).
# Pieces on the north side inside one of `gaps` (x ranges) are left out.
func _loop_pts(half: Vector2, r: float, step: float) -> Array:
	var pts := []
	var corners := [Vector2(half.x - r, half.y - r), Vector2(-(half.x - r), half.y - r), Vector2(-(half.x - r), -(half.y - r)), Vector2(half.x - r, -(half.y - r))]
	var start_a := [0.0, PI * 0.5, PI, PI * 1.5]
	for k in 4:
		var c: Vector2 = corners[k]
		var arc_n := maxi(2, int(ceil(r * PI * 0.5 / step)))
		for i in arc_n + 1:
			var a: float = start_a[k] + PI * 0.5 * i / arc_n
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		var nxt: Vector2 = corners[(k + 1) % 4]
		var a2: float = start_a[(k + 1) % 4]
		var from: Vector2 = pts[-1]
		var to: Vector2 = nxt + Vector2(cos(a2), sin(a2)) * r
		var n := int(floor(from.distance_to(to) / step))
		for i in range(1, n):
			pts.append(from.lerp(to, float(i) / n))
	return pts

func _walls(half: Vector2, r: float, gaps: Array, tires: bool) -> void:
	var pts := _loop_pts(half, r, 1.6 if tires else 1.3)
	var xf := []
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var mid := (a + b) * 0.5
		var cut := false
		if mid.y < -half.y + 1.0:   # north side (z smaller)
			for g in gaps:
				if mid.x > g.x and mid.x < g.y:
					cut = true
		if cut:
			continue
		var d := b - a
		var yaw := atan2(d.x, d.y)
		var p := C + Vector3(mid.x, 0, mid.y)
		Util.static_box(lv, p + Vector3(0, 0.5, 0), Vector3(0.7, 1.0, d.length() + 0.05), yaw)
		xf.append([p, yaw])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var mi := MultiMeshInstance3D.new()
	if tires:   # two tires per stack
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.42
		tm.rings = 16
		tm.ring_segments = 8
		mm.mesh = tm
		mi.material_override = Util.mat(Color(0.08, 0.08, 0.09), 0.85)
		mm.instance_count = xf.size() * 2
		for i in xf.size():
			for k in 2:
				var t := Transform3D(Basis(Vector3.UP, xf[i][1] + k * 0.7), xf[i][0] + Vector3(0, 0.11 + k * 0.22, 0))
				mm.set_instance_transform(i * 2 + k, t)
	else:   # hay bales
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 0.62, 1.25)
		mm.mesh = bm
		mi.material_override = Util.mat(Color(0.86, 0.72, 0.36), 1.0)
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, xf[i][1]), xf[i][0] + Vector3(0, 0.31, 0)))
	mi.multimesh = mm
	lv.add_child(mi)

# ---------------------------------------------------------------- the arch, lights, stands
func _arch() -> void:
	var z0 := C.z - OUT.y + 0.6
	var z1 := C.z - IN.y - 0.6
	var wood := Models.mat("weathered_planks", 1.2, Color(0.95, 0.85, 0.72))
	for z in [z0, z1]:
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.2
		cm.height = 5.2
		pole.mesh = cm
		pole.material_override = wood
		lv.add_child(pole)
		pole.global_position = Vector3(START_X, 2.6, z)
		Util.static_cyl(lv, Vector3(START_X, 0, z), 0.25, 3.0)
	# the checkered banner (generated) across the top
	var img := Image.create(16, 2, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 2:
			img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color(0.05, 0.05, 0.05))
	var tex := ImageTexture.create_from_image(img)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(z1 - z0, 0.9)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.25
	q.material_override = m
	lv.add_child(q)
	q.global_position = Vector3(START_X, 4.7, (z0 + z1) * 0.5)
	q.rotation.y = PI * 0.5
	for side in [1.0, -1.0]:   # one name per side (a double-sided label reads mirrored from the back)
		var l := Label3D.new()
		l.text = NAME
		l.font_size = 72
		l.pixel_size = 0.012
		l.outline_size = 14
		l.modulate = Color("#ffcf6a")
		lv.add_child(l)
		l.global_position = Vector3(START_X + 0.06 * side, 5.55, (z0 + z1) * 0.5)
		l.rotation.y = PI * 0.5 * side
	# the painted start line on the dirt
	var line := MeshInstance3D.new()
	var lm := QuadMesh.new()
	lm.size = Vector2(z1 - z0, 0.8)
	line.mesh = lm
	var lmat := m.duplicate()
	lmat.emission_energy_multiplier = 0.1
	line.material_override = lmat
	lv.add_child(line)
	line.global_position = Vector3(START_X, 0.03, (z0 + z1) * 0.5)
	line.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)

func _lights() -> void:
	var spots := [Vector2(-OUT.x - 2, -OUT.y + 6), Vector2(0, -OUT.y - 2.5), Vector2(OUT.x + 2, -OUT.y + 6),
		Vector2(-OUT.x - 2, OUT.y - 6), Vector2(0, OUT.y + 2.5), Vector2(OUT.x + 2, OUT.y - 6)]
	var metal := Util.mat(Color(0.35, 0.36, 0.38), 0.5)
	var lamp := Util.mat(Color(1.0, 0.95, 0.8))
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.93, 0.75)
	lamp.emission_energy_multiplier = 4.0
	for s in spots:
		var p: Vector3 = C + Vector3(s.x, 0, s.y)
		var pole := CylinderMesh.new()
		pole.top_radius = 0.12
		pole.bottom_radius = 0.18
		pole.height = 9.0
		Util.add_mesh(lv, pole, metal, p + Vector3(0, 4.5, 0))
		var head := BoxMesh.new()
		head.size = Vector3(1.6, 0.5, 0.5)
		var to_c := (C - p)
		Util.add_mesh(lv, head, lamp, p + Vector3(0, 9.1, 0), Vector3(0.5, atan2(to_c.x, to_c.z), 0))
		Util.static_cyl(lv, p, 0.25, 3.0)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.92, 0.78)
		o.light_energy = 2.2
		o.omni_range = 34.0
		o.omni_attenuation = 0.8
		o.shadow_enabled = false
		lv.add_child(o)
		o.global_position = p + to_c.normalized() * 3.0 + Vector3(0, 8.5, 0)

func _stands() -> void:   # bleachers outside the north wall, west of the road, goblins on them
	var wood := Models.mat("weathered_planks", 1.2, Color(0.95, 0.85, 0.72))
	var x0 := -27.0
	var x1 := -12.0
	var zf := C.z - OUT.y - 2.2   # front row, just outside the tires
	for k in 3:
		var bm := BoxMesh.new()
		bm.size = Vector3(x1 - x0, 0.45 + k * 0.45, 1.1)
		Util.add_mesh(lv, bm, wood, Vector3((x0 + x1) * 0.5, bm.size.y * 0.5, zf - k * 1.1))
	Util.static_box(lv, Vector3((x0 + x1) * 0.5, 0.7, zf - 1.1), Vector3(x1 - x0, 1.4, 3.4))
	var arts := ["goblin", "goblin_joy", "goblin_worship", "goblin_joy"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 6767
	for i in 14:
		var path := "res://assets/characters/%s.png" % arts[i % arts.size()]
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite3D.new()
		s.texture = load(path)
		s.pixel_size = 1.15 / float(s.texture.get_height())
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.shaded = false
		lv.add_child(s)
		var row := i % 3
		s.global_position = Vector3(rng.randf_range(x0 + 0.8, x1 - 0.8), 0.45 + row * 0.45 + 0.58, zf - row * 1.1)
		fans.append([s, rng.randf() * TAU, s.global_position.y])

# ---------------------------------------------------------------- stunts
# A wedge rising along +x from `from` (its low edge) over `len` to height `h`, `w` wide. Collision = the same prism.
func _wedge(from: Vector3, length: float, w: float, h: float, down := false) -> void:
	var a := Vector3(0, 0, -w * 0.5)
	var b := Vector3(0, 0, w * 0.5)
	var top_x := 0.0 if down else length
	var verts := PackedVector3Array([a, b, Vector3(length, 0, -w * 0.5), Vector3(length, 0, w * 0.5),
		Vector3(top_x, h, -w * 0.5), Vector3(top_x, h, w * 0.5)])
	var shape := ConvexPolygonShape3D.new()
	shape.points = verts
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	lv.add_child(body)
	body.global_position = from
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := []
	if down:   # tall end at the start: slope from (0,h) down to (len,0)
		tris = [[4, 5, 3], [4, 3, 2], [0, 1, 5], [0, 5, 4], [0, 4, 2], [1, 3, 5], [0, 2, 3], [0, 3, 1]]
	else:
		tris = [[0, 1, 5], [0, 5, 4], [2, 4, 5], [2, 5, 3], [0, 4, 2], [1, 3, 5], [0, 2, 3], [0, 3, 1]]
	for t in tris:
		for k in t:
			st.add_vertex(verts[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Models.mat("weathered_planks", 1.0, Color(0.9, 0.78, 0.6))
	(mi.material_override as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	body.add_child(mi)

func _ramp_line(R: Dictionary, landing: bool) -> void:
	var from: Vector3 = R["from"]
	_wedge(from, R["len"], R["w"], R["h"])
	# launch at the lip: more air the bigger the ramp
	kicks.append({ "lip": from + Vector3(R["len"], R["h"], 0), "dir": Vector3.RIGHT, "w": R["w"], "vy": 4.0 + R["h"] * 2.2 })
	if landing:
		var lf := from + Vector3(R["len"] + R["gap"], 0, 0)
		_wedge(lf, R["land"], R["w"], R["h"], true)
		# arrows painted on the gap so you know it's a jump
		for i in 3:
			var cone := _cone_mesh(Color(1.0, 0.45, 0.1))
			lv.add_child(cone)
			cone.global_position = from + Vector3(R["len"] + 1.5 + i * 2.5, 0, -R["w"] * 0.5 - 0.6)

func _cone_mesh(col: Color) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.2
	cm.height = 0.55
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	var m := Util.mat(col, 0.6)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.35
	mi.material_override = m
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.1
	bm.bottom_radius = 0.13
	bm.height = 0.1
	band.mesh = bm
	band.material_override = Util.mat(Color(0.95, 0.95, 0.95), 0.6)
	band.position.y = 0.05
	mi.add_child(band)
	var holder := MeshInstance3D.new()
	holder.add_child(mi)
	mi.position.y = 0.275
	return holder

func _slalom() -> void:
	for i in 8:
		var p := Vector3(-15.0 + i * 2.6, 0, C.z + 6.5 + (0.9 if i % 2 == 0 else -0.9))
		var cone := _cone_mesh(Color(1.0, 0.45, 0.1))
		lv.add_child(cone)
		cone.global_position = p
		cones.append({ "node": cone, "home": p, "down": 0.0 })

func _donut() -> void:   # a ring of tires to spin round
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.42
	var mat := Util.mat(Color(0.08, 0.08, 0.09), 0.85)
	for i in 10:
		var a := i * TAU / 10.0
		Util.add_mesh(lv, tm, mat, DONUT + Vector3(cos(a) * 1.4, 0.11, sin(a) * 1.4))
	Util.static_cyl(lv, DONUT, 1.6, 1.0)

# ---------------------------------------------------------------- HUD + laps
func _build_hud() -> void:
	hud = lv._label("", Vector2.ZERO, 26, Color("#ffe7b0"), 8)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.position = Vector2(-300, 96)   # under the area title
	hud.size = Vector2(600, 40)
	hud.visible = false   # (lv.hud doesn't exist yet during _build_level: _process adds it)

static func fmt(t: float) -> String:
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

func driving() -> bool:
	return lv.car_drive != null and lv.car_drive.driving

func at_course(p: Vector3) -> bool:
	return RECT.has_point(Vector2(p.x, p.z))

func _zone(p: Vector3) -> String:
	var q := Vector2(p.x - C.x, p.z - C.z)
	if absf(p.x - START_X) < 1.6 and q.y < -IN.y and q.y > -OUT.y:
		return "start"
	if q.x > IN.x and absf(q.y) < IN.y:
		return "e"
	if q.y > IN.y and absf(q.x) < 6.0:
		return "s"
	if q.x < -IN.x and absf(q.y) < IN.y:
		return "w"
	return ""

func _process(delta: float) -> void:
	if lv == null or lv.leader == null:
		return
	if hud.get_parent() == null and lv.hud != null:
		lv.hud.add_child(hud)
	var L: Unit = lv.leader
	var p := L.global_position
	_kick_cd = maxf(0.0, _kick_cd - delta)
	for f in fans:   # the crowd bobs (harder right after a lap)
		var s: Sprite3D = f[0]
		s.global_position.y = f[2] + absf(sin(lv.t * (3.0 + _cheer * 6.0) + f[1])) * (0.06 + _cheer * 0.25)
	_cheer = maxf(0.0, _cheer - delta * 0.4)
	_cones(delta, p)
	if driving():
		_kick(L)
	var here := at_course(p) and driving()
	hud.visible = here and not lv.busy
	if not here:
		lap_t = -1.0
		in_start = false
		return
	var z := _zone(p)
	var entering_start := z == "start" and not in_start
	in_start = z == "start"
	if lap_t >= 0.0:
		lap_t += delta
		if z in ["e", "s", "w"]:
			visited[z] = true
	if entering_start:
		if lap_t >= 0.0 and visited.size() == 3 and lap_t > 5.0:
			_lap_done(lap_t)
		lap_t = 0.0
		visited = {}
	var t_txt := fmt(lap_t) if lap_t >= 0.0 else "--:--"
	hud.text = "LAP  %s     BEST  %s%s" % [t_txt, fmt(best) if best > 0.0 else "--:--", "" if lap_t >= 0.0 else "\nDrive through the START arch"] # DRAFT

func _lap_done(t: float) -> void:
	laps += 1
	last = t
	var record := best <= 0.0 or t < best
	if record:
		best = t
		var cf := ConfigFile.new()
		cf.load(SAVE)
		cf.set_value("course", "best", best)
		cf.save(SAVE)
	_cheer = 1.0
	lv.play_sound("sfx_goblin_cheer", -4.0)
	lv.show_toast(("NEW BEST LAP  %s" if record else "LAP  %s") % fmt(t), 2.6) # DRAFT
	if lv.shots_mode:
		print("COURSE LAP ", fmt(t), " best=", fmt(best))

# Crossing a kicker's lip while driving up it: launch (arcade: the capsule gets a vertical kick).
func _kick(L: Unit) -> void:
	if _kick_cd > 0.0:
		return
	for k in kicks:
		var lip: Vector3 = k["lip"]
		var d: Vector3 = k["dir"]
		var rel := L.global_position - lip
		var along := rel.dot(d)
		var v := Vector3(L.velocity.x, 0, L.velocity.z)
		if absf(rel.z) < k["w"] * 0.5 and along > -0.5 and along < 0.4 and v.dot(d) > 5.0 and L.global_position.y > lip.y - 0.5 and L.velocity.y < 1.0:
			L.set_meta("kick_vy", k["vy"])
			_kick_cd = 0.6
			lv.play_sound("f80_skrrt", -10.0, 1.2)
			if lv.shots_mode:
				print("COURSE JUMP vy=", k["vy"])

func _cones(delta: float, p: Vector3) -> void:
	for c in cones:
		var n: Node3D = c["node"]
		if c["down"] > 0.0:
			c["down"] -= delta
			if c["down"] <= 0.0:
				n.global_position = c["home"]
				n.rotation = Vector3.ZERO
				n.visible = true
			continue
		if driving() and Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() < 1.3:
			c["down"] = 8.0
			var away: Vector3 = (n.global_position - p)
			away.y = 0.0
			away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
			var tw := n.create_tween().set_parallel(true)
			tw.tween_property(n, "global_position", n.global_position + away * 6.0 + Vector3(0, 0.0, 0), 0.7).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(k: float): n.global_position.y = sin(k * PI) * 2.2, 0.0, 1.0, 0.7)
			tw.tween_property(n, "rotation", Vector3(randf_range(4, 9), randf_range(2, 6), randf_range(4, 9)), 0.7)
			lv.play_sound("f80_crash", -16.0, 1.6)
