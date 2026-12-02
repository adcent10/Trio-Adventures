# LicensesUI: "Credits & licenses" on the title menu (Ebain 12/02). Every outside source the game uses and its license,
# so the short credits roll can stay short. Scrolls with the wheel or the arrow keys; Esc / E / the button closes.
# To add a source: add a line to SECTIONS (title, [lines]). Keep the CC-BY entries, those need a visible credit.
#   var ui := LicensesUI.open(parent)   (then: await ui.closed)
class_name LicensesUI
extends Control

signal closed

const W := 900.0
const H := 620.0
const GOLD := "#e8c66a"
const SECTIONS := [
	["Engine and plugins", [
		"Godot Engine (MIT), godotengine.org",
		"Terrain3D by Cory Petkovsek, Roope Palmroos and contributors (MIT), github.com/TokisanGames/Terrain3D",
	]],
	["Models and textures", [
		"Poly Haven (CC0): props, trees, bushes, boulders, ground and bark textures, polyhaven.com",
		"Innerscene (CC0): oak, birch, olive, Scots pine and Norway spruce tree models, innerscene.com",
		"The 3D trio were made with Meshy and use the Mixamo skeleton",
		"The generated forest and the snow texture on the Summit were made for the game",
	]],
	["Sound effects", [
		"Kenney, RPG Audio and Interface Sounds (CC0), kenney.nl",
		"rubberduck, StarNinjas and the \"RPG Sound Pack\" (CC0), via OpenGameArt.org",
		"isaiah658 and syncopika, birds; qubodup, rustles (CC0), via OpenGameArt.org",
		"Fantozzi, sand footsteps; kdd, leaf footsteps (CC0)",
		"Grass footsteps: swuing, via congusbongus' \"Footsteps on different surfaces\" (CC-BY 3.0), OpenGameArt.org",
		"Owls, woodpeckers, drips, gusts and the stings were synthesized for the game",
	]],
	["Fonts", [
		"Cinzel and Pinyon Script (SIL Open Font License 1.1)",
	]],
	["Made with", [
		"Songs: Google Flow Music",
		"Pictures and video: Gemini",
		"3D models: Meshy",
		"Voices: ChatterboxTTS",
		"Claude and Grok",
	]],
]

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.is_pressed() and not ev.is_echo() and (ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pause") or ev.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()

static func open(parent: Node) -> LicensesUI:
	var ui := LicensesUI.new()
	parent.add_child(ui)
	ui._build()
	return ui

func close() -> void:
	closed.emit()
	queue_free()

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	UITheme.fade_in(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	panel.anchor_left = 0.5; panel.anchor_right = 0.5; panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -W / 2; panel.offset_right = W / 2; panel.offset_top = -H / 2; panel.offset_bottom = H / 2
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 26)
	m.add_child(col)
	panel.add_child(m)
	var title := Label.new()
	title.text = "Credits & licenses"
	title.add_theme_font_override("font", UITheme.head_font())
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(GOLD))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_size_override("normal_font_size", 20)
	rt.add_theme_font_size_override("bold_font_size", 22)
	rt.add_theme_constant_override("line_separation", 4)
	var t := "[center][color=%s]Trio Adventures[/color]\nA game by Ayden (Ebain), co-developed with Asar\n© 2026 Ayden (Ebain) & Asar[/center]\n\n" % GOLD
	for s in SECTIONS:
		t += "[color=%s][b]%s[/b][/color]\n" % [GOLD, str(s[0]).to_upper()]
		for l in s[1]:
			t += "• %s\n" % str(l).replace("[", "[lb]")
		t += "\n"
	t += "[center][i]Parody. Not affiliated with Larian Studios or Wizards of the Coast.[/i][/center]"
	rt.text = t
	sc.add_child(rt)
	var b := UITheme.button("Back", 22)
	b.pressed.connect(close)
	var br := HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_child(b)
	col.add_child(br)
