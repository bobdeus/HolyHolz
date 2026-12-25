extends Node

const AndroidUpdates := preload("res://scripts/android_updates.gd")
const PAPER := Color("f6efdd")
const INK := Color("233c31")
const MUTED := Color("54675a")
const RULE := Color("c3c5ac")
const GOLD := Color("f3b853")
const RUST := Color("ac4d2f")
const SIZE_NAMES := [
	["Seeds","Pine cones","Toolboxes","Stumps","Log stacks","Wagons","Buildings"],
	["Shells","Floats","Lobster pots","Barrels","Boats","Trawlers","Buildings"],
	["Chips","Cells","Probes","Fuel drums","Rovers","Landers","Buildings"],
	["Berries","Apples","Melons","Fruit crates","Carts","Farm stands","Buildings"],
]
var ui := Control.new()
var view: Control
var sounds := FieldSounds.new()
var field: Clearing
var selected := 0
var screen := ""
var display_font := SystemFont.new()
var small_font := SystemFont.new()
var body_font := SystemFont.new()
var clock_text: Label
var score_text: Label
var progress_text: Label
var progress_bar: ProgressBar
var hint: Label
var flash: Label
var bonus_text: Label
var toast_tween: Tween
var last_second := -1
var pause_layer: Control
var result_stars := 0
var result_coins := 0
var speed_count := 0
var magnet_count := 0
var updater: AndroidUpdates
var menu_update: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	body_font.font_names = PackedStringArray(["Barlow","Roboto","Arial","sans-serif"])
	display_font.font_names = PackedStringArray(["Barlow Condensed","Bahnschrift","sans-serif-condensed","Roboto","Arial"])
	display_font.font_weight = 800
	small_font.font_names = PackedStringArray(["IBM Plex Mono","Consolas","monospace"])
	small_font.font_weight = 600
	add_child(sounds)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	fill(ui)
	selected = Journal.unlocked
	if OS.has_feature("android"):
		updater = AndroidUpdates.new()
		updater.changed.connect(refresh_updates)
		updater.downloaded.connect(func():
			if screen=="updates" and get_window().has_focus(): updater.install()
		)
		add_child(updater)
	menu()

