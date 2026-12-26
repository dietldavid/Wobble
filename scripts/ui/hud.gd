class_name Hud
extends CanvasLayer
## Herzen, Taler, gerettete Konditoren, kurze Hinweise, Titel, Ergebnis und Dialogzeilen.
## Tastennamen in Hinweisen folgen dem benutzten Eingabegerät.

static var current: Hud

var total := 0
var konditor_count := 0
var found: Array = []

var _player: Player
var _coins: Label
var _hearts: Array[Panel] = []
var _chefs: Array[Panel] = []
var _message: Label
var _title: VBoxContainer
var _hint: PanelContainer
var _hint_label: Label
var _hint_raw := ""
var _hint_time := 0.0
var _speech: PanelContainer
var _speech_label: Label
var _boss: ProgressBar
var _boss_box: VBoxContainer
var _message_tween: Tween
var _speech_tween: Tween
var _heart_seen := 0
var _rush: ProgressBar
var _rush_label: Label
var _pantry: HBoxContainer
var _pantry_time := 0.0
var _snack: Label
var _bars: Array[ColorRect] = []


func _init(player: Player) -> void:
	_player = player


func _ready() -> void:
	current = self
	_make_hearts()
	_coins = Ui.label(self, 42, Ui.GOLD)
	_coins.position = Vector2(40, 82)
	_coins.visible = total > 0
	for i in konditor_count:
		_chefs.append(_dot(Vector2(40 + i * 36, 148), 28))
	_heart_seen = _player.hearts
	_build_rush()
	_message = Ui.label(self, 60, Ui.GOLD)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 120
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0

	_hint = _bubble(Control.PRESET_CENTER_BOTTOM, -56.0)
	_hint_label = Ui.label(_hint, 28, Color.WHITE)
	_hint.modulate.a = 0.0
	_speech = _bubble(Control.PRESET_CENTER_BOTTOM, -130.0)
	_speech_label = Ui.label(_speech, 30, Color.WHITE)
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.modulate.a = 0.0

	_player.coins_changed.connect(func(_v: int) -> void:
		_pulse(_coins)
		update())
	_player.hearts_changed.connect(func(_v: int) -> void: update())
	Controls.device_changed.connect(func(_pad: bool) -> void: _hint_label.text = keys(_hint_raw))
	update()


func _make_hearts() -> void:
	for h in _hearts:
		h.queue_free()
	_hearts.clear()
	for i in _player.max_hearts:
		_hearts.append(_dot(Vector2(40 + i * 50, 34), 40))


## Die Schwierigkeit hat sich geändert.
func rebuild_hearts() -> void:
	_make_hearts()
	_heart_seen = _player.hearts
	update()


## Zuckerrausch links unten, daneben die mitgenommene Leckerei; darüber kurz die Zutaten.
func _build_rush() -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 40
	box.offset_bottom = -34
	box.offset_top = -34
	_pantry = HBoxContainer.new()
	_pantry.modulate.a = 0.0
	box.add_child(_pantry)
	_snack = Ui.label(box, 26, Color.WHITE)
	_rush_label = Ui.label(box, 28, Ui.GOLD)
	_rush = ProgressBar.new()
	_rush.custom_minimum_size = Vector2(300, 26)
	_rush.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rush.show_percentage = false
	_rush.max_value = 1.0
	_rush.step = 0.001
	_rush.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush.add_theme_stylebox_override("background", Ui.box(Color(0.3, 0.05, 0.15, 0.7), 13, 3))
	_rush.add_theme_stylebox_override("fill", Ui.box(Ui.GOLD, 13, 3))
	box.add_child(_rush)


## Zutat eingesammelt: das Regal kurz einblenden.
func got(kind: String) -> void:
	for c in _pantry.get_children():
		c.queue_free()
	for z: String in Balance.ZUTATEN:
		var n := int(Game.data.pantry.get(z, 0))
		if n <= 0:
			continue
		var chip := PanelContainer.new()
		var tone: Color = Balance.ZUTATEN[z].color
		chip.add_theme_stylebox_override("panel", Ui.box(tone, 16, 5 if z == kind else 3, Color.WHITE if z == kind else Ui.DARK))
		_pantry.add_child(chip)
		Ui.label(chip, 24, Color.WHITE, str(n))
		if z == kind:
			_pulse.call_deferred(chip)
	_pantry_time = 3.0


func _show_rush(delta: float) -> void:
	var r := _player.rush
	_rush.value = lerpf(_rush.value, r.fill, 1.0 - exp(-10.0 * delta))
	_rush.visible = r.fill > 0.0
	var ready_now := r.fill >= 1.0 and not r.active()
	_rush_label.visible = ready_now
	if ready_now:
		_rush_label.text = keys("{rush} Zuckerrausch!")
		_rush_label.modulate.a = 0.75 + 0.25 * sin(Waves.time * 8.0)
	_snack.visible = _player.snack.id != ""
	if _snack.visible:
		var recipe: Dictionary = Balance.REZEPTE[_player.snack.id]
		_snack.text = recipe.name
		_snack.modulate = Color(1, 1, 1, 0.45) if _player.snack.id == "guss" and not _player.snack.guarded else Color.WHITE
		_snack.add_theme_color_override("font_color", recipe.color)
	_pantry_time -= delta
	_pantry.modulate.a = move_toward(_pantry.modulate.a, 1.0 if _pantry_time > 0.0 else 0.0, delta * 4.0)


func _exit_tree() -> void:
	if current == self:
		current = null


