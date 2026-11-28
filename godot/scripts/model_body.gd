# ModelBody (Ebain 11/28): a static (unrigged) 3D model standing in for a Unit's billboard card, e.g. the WanGP
# Diddy Chud Giant. The card stays (hidden) so every script that poke u.sprite keeps working: fight moves
# (meta "attacking"), pose pictures and knock-overs still show the 2D art. The model copies the card's scale,
# hop height, tint + fade (meta "tint"), and turns to face the party leader.
#   ModelBody.attach(giant, "giant_standing", 7.0)
class_name ModelBody
extends Node3D

var unit: Unit
var model: Node3D
var _mats: Array = []      # [MeshInstance3D, surface, copy of its material] for fades + tints
var _faded := false        # an override is on

static func attach(u: Unit, id: String, height: float) -> ModelBody:
	var b := ModelBody.new()
	b.name = "ModelBody"
	b.unit = u
	u.add_child(b)
	b.model = Models.wangp(b, id, Vector3.ZERO, 0.0, height)
	u.sprite.visible = false
	return b

func _process(delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var s := unit.sprite
	var knocked := s.billboard == BaseMaterial3D.BILLBOARD_DISABLED and absf(s.rotation.z) > 0.6
	var use_2d: bool = unit.has_meta("attacking") or unit.views.get("front") != unit.base_tex or knocked
	s.visible = use_2d
	visible = not use_2d
	if use_2d:
		return
	position.y = s.position.y if s.position.y > 0.1 else 0.0
	scale = s.scale
	var tint: Color = unit.get_meta("tint") if unit.has_meta("tint") else Color.WHITE
	_set_tint(Color(tint.r, tint.g, tint.b, s.modulate.a))
	# face the party leader (or the camera side, +Z, when there is none)
	var lv := get_tree().current_scene
	var target := global_position + Vector3(0, 0, 1)
	if unit.has_meta("fight_face"):
		target = global_position + (unit.get_meta("fight_face") as Vector3)
	elif lv and lv.get("leader") is Node3D and lv.leader != unit:
		target = (lv.leader as Node3D).global_position
	var d := target - global_position
	if Vector2(d.x, d.z).length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clampf(delta * 3.0, 0.0, 1.0))

func _set_tint(c: Color) -> void:
	var plain := c.is_equal_approx(Color.WHITE)
	if plain and not _faded:
		return
	if _mats.is_empty():
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var src := (mi as MeshInstance3D).get_active_material(i)
				if src is BaseMaterial3D:
					_mats.append([mi, i, src.duplicate()])
	_faded = not plain
	for m in _mats:
		var dup: BaseMaterial3D = m[2]
		if plain:
			(m[0] as MeshInstance3D).set_surface_override_material(m[1], null)
			continue
		dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if c.a < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
		dup.albedo_color = c
		(m[0] as MeshInstance3D).set_surface_override_material(m[1], dup)