func fill(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func absorb(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func style(bg: Color, border := Color.TRANSPARENT, rounding := 7) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(1 if border.a>0 else 0)
	b.set_corner_radius_all(rounding)
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b

func label(parent: Control, value: String, pixels: int, color := INK, face := "body") -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font",display_font if face=="display" else (small_font if face=="mono" else body_font))
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	absorb(l)
	parent.add_child(l)
	return l

func action(parent: Control, caption: String, fn: Callable, primary := false, height := 46) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = height
	b.add_theme_font_override("font",display_font)
	b.add_theme_font_size_override("font_size",19)
	var base := INK if primary else PAPER
	var fg := PAPER if primary else INK
	b.add_theme_stylebox_override("normal",style(base,INK if primary else RULE))
	b.add_theme_stylebox_override("hover",style(base.lightened(0.09) if primary else Color("e9e5d2"),INK))
	b.add_theme_stylebox_override("pressed",style(Color("3d5946") if primary else Color("dddcc2"),INK))
	b.add_theme_stylebox_override("disabled",style(Color("ede9d9"),RULE))
	var focus := style(Color.TRANSPARENT,GOLD)
	focus.set_border_width_all(3)
	b.add_theme_stylebox_override("focus",focus)
	for state in ["font_color","font_hover_color","font_hover_pressed_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,fg)
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.pressed.connect(func(): sounds.play("tap"); fn.call())
	parent.add_child(b)
	return b

func space(parent: Container, flexible := true, height := 0) -> Control:
	var s := Control.new()
	absorb(s)
	s.custom_minimum_size.y = height
	if flexible:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(s)
	return s

func row(parent: Control) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	absorb(box)
	parent.add_child(box)
	return box

func column(parent: Control, gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	absorb(v)
	parent.add_child(v)
	return v

func paper(parent: Control, color: Color) -> void:
	var c := ColorRect.new()
	c.color = color
	parent.add_child(c)
	fill(c)

func line(parent: Control) -> void:
	var bar := ColorRect.new()
	bar.color = RULE
	bar.custom_minimum_size.y = 1
	absorb(bar)
	parent.add_child(bar)

func reset(page: String) -> void:
	screen = page
	if is_instance_valid(view):
		ui.remove_child(view)
		view.queue_free()
	view = Control.new()
	ui.add_child(view)
	fill(view)

func margins(parent: Control, margin: int, top: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	parent.add_child(m)
	fill(m)
	var safe := DisplayServer.get_display_safe_area()
	var window := DisplayServer.window_get_size()
	var inset_top := 0
	var inset_bottom := 0
	if OS.has_feature("android") and window.y>0:
		var scale_y := get_viewport().get_visible_rect().size.y/window.y
		inset_top = ceili(safe.position.y*scale_y)
		inset_bottom = ceili(maxi(0,window.y-safe.end.y)*scale_y)
	m.add_theme_constant_override("margin_left",margin)
	m.add_theme_constant_override("margin_right",margin)
	m.add_theme_constant_override("margin_top",top+inset_top)
	m.add_theme_constant_override("margin_bottom",bottom+inset_bottom)
	return m

func menu() -> void:
	dispose_field()
	reset("menu")
	paper(view,PAPER)
	var page := column(view,0)
	fill(page)
	var poster := Postcard.new()
	poster.region = Routes.STAGES[selected].region
	poster.harvest = Routes.STAGES[selected].harvest
	poster.custom_minimum_size.y = 160
	poster.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(poster)
	var shade := TextureRect.new()
	var wash := GradientTexture2D.new()
	wash.width = 2
	wash.height = 128
	wash.fill_to = Vector2.DOWN
	wash.gradient = Gradient.new()
	wash.gradient.colors = PackedColorArray([Color(0.04,0.10,0.09,0.86),Color(0.04,0.10,0.09,0)])
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 146
	absorb(shade)
	var top := column(margins(poster,20,10,0),0)
	var head := row(top)
	var title := label(head,"HolyHolz",58,PAPER,"display")
	title.add_theme_constant_override("shadow_offset_y",2)
	title.add_theme_color_override("font_shadow_color",Color("253b32"))
	space(head)
	action(head,"Options",options,false,40).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dock := margins(page,22,13,16)
	var content := column(dock,5)
	var info := row(content)
	label(info,"CLEARING %02d / %02d" % [selected+1,Routes.STAGES.size()],13,MUTED,"mono")
	space(info)
	art_icon(info,preload("res://assets/art/ui/coins.webp"),23)
	label(info,"%d coins" % Journal.coins,14,INK,"mono")
	label(content,Routes.REGIONS[poster.region].to_upper(),13,RUST,"mono")
	label(content,Routes.STAGES[selected].title,38,INK,"display")
	var details := row(content)
	label(details,"Clear %d%%" % Routes.STAGES[selected].target_percent,16)
	label(details,"·",16,MUTED)
	label(details,"%d seconds" % Routes.STAGES[selected].duration_sec,16)
	space(details)
	if Journal.stars(selected)>0:
		label(details,"★".repeat(Journal.stars(selected)),16,RUST)
	space(content,false,4)
	action(content,"Play clearing  →",play_selected,true,52)
	action(content,"Field journal",atlas)
	if updater:
		menu_update = action(content,"",updates)
		refresh_updates()

func art_icon(parent: Control, texture: Texture2D, side: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side,side)
	absorb(icon)
	parent.add_child(icon)
	return icon

func back_header(content: Control, title: String, fn: Callable) -> void:
	var h := row(content)
	label(h,title,36,INK,"display")
	space(h)
	action(h,"Back",fn,false,42).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line(content)

func options() -> void:
	reset("options")
	paper(view,PAPER)
	var list := column(margins(view,22,24,24),12)
	back_header(list,"Options",menu)
	var audio := action(list,"Sound     "+("On" if Journal.sound else "Off"),toggle_sound)
	audio.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var vibration := action(list,"Haptics     "+("On" if Journal.haptics else "Off"),toggle_haptics)
	vibration.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var look := action(list,"Look     "+("3D models" if Journal.three_d else "Painted"),toggle_look)
	look.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if OS.has_feature("android"):
		action(list,"Automatic updates",updates).alignment = HORIZONTAL_ALIGNMENT_LEFT
	space(list,false,8)
	label(list,"How to play",26,INK,"display")
	var notes := label(list,"Drag anywhere to steer. Release to stop. Start with the smallest objects and work up to the big ones. Quick swallows build a score multiplier.",18,MUTED)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not OS.has_feature("mobile"):
		label(list,"Keyboard   WASD or arrows · P to pause",14,MUTED)
	space(list)
	action(list,"Credits",credits)

func updates() -> void:
	reset("updates")
	paper(view,PAPER)
	var list := column(margins(view,22,24,24),12)
	back_header(list,"Automatic updates",options)
	label(list,"HolyHolz "+str(ProjectSettings.get_setting("application/config/version")),19,INK,"display")
	var status := label(list,updater.message,18)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match updater.state:
		AndroidUpdates.State.OFFER: action(list,"Download update",updater.download,true)
		AndroidUpdates.State.READY: action(list,"Install update",updater.install,true)
		AndroidUpdates.State.CURRENT, AndroidUpdates.State.ERROR: action(list,"Check again",updater.check.bind(true))
	line(list)
	label(list,"Background updates",24,INK,"display")
	var automatic := label(list,"To update while the game is closed, add HolyHolz in Obtainium. On Android 12 or newer, install one update through Obtainium and turn on background silent installs in its settings.",16,MUTED)
	automatic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action(list,"Set up in Obtainium",func():
		if OS.shell_open("obtainium://add/"+AndroidUpdates.REPO)!=OK:
			OS.shell_open("https://obtainium.imranr.dev/")
	)
	action(list,"Get Obtainium",func(): OS.shell_open("https://obtainium.imranr.dev/"))

func refresh_updates() -> void:
	if screen=="updates":
		updates()
	elif screen=="menu" and is_instance_valid(menu_update):
		menu_update.visible = updater.state in [AndroidUpdates.State.OFFER,AndroidUpdates.State.READY,AndroidUpdates.State.DOWNLOADING]
		menu_update.text = "Update to "+updater.version

func credits() -> void:
	reset("credits")
	paper(view,PAPER)
	var list := column(margins(view,22,20,20),12)
	back_header(list,"Credits",options)
	var notices := RichTextLabel.new()
	notices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notices.add_theme_font_override("normal_font",body_font)
	notices.add_theme_font_size_override("normal_font_size",16)
	notices.add_theme_color_override("default_color",INK)
	var sections := PackedStringArray(["HolyHolz", "Illustrations created with OpenAI image generation for HolyHolz. Game art direction, shaders, icon, levels and synthesized sound are original to the game.", "3D models", "3D look models by Kenney (kenney.nl), released under CC0.", "Godot Engine", Engine.get_license_text()])
	for component in Engine.get_copyright_info():
		sections.append(component["name"])
		for part in component["parts"]:
			sections.append("\n".join(part["copyright"])+"\n"+part["license"])
	var licenses := Engine.get_license_info()
	for license_name in licenses:
		sections.append(str(license_name)+"\n\n"+str(licenses[license_name]))
	notices.text = "\n\n".join(sections)
	list.add_child(notices)

func toggle_sound() -> void:
	Journal.sound = not Journal.sound
	Journal.persist()
	options()

func toggle_look() -> void:
	Journal.three_d = not Journal.three_d
	Journal.persist()
	options()

func toggle_haptics() -> void:
	Journal.haptics = not Journal.haptics
	Journal.persist()
	options()

func atlas() -> void:
	reset("atlas")
	paper(view,PAPER)
	var content := column(margins(view,22,18,14),10)
	back_header(content,"Field journal",menu)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	var list := column(scroll,8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Routes.STAGES.size():
		var stage: LevelData = Routes.STAGES[i]
		if i==0 or Routes.STAGES[i-1].region!=stage.region:
			space(list,false,4)
			label(list,Routes.REGIONS[stage.region].to_upper(),15,RUST,"mono")
		var suffix := "     Locked" if i>Journal.unlocked else ("    "+"★".repeat(Journal.stars(i)))
		var b := action(list,"%02d   %s%s" % [i+1,stage.title,suffix],select_stage.bind(i),i==selected)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = i>Journal.unlocked

func select_stage(i: int) -> void:
	selected = i
	menu()

func dispose_field() -> void:
	get_tree().paused = false
	if is_instance_valid(field):
		remove_child(field)
		field.queue_free()
	field = null

func play_selected() -> void:
	dispose_field()
	speed_count = 0
	magnet_count = 0
	loadout()

func loadout(message := "") -> void:
	reset("shop")
	paper(view,PAPER)
	var content := column(margins(view,22,18,20),10)
	back_header(content,"Camp shop",menu)
	var head := row(content)
	label(head,Routes.STAGES[selected].title,25,INK,"display")
	space(head)
	art_icon(head,preload("res://assets/art/ui/coins.webp"),23)
	label(head,"%d coins" % Journal.coins,15,MUTED,"mono")
	var note := label(content,"Choose up to three boosts. They start when you move. Extra charges add 12 seconds each.",16,MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boost_row(content,false)
	boost_row(content,true)
	var scenery := Postcard.new()
	scenery.region = Routes.STAGES[selected].region
	scenery.harvest = Routes.STAGES[selected].harvest
	scenery.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scenery)
	var count := speed_count+magnet_count
	line(content)
	var bill := row(content)
	label(bill,"%d / %d boosts" % [count,Journal.MAX_BOOSTS],16,MUTED,"mono")
	space(bill)
	label(bill,"%d coins" % (count*Journal.BOOST_COST),19,INK,"display")
	if message!="":
		label(content,message,15,RUST)
	action(content,"Start clearing" if count==0 else "Spend %d coins and play" % (count*Journal.BOOST_COST),start_run,true,52)

func boost_row(parent: Control, magnet: bool) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style(Color("efead8"),RULE))
	parent.add_child(panel)
	var body := column(panel,6)
	var header := row(body)
	var art := BoostIcon.new()
	art.magnet = magnet
	art.custom_minimum_size = Vector2(48,48)
	absorb(art)
	header.add_child(art)
	var info := column(header,0)
	label(info,"Magnet" if magnet else "Speed-up",24,INK,"display")
	label(info,"Wider hole for 12s" if magnet else "50% faster for 12s",16,MUTED)
	var controls := row(body)
	label(controls,"%d coins each" % Journal.BOOST_COST,14,INK,"mono")
	space(controls)
	var count := magnet_count if magnet else speed_count
	var minus := action(controls,"−",adjust_boost.bind(magnet,-1),false,42)
	minus.custom_minimum_size.x = 42
	minus.disabled = count==0
	label(controls,str(count),19,INK,"mono")
	var plus := action(controls,"+",adjust_boost.bind(magnet,1),false,42)
	plus.custom_minimum_size.x = 42
	plus.disabled = speed_count+magnet_count>=Journal.MAX_BOOSTS or (speed_count+magnet_count+1)*Journal.BOOST_COST>Journal.coins

func adjust_boost(magnet: bool, delta: int) -> void:
	var new_speed := speed_count if magnet else speed_count+delta
	var new_magnet := magnet_count+delta if magnet else magnet_count
	var count := new_speed+new_magnet
	if new_speed<0 or new_magnet<0 or count>Journal.MAX_BOOSTS or count*Journal.BOOST_COST>Journal.coins:
		return
	speed_count = new_speed
	magnet_count = new_magnet
	loadout()

func start_run() -> void:
	if screen!="shop": return
	if not Journal.buy_loadout(speed_count,magnet_count):
		loadout("Purchase failed. Your balance is intact.")
		return
	reset("game")
	field = preload("res://scenes/game/clearing.tscn").instantiate() as Clearing
	field.process_mode = Node.PROCESS_MODE_PAUSABLE
	field.stage = selected
	field.speed_charges = speed_count
	field.magnet_charges = magnet_count
	field.collected.connect(on_collect)
	field.finished.connect(on_finish,CONNECT_DEFERRED)
	field.steered.connect(on_steer)
	add_child(field)
	var content := column(margins(view,12,10,15),6)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style(Color("20392fee"),Color("93a384"),10))
	absorb(panel)
	content.add_child(panel)
	var stack := column(panel,3)
	var h := row(stack)
	var counters := column(h,0)
	counters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(counters,"%02d   %s" % [selected+1,Routes.STAGES[selected].title.to_upper()],13,Color("d7e9ce"),"mono")
	score_text = label(counters,"0 pts",24,PAPER,"display")
	clock_text = label(h,"",24,PAPER,"mono")
	action(h,"Ⅱ",pause_game,false,40).tooltip_text = "Pause"
	progress_bar = ProgressBar.new()
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size.y = 7
	progress_bar.add_theme_stylebox_override("background",style(Color("526756"),Color.TRANSPARENT,3))
	progress_bar.add_theme_stylebox_override("fill",style(GOLD,Color.TRANSPARENT,3))
	absorb(progress_bar)
	stack.add_child(progress_bar)
	progress_text = label(stack,"",12,Color("e4ecd9"),"mono")
	space(content)
	bonus_text = label(content,"",16,PAPER,"display")
	bonus_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_shadow(bonus_text)
	hint = label(content,"Move to start · Swallow the smallest pieces",16,PAPER,"display")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal",style(INK,Color.TRANSPARENT,7))
	flash = label(view,"",27,PAPER,"display")
	flash.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash.offset_left = -150
	flash.offset_right = 150
	text_shadow(flash)
	last_second = -1
	refresh_hud()

func text_shadow(l: Label) -> void:
	l.add_theme_constant_override("outline_size",6)
	l.add_theme_color_override("font_outline_color",INK)

func _process(_delta: float) -> void:
	if screen=="game" and is_instance_valid(field):
		refresh_hud()

func refresh_hud() -> void:
	var sec := ceili(field.seconds)
	if last_second!=sec:
		last_second = sec
		clock_text.text = "%d:%02d" % [floori(sec/60.0),sec%60]
		clock_text.add_theme_color_override("font_color",Color("ffad85") if sec<=15 else PAPER)
	var pct := floori(100.0*field.eaten/field.total)
	progress_bar.value = pct
	var diameter := 2*field.radius/PropKit.WORLD_SCALE
	var width := "%d cm" % roundi(diameter*100) if diameter<1 else "%.1f m" % diameter
	progress_text.text = "%d%% / %d%% target    ·    Hole %s" % [pct,field.pack.target_percent,width]
	score_text.text = "%s pts" % field.score
	var boosts := PackedStringArray()
	if field.magnet_left>0: boosts.append("Magnet  %ds" % ceili(field.magnet_left))
	if field.speed_left>0: boosts.append("Speed  %ds" % ceili(field.speed_left))
	bonus_text.text = "     ".join(boosts)
	var guidance := field.guide_text
	if field.new_size_left>0:
		guidance = "Now fits · "+str(SIZE_NAMES[field.region][field.fitting_tier])
	if guidance!="":
		if not boosts.is_empty(): bonus_text.text += "\n"
		bonus_text.text += guidance

func on_steer() -> void:
	hint.hide()

func on_collect(points: int, combo: int, gift: String, big: bool) -> void:
	sounds.play("gulp",randf_range(0.9,1.13)+combo*0.035)
	if big and Journal.haptics and OS.has_feature("mobile"):
		Input.vibrate_handheld(20)
	if gift!="": sounds.play("boost")
	flash.text = gift if gift!="" else ("+%d" % points if combo==1 else "+%d   ×%d" % [points,combo])
	flash.modulate.a = 1
	flash.offset_top = -38
	if toast_tween: toast_tween.kill()
	toast_tween = flash.create_tween().set_parallel(true)
	toast_tween.tween_property(flash,"offset_top",-70,0.58)
	toast_tween.tween_property(flash,"modulate:a",0.0,0.30).set_delay(0.32)

func pause_game() -> void:
	if screen!="game" or field.ending: return
	field.stop_input()
	get_tree().paused = true
	screen = "pause"
	pause_layer = Control.new()
	view.add_child(pause_layer)
	fill(pause_layer)
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	paper(pause_layer,Color(0.08,0.15,0.11,0.78))
	var content := column(margins(pause_layer,34,20,20),10)
	space(content)
	label(content,"Paused",45,PAPER,"display")
	action(content,"Resume clearing",resume,true,52)
	action(content,"Restart clearing",play_selected)
	action(content,"Back to camp",menu)
	space(content)

func resume() -> void:
	pause_layer.queue_free()
	get_tree().paused = false
	screen = "game"

func on_finish() -> void:
	if screen!="game" or not is_instance_valid(field): return
	get_tree().paused = true
	var target: int = field.pack.target_percent
	var pct := floori(100.0*field.eaten/field.total)
	result_stars = int(pct>=target)+int(pct>=ceili((100+target)*0.5))+int(pct==100)
	result_coins = Journal.finish(selected,result_stars,field.score)
	sounds.play("clear" if result_stars>0 else "timeout")
	reset("result")
	paper(view,PAPER)
	var list := column(margins(view,22,18,20),6)
	label(list,Routes.REGIONS[field.region].to_upper(),14,RUST,"mono")
	label(list,"Route complete" if result_stars>0 else "Time’s up",43,INK,"display")
	line(list)
	var art := Postcard.new()
	art.region = field.region
	art.harvest = field.pack.harvest
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.custom_minimum_size.y = 94
	list.add_child(art)
	var stars_row := row(list)
	for i in 3:
		var star := art_icon(stars_row,preload("res://assets/art/ui/star.webp"),31)
		if i>=result_stars: star.modulate = Color(0.48,0.45,0.34,0.38)
	label(list,field.pack.title,30,INK,"display")
	label(list,"%d%% cleared  ·  %d%% target" % [pct,target],17)
	label(list,"%d points   ·   Best %d   ·   +%d coins" % [field.score,Journal.best(selected),result_coins],15,MUTED)
	space(list,false,4)
	if result_stars>0 and selected+1<Routes.STAGES.size():
		action(list,"Next clearing  →",next_stage,true,52)
		action(list,"Play again",play_selected)
	else:
		action(list,"Play again",play_selected,true,52)
	action(list,"Back to camp",menu)

func next_stage() -> void:
	selected = mini(selected+1,Journal.unlocked)
	play_selected()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_P and screen in ["game","pause"]:
			back()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_ESCAPE:
			back()
			get_viewport().set_input_as_handled()

func back() -> void:
	match screen:
		"game": pause_game()
		"pause": resume()
		"credits","updates": options()
		"menu": get_tree().quit()
		_: menu()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if what==NOTIFICATION_WM_CLOSE_REQUEST: get_tree().quit()
		else: back()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen=="game":
		pause_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN and updater:
		updater.check()