func _bubble(preset: Control.LayoutPreset, bottom: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(0.35, 0.03, 0.17, 0.78), 26, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.set_anchors_and_offsets_preset(preset)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = bottom
	p.offset_top = bottom
	return p


func _dot(pos: Vector2, size: float) -> Panel:
	var p := Panel.new()
	p.size = Vector2.ONE * size
	p.position = pos
	p.pivot_offset = p.size / 2
	add_child(p)
	return p


func _pulse(c: Control) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2.ONE * 1.18
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.15)


static func keys(text: String) -> String:
	for action: String in Controls.GLYPHS:
		text = text.replace("{%s}" % action, "[%s]" % Controls.glyph(action))
	return text


func update() -> void:
	_coins.text = "%d / %d Taler" % [_player.coins, total]
	for i in _hearts.size():
		var full := i < _player.hearts
		_hearts[i].add_theme_stylebox_override("panel", Ui.box(Color(1, 0.16, 0.38) if full else Color(0.3, 0.05, 0.15, 0.5), 20))
		_hearts[i].scale = Vector2.ONE * (1.0 if full else 0.78)
	if _player.hearts != _heart_seen and _player.hearts > 0:
		_pulse(_hearts[mini(_player.hearts, _hearts.size() - 1)] if _player.hearts < _heart_seen else _hearts[_player.hearts - 1])
	_heart_seen = _player.hearts
	for i in _chefs.size():
		var tone := Pickups.Konditor.TONES[i % 5] if i in found else Color(0.3, 0.05, 0.15, 0.5)
		_chefs[i].add_theme_stylebox_override("panel", Ui.box(tone, 14, 4, Color.WHITE if i in found else Ui.DARK))


func found_konditor(i: int) -> void:
	if not i in found:
		found.append(i)
	update()
	announce("Mini-Konditor gerettet!  %d / %d" % [found.size(), konditor_count], 1.6)
	if i < _chefs.size():
		_pulse(_chefs[i])


func announce(text: String, seconds: float) -> void:
	if _message_tween:
		_message_tween.kill()
	_message.text = text
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.4)


## Wird jeden Schritt aufgerufen, solange der Hinweis gelten soll.
func hint(text: String) -> void:
	_hint_time = 0.25
	if text != _hint_raw:
		_hint_raw = text
		_hint_label.text = keys(text)
		_hint.reset_size()


func _process(delta: float) -> void:
	_show_rush(delta)
	_hint_time -= delta
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_time > 0.0 else 0.0, delta * 5.0)


## Szene: Anzeige ausblenden, schmale Balken oben und unten.
func cinema(on: bool) -> void:
	if _bars.is_empty():
		for top: bool in [true, false]:
			var b := ColorRect.new()
			b.color = Color(0.12, 0.02, 0.08)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(b)
			b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
			_bars.append(b)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_bars[0], "offset_bottom", 74.0 if on else 0.0, 0.3)
	t.tween_property(_bars[1], "offset_top", -74.0 if on else 0.0, 0.3)


## Tastenbild, solange es jeden Schritt aufgerufen wird. how: "tap", "hold" oder "release".
func key_bubble(action: String, how := "tap") -> void:
	hint({"tap": "{%s}", "hold": "{%s} halten", "release": "{%s} loslassen"}[how] % action)


## Dialogzeile am unteren Rand.
func say(text: String, seconds: float) -> void:
	if _speech_tween:
		_speech_tween.kill()
	_speech_label.text = text
	_speech.reset_size()
	_speech.modulate.a = 1.0
	_speech_tween = create_tween()
	_speech_tween.tween_interval(seconds)
	_speech_tween.tween_property(_speech, "modulate:a", 0.0, 0.3)


func show_title(big: String, small: String) -> void:
	_title = VBoxContainer.new()
	add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_title.offset_top = -190
	Ui.label(_title, 92, Ui.GOLD, big).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.label(_title, 34, Color.WHITE, small).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_title, "modulate:a", 1.0, 0.4)
	t.tween_interval(1.8)
	t.tween_property(_title, "modulate:a", 0.0, 0.5)
	t.tween_callback(_title.queue_free)


func show_result(level: String, coins: int, all: int, chefs: int, chef_total: int) -> void:
	_message.visible = false
	var p := _bubble(Control.PRESET_CENTER_BOTTOM, -90.0)
	var list := VBoxContainer.new()
	p.add_child(list)
	for row: Array in [["%s geschafft!" % level, 54, Ui.GOLD], ["Tortenteil gefunden", 32, Color.WHITE], ["Taler  %d / %d" % [coins, all], 32, Color.WHITE]]:
		Ui.label(list, row[1], row[2], row[0]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if chef_total > 0:
		Ui.label(list, 32, Color.WHITE, "Mini-Konditoren  %d / %d" % [chefs, chef_total]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.modulate.a = 0.0
	p.create_tween().tween_property(p, "modulate:a", 1.0, 0.3)


func boss_bar(boss: String, value: int, most: int) -> void:
	if _boss_box == null:
		_boss_box = VBoxContainer.new()
		add_child(_boss_box)
		_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_boss_box.offset_top = 26
		Ui.label(_boss_box, 30, Color.WHITE, boss).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss = ProgressBar.new()
		_boss.custom_minimum_size = Vector2(520, 26)
		_boss.show_percentage = false
		_boss.max_value = most
		_boss.value = most
		_boss.add_theme_stylebox_override("background", Ui.box(Color(0.3, 0.05, 0.15, 0.7), 13))
		_boss.add_theme_stylebox_override("fill", Ui.box(Color(1, 0.3, 0.55), 13))
		_boss_box.add_child(_boss)
	_boss_box.visible = value > 0
	create_tween().tween_property(_boss, "value", float(value), 0.4)
