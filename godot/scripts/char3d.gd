# A rigged 3D body for one of the trio (Meshy model, Mixamo skeleton, clips baked into the GLB), used for
# walking around: stand / walk / run, idle clip after 15 s still. Unit creates one when res://assets/characters3d/<id>.glb exists.
# Fights and posed moments stay on the original 2D art (Asar's call): Unit swaps back to the billboard then.
extends Node3D
class_name Char3D

const DIR := "res://assets/characters3d/%s.glb"
const BLEND := 0.18
const RUN_SPEED := 5.2     # flat m/s above which the run clip plays
const IDLE_GAP := 5.0       # seconds standing still between idle plays
const IDLE_AFTER := 15.0   # seconds standing still before the idle clip starts (Asar); until then: hold still

# Clip names as Meshy exported them (same for all three).
const CLIPS := { "idle": "Idle", "walk": "Walking", "run": "Running", "down": "dying_backwards", "sit": "Chair_Sit_Idle_M" }
# "down" (falling over backward) is only in Skorn's GLB: the others borrow it from him (_borrow_down, Asar 11/30), so
# Lykor and Xylo fall in 3D too (the camp tent nap, landing face-down in the rat cave).

var id := ""
var model: Node3D
var anim: AnimationPlayer
var clips := {}             # role → clip present in this GLB
var _mats: Array[ShaderMaterial] = []   # the graded look (shaders/char_grade.gdshader), one copy per body
const GRADE := preload("res://shaders/char_grade.gdshader")
var _fill := Color(-1, 0, 0)
var _walk_ref := 1.5        # m/s the walk clip covers at speed 1 (scaled with the body)
var _run_ref := 4.2
var _still := 0.0           # seconds since we last moved
var down := false           # lying on the ground (fell over); locomotion waits
var sitting := false        # sitting (throne); locomotion waits
var _skel: Skeleton3D

static func has_model(_id: String) -> bool:
	return ResourceLoader.exists(DIR % _id)

func setup(_id: String, height: float) -> void:
	id = _id
	name = "Char3D"
	model = (load(DIR % _id) as PackedScene).instantiate()
	add_child(model)
	# Scale to the unit's height (Meshy exports ~1.7 m tall, feet at 0).
	var s := height / maxf(_bounds(model).size.y, 0.1)
	model.scale = Vector3.ONE * s
	_walk_ref *= s / 1.12
	_run_ref *= s / 1.12
	for m: MeshInstance3D in _meshes(model):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Swap Meshy's material for the graded one (same textures; darker, more contrast, rim light; Asar 11/25).
		# Own copy per body so set_fill() tints this body only.
		for i in m.mesh.get_surface_count():
			var mat: Material = m.get_active_material(i)
			if mat is StandardMaterial3D:
				var mm := ShaderMaterial.new()
				mm.shader = GRADE
				mm.set_shader_parameter("albedo_tex", mat.albedo_texture)
				mm.set_shader_parameter("normal_tex", mat.normal_texture)
				mm.set_shader_parameter("has_normal", mat.normal_enabled and mat.normal_texture != null)
				mm.set_shader_parameter("orm_tex", mat.roughness_texture)
				m.set_surface_override_material(i, mm)
				_mats.append(mm)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	_skel = sks[0] if not sks.is_empty() else null
	anim = _find_anim(model)
	if anim == null:
		push_warning("Char3D %s: no AnimationPlayer in the GLB" % _id)
		return
	if not (CLIPS["down"] in anim.get_animation_list()):
		_borrow_down()
	var have := anim.get_animation_list()
	for role in CLIPS:
		if CLIPS[role] in have:
			clips[role] = CLIPS[role]
			anim.get_animation(CLIPS[role]).loop_mode = Animation.LOOP_NONE if role == "down" else Animation.LOOP_LINEAR
	if clips.has("idle"):   # start standing still (no idle motion at launch)
		anim.play(clips["idle"])
		anim.seek(0.0, true)
		anim.speed_scale = 0.0

# Every frame from Unit.drive(): turn toward the way we're going, pick idle / walk / run, match the pace.
func locomote(vel: Vector3, delta: float, can_idle := true) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	var spd := flat.length()
	if spd > 0.4:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), clampf(delta * 12.0, 0.0, 1.0))
	if anim == null or down or sitting:
		return
	if spd > 0.4:
		_still = 0.0
	if spd > RUN_SPEED and clips.has("run"):
		_loop("run", clampf(spd / _run_ref, 0.7, 1.8))
	elif spd > 0.4:
		_loop("walk", clampf(spd / _walk_ref, 0.6, 2.2))
	else:
		_still += delta
		if not can_idle and _still > BLEND:
			# Dialogue / cutscene: hold still. A play already running finishes first, then the timer waits at the
			# start, so the 15 s only counts while you can walk (Asar 11/25).
			var length := anim.get_animation(clips["idle"]).length if clips.has("idle") else 0.0
			if _still < IDLE_AFTER or fmod(_still - IDLE_AFTER, length + IDLE_GAP) >= length:
				_still = BLEND + 0.01
		_stand(_still)

# Sitting (Lykor on the throne, Skorn as king): the GLB's "Chair_Sit_Idle_Male" clip when it has one;
# otherwise a sit pose built from the standing pose (freeze Idle's first frame, bend hips/knees/elbows).
# Angles are degrees around each bone's own axes, tuned by eye on the Meshy (Mixamo) skeleton.
const SIT_BONES := {
	"mixamorig_LeftUpLeg": Vector3(-88, 0, 0), "mixamorig_RightUpLeg": Vector3(-88, 0, 0),
	"mixamorig_LeftLeg": Vector3(88, 0, 0), "mixamorig_RightLeg": Vector3(88, 0, 0),
	"mixamorig_LeftForeArm": Vector3(0, 0, 0), "mixamorig_RightForeArm": Vector3(0, 0, 0),
}
func set_sitting(on: bool) -> void:
	if on == sitting or anim == null:
		return
	sitting = on
	if on:
		if clips.has("sit"):
			anim.play(clips["sit"], 0.25)
			anim.speed_scale = 1.0
		elif _skel:
			anim.play(clips.get("idle", ""))
			anim.seek(0.0, true)
			anim.active = false   # mixer off so the bent bones stay put
			for b in SIT_BONES:
				var i := _skel.find_bone(b)
				if i >= 0:
					_skel.set_bone_pose_rotation(i, _skel.get_bone_pose_rotation(i) * Quaternion.from_euler(SIT_BONES[b] * (PI / 180.0)))
	else:
		anim.active = true
		_still = 0.0
		anim.play(clips["idle"], 0.25)
		anim.seek(0.0, true)
		anim.speed_scale = 1.0

# Lykor's and Xylo's GLBs have no fall clip, but all three share the same Mixamo skeleton (mixamorig_* bones under
# SmartRigArmature/Skeleton3D), so Skorn's "dying_backwards" plays on them as is. Only the hips' position track is
# shifted by the difference in hip rest positions (Xylo's hips sit further back), so they don't slide when it starts.
static var _down_src: Animation = null
static var _down_hips_rest := Vector3.ZERO

func _borrow_down() -> void:
	if _down_src == null:
		var p := DIR % "skorn"
		if id == "skorn" or not ResourceLoader.exists(p):
			return
		var src: Node = (load(p) as PackedScene).instantiate()
		var aps := src.find_children("*", "AnimationPlayer", true, false)
		var sks := src.find_children("*", "Skeleton3D", true, false)
		if not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation(CLIPS["down"]):
			_down_src = (aps[0] as AnimationPlayer).get_animation(CLIPS["down"]).duplicate(true)
			if not sks.is_empty():
				var hb := (sks[0] as Skeleton3D).find_bone("mixamorig_Hips")
				if hb >= 0:
					_down_hips_rest = (sks[0] as Skeleton3D).get_bone_rest(hb).origin
		src.free()
		if _down_src == null:
			return
	var a: Animation = _down_src.duplicate(true)
	if _skel:
		var hb := _skel.find_bone("mixamorig_Hips")
		var delta := (_skel.get_bone_rest(hb).origin - _down_hips_rest) if hb >= 0 else Vector3.ZERO
		for t in a.get_track_count():
			var path := str(a.track_get_path(t))
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D and path.ends_with(":mixamorig_Hips"):
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + delta)
			elif _skel.find_bone(path.get_slice(":", 1)) < 0 and path.contains(":"):
				a.track_set_enabled(t, false)   # a bone this body doesn't have
	var lib: AnimationLibrary = anim.get_animation_library("") if anim.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		anim.add_animation_library("", lib)
	lib.add_animation(CLIPS["down"], a)

func can_fall() -> bool:
	return clips.has("down")

# level.knock() → fall over backward and stay down; unknock → stand back up. instant = already lying there
# (e.g. the camp reloading in the morning with Skorn still face-down).
func set_down(on: bool, instant := false) -> void:
	if on == down or not clips.has("down"):
		return
	down = on
	if on:
		anim.play(clips["down"], 0.1)
		anim.speed_scale = 1.0
		if instant:
			anim.seek(anim.current_animation_length, true)
	else:
		# Blend back to standing within BLEND: _stand() freezes the player (speed 0) after BLEND seconds, and a
		# longer cross-fade froze halfway, leaving Skorn half-fallen until he walked (Asar 11/28).
		_still = 0.0
		anim.play(clips["idle"], BLEND * 0.9)
		anim.seek(0.0, true)
		anim.speed_scale = 1.0

# Standing: blend into the idle clip's first pose and hold it still; after IDLE_AFTER seconds play it once every IDLE_GAP seconds.
func _stand(t: float) -> void:
	if not clips.has("idle"):
		return
	if anim.current_animation != clips["idle"]:
		anim.play(clips["idle"], BLEND)
		anim.seek(0.0, true)
		anim.speed_scale = 1.0
	if t > BLEND:
		anim.speed_scale = 0.0   # blend from walking is done: freeze on the standing pose
	if t >= IDLE_AFTER:
		# Idle plays once, then 5 s standing still, then again (Asar 11/25). The clip starts and ends on the
		# standing pose, so the pauses don't pop.
		var length := anim.get_animation(clips["idle"]).length
		var k := fmod(t - IDLE_AFTER, length + IDLE_GAP)
		anim.seek(k if k < length else 0.0, true)

# The billboards get lit by level.light_at() (campfire, moon, torches) instead of real lights, and night
# scenes are tuned for that. Unit passes that colour in night areas as a soft glow of the model's own
# texture so the 3D trio isn't a black shape away from the fire (Color.BLACK = off, used in daylight).
const FILL := 0.4   # (was 0.18 before the darker grade, Asar 11/25)
func set_fill(c: Color) -> void:
	if c.is_equal_approx(_fill):
		return
	_fill = c
	var e := Color(c.r * FILL, c.g * FILL, c.b * FILL)
	for mm in _mats:
		mm.set_shader_parameter("fill", Vector3(e.r, e.g, e.b))

func _loop(role: String, spd := 1.0) -> void:
	if not clips.has(role):
		return
	if anim.current_animation != clips[role]:
		anim.play(clips[role], BLEND)
	anim.speed_scale = spd

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null

func _meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out

func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in _meshes(n):
		box = m.get_aabb() if first else box.merge(m.get_aabb())
		first = false
	return box
