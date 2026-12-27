class_name Hud
extends CanvasLayer
## Herzen, Taler, gerettete Konditoren, kurze Hinweise, Tastenbilder, Titel, Ergebnis und Dialogzeilen.
## Was sich länger nicht ändert, zieht sich zurück; beim Stehenbleiben kommt alles wieder.
## Tastennamen folgen dem benutzten Eingabegerät.

const STAY := 4.0 ## so lange bleibt eine Zeile nach einer Änderung stehen (s)
const REST := 2.2 ## so lange muss Klecks stehen, bis alles wiederkommt (s)

static var current: Hud

var total := 0
var konditor_count := 0
var found: Array = []

var _player: Player
var _coins: Control ## Zeile mit Münze und Zahl
var _coin: Symbol
var _coin_label: Label
var _coin_all: Label
var _coins_shown := 0.0
var _coins_seen := 0
var _hearts: Array[Symbol] = []
var _chefs: Array[Symbol] = []
var _rows: Array[Control] = [] ## Herzen, Taler, Mützen
var _stay := [STAY, STAY + 2.0, STAY + 2.0]
var _still := 0.0
var _message: Label
var _title: Zuckertitel
var _hint: PanelContainer
var _hint_row: HBoxContainer
var _hint_raw := ""
var _hint_time := 0.0
var _speech: PanelContainer
var _speech_label: Label
var _boss: ColorRect
var _boss_mat: ShaderMaterial
var _boss_box: VBoxContainer
var _boss_value := 1.0
var _boss_rest := 1.0
var _boss_wait := 0.0
var _message_tween: Tween
var _speech_tween: Tween
var _heart_seen := 0
var _rush: Symbol
var _rush_row: HBoxContainer
var _rush_call: HBoxContainer
var _pantry: HBoxContainer
var _pantry_time := 0.0
var _snack: Label
var _bars: Array[ColorRect] = []
var _cinema := false
var _key: Blase
var _key_time := 0.0
var _key_now := ""


func _init(player: Player) -> void:
	_player = player


func _ready() -> void:
	current = self
	for i in 3:
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position = Vector2(34, [24, 92, 152][i])
		add_child(row)
		_rows.append(row)
	_make_hearts()
	_coins = Control.new()
	_coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows[1].add_child(_coins)
	_coin = Symbol.new(Symbol.TALER, 54.0)
	_coins.add_child(_coin)
	_coin_label = Ui.label(_coins, 46, Ui.GOLD)
	_coin_label.add_theme_font_override("font", Ui.bold())
	_coin_label.position = Vector2(64, -3)
	_coin_all = Ui.label(_coins, 26, Color(1, 0.93, 0.85))
	_coins.visible = total > 0
	_coins_seen = _player.coins
	_coins_shown = _player.coins
	for i in konditor_count:
		var hat := Symbol.new(Symbol.HAUBE, 44.0, Pickups.Konditor.TONES[i % 5], 0.0)
		hat.position = Vector2(i * 46, 0)
		_rows[2].add_child(hat)
		_chefs.append(hat)
	_heart_seen = _player.hearts
	_build_rush()
	_message = Ui.label(self, 64, Ui.GOLD)
	_message.add_theme_font_override("font", Ui.bold())
	Zuckertitel.glaze(_message, 64)
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 130
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0

	_hint = _bubble(-52.0)
	_hint_row = HBoxContainer.new()
	_hint_row.add_theme_constant_override("separation", 10)
	_hint.add_child(_hint_row)
	_hint.modulate.a = 0.0
	_speech = _bubble(-128.0)
	_speech_label = _ink(_speech, 32)
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.modulate.a = 0.0
	_key = Blase.new()
	add_child(_key)

	_player.coins_changed.connect(func(_v: int) -> void:
		_coin.pop(1.25, 0.35)
		_coin.spin = 14.0
		_stay[1] = STAY
		update())
	_player.hearts_changed.connect(func(_v: int) -> void: update())
	Controls.device_changed.connect(func(_pad: bool) -> void:
		for box: Node in [_hint_row, _rush_call, _key]:
			for k in box.find_children("*", "Tastenbild", true, false):
				(k as Tastenbild).refresh())
	update()


func _make_hearts() -> void:
	for h in _hearts:
		h.queue_free()
	_hearts.clear()
	for i in _player.max_hearts:
		var h := Symbol.new(Symbol.HERZ, 62.0, Color(1.0, 0.16, 0.38), 1.0 if i < _player.hearts else 0.0)
		h.position = Vector2(i * 62 - 4, 0)
		_rows[0].add_child(h)
		_hearts.append(h)


## Die Schwierigkeit hat sich geändert.
func rebuild_hearts() -> void:
	_make_hearts()
	_heart_seen = _player.hearts
	update()


## Zuckerrausch als Glas links unten, daneben die mitgenommene Leckerei; darüber kurz die Zutaten.
func _build_rush() -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 30
	box.offset_bottom = -24
	box.offset_top = -24
	_pantry = HBoxContainer.new()
	_pantry.modulate.a = 0.0
	box.add_child(_pantry)
	_snack = Ui.label(box, 28, Color.WHITE)
	_rush_row = HBoxContainer.new()
	_rush_row.add_theme_constant_override("separation", 12)
	box.add_child(_rush_row)
	_rush = Symbol.new(Symbol.GLAS, 92.0, Color(1.0, 0.76, 0.12), 0.0)
	_rush_row.add_child(_rush)
	_rush_call = HBoxContainer.new()
	_rush_call.add_theme_constant_override("separation", 10)
	_rush_row.add_child(_rush_call)
	_rush_call.add_child(Tastenbild.new("rush", "tap", 46.0))
	Ui.label(_rush_call, 32, Ui.GOLD, "Zuckerrausch!").size_flags_vertical = Control.SIZE_SHRINK_CENTER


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
		var look := Ui.box(tone, 18, 5 if z == kind else 3, Color.WHITE if z == kind else Ui.DARK)
		look.content_margin_top = 2
		look.content_margin_bottom = 2
		chip.add_theme_stylebox_override("panel", look)
		_pantry.add_child(chip)
		Ui.label(chip, 26, Color.WHITE, str(n))
		if z == kind:
			_pulse.call_deferred(chip)
	_pantry_time = 3.0


func _show_rush(delta: float) -> void:
	var r := _player.rush
	_rush.full = r.fill
	_rush_row.visible = r.fill > 0.0
	var ready_now := r.fill >= 1.0 and not r.active()
	_rush_call.visible = ready_now
	if _rush_row.visible:
		var on := 1.0 if r.active() else 0.55 if ready_now else 0.0
		_rush.glow(on * (0.75 + 0.25 * sin(Waves.time * 8.0)))
		_rush.rotation = 0.06 * on * sin(Waves.time * 17.0)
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


## Sprechblase in Sahnefarbe am unteren Rand.
func _bubble(bottom: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Ui.CREAM, 28, 4, Ui.PINK))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = bottom
	p.offset_top = bottom
	return p


## Dunkle Schrift ohne Rand, für helle Blasen.
static func _ink(parent: Node, size: int, text := "") -> Label:
	var l := Ui.label(parent, size, Ui.DARK, text)
	l.add_theme_constant_override("outline_size", 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _pulse(c: Control) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2.ONE * 1.18
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.15)


static func keys(text: String) -> String:
	for action: String in Controls.GLYPHS:
		text = text.replace("{%s}" % action, "[%s]" % Controls.glyph(action))
	return text


func update() -> void:
	for i in _hearts.size():
		_hearts[i].full = 1.0 if i < _player.hearts else 0.0
		_hearts[i].beat = i == 0 and _player.hearts == 1 and _player.max_hearts > 1
	if _player.hearts != _heart_seen:
		_stay[0] = STAY
		if _player.hearts < _heart_seen:
			for i in range(maxi(_player.hearts, 0), mini(_heart_seen, _hearts.size())):
				_hearts[i].pop(1.5, 1.0)
			for i in mini(_player.hearts, _hearts.size()):
				_hearts[i].shiver()
		else:
			for i in range(maxi(_heart_seen, 0), mini(_player.hearts, _hearts.size())):
				_hearts[i].pop(1.45, 0.9)
	_heart_seen = _player.hearts
	for i in _chefs.size():
		_chefs[i].full = 1.0 if i in found else 0.0
	_count(0.0)


## Die Zahl läuft den eingesammelten Talern nach.
func _count(delta: float) -> void:
	var gap := _player.coins - _coins_shown
	_coins_shown = _player.coins if absf(gap) < 0.05 or _player.coins < _coins_seen else _coins_shown + gap * (1.0 - exp(-14.0 * delta))
	_coins_seen = _player.coins
	var text := str(roundi(_coins_shown))
	if text != _coin_label.text:
		_coin_label.text = text
	_coin_all.text = "/ %d" % total
	_coin_all.position = Vector2(74 + Ui.bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x, 17)


func found_konditor(i: int) -> void:
	if not i in found:
		found.append(i)
	_stay[2] = STAY + 1.5
	update()
	announce("Mini-Konditor gerettet!", 1.8)
	if i < _chefs.size():
		_chefs[i].pop(2.0, 1.0)


func announce(text: String, seconds: float) -> void:
	if _message_tween:
		_message_tween.kill()
	_message.text = text
	_message.offset_top = 150.0 if _boss_box and _boss_box.visible else 130.0
	_message.modulate.a = 1.0
	_message.pivot_offset = Vector2(_message.size.x / 2, 40)
	_message.scale = Vector2.ONE * 0.4
	_message_tween = create_tween()
	_message_tween.tween_property(_message, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_message_tween.tween_interval(maxf(seconds - 0.4, 0.1))
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.3)
	_message_tween.parallel().tween_property(_message, "scale", Vector2.ONE * 1.12, 0.3)


## Wird jeden Schritt aufgerufen, solange der Hinweis gelten soll. {jump} usw. werden zu gezeichneten Tasten.
func hint(text: String) -> void:
	_hint_time = 0.25
	if text == _hint_raw:
		return
	_hint_raw = text
	for c in _hint_row.get_children():
		_hint_row.remove_child(c)
		c.queue_free()
	var rest := text
	while rest:
		var a := rest.find("{")
		var z := rest.find("}", a)
		if a < 0 or z < 0:
			_ink(_hint_row, 30, rest.strip_edges())
			break
		if rest.left(a).strip_edges():
			_ink(_hint_row, 30, rest.left(a).strip_edges())
		var word := rest.substr(a + 1, z - a - 1)
		if Controls.GLYPHS.has(word):
			_hint_row.add_child(Tastenbild.new(word, "", 44.0))
		rest = rest.substr(z + 1).strip_edges()
	_hint.reset_size()


func _process(delta: float) -> void:
	_show_rush(delta)
	_count(delta)
	_hint_time -= delta
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_time > 0.0 else 0.0, delta * 5.0)
	_settle(delta)
	_show_key(delta)
	_show_boss(delta)


## Zeilen, die gerade nichts zu sagen haben, gleiten nach links hinaus.
func _settle(delta: float) -> void:
	_still = _still + delta if _player.velocity.length() < 0.4 and not _player.dead else 0.0
	for i in 3:
		_stay[i] = maxf(_stay[i] - delta, 0.0)
		var on: bool = _stay[i] > 0.0 or _still > REST
		if i == 0:
			on = on or _player.hearts < _player.max_hearts or _boss_box != null and _boss_box.visible
		on = on and not _cinema
		var row := _rows[i]
		row.modulate.a = move_toward(row.modulate.a, 1.0 if on else 0.0, delta * (6.0 if on else 3.0))
		row.position.x = lerpf(row.position.x, 34.0 if on else -60.0, 1.0 - exp(-(12.0 if on else 5.0) * delta))


## Szene: Anzeige ausblenden, schmale Balken oben und unten.
func cinema(on: bool) -> void:
	_cinema = on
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


## Tastenbild neben Klecks, solange es jeden Schritt aufgerufen wird. how: "tap", "hold" oder "release".
func key_bubble(action: String, how := "tap") -> void:
	_key_time = 0.12
	if _key_now != action + how:
		_key_now = action + how
		_key.show_key(action, how)


func _show_key(delta: float) -> void:
	_key_time -= delta
	var on := _key_time > 0.0 and not _cinema
	_key.grow = move_toward(_key.grow, 1.0 if on else 0.0, delta * (6.0 if on else 9.0))
	_key.visible = _key.grow > 0.0
	if not _key.visible:
		_key_now = ""
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := _player.get_global_transform_interpolated().origin + Vector3.UP * 1.5 + cam.global_basis.x * 0.9
	if cam.is_position_behind(at):
		return
	var room := get_viewport().get_visible_rect().size
	var spot := cam.unproject_position(at) + Vector2(26, -_key.size.y * 0.8)
	spot = spot.clamp(Vector2(20, 20), (room - _key.size - Vector2(20, 90)).max(Vector2(20, 20)))
	_key.position = spot if _key.grow < 0.3 else _key.position.lerp(spot, 1.0 - exp(-16.0 * delta))
	var k := _key.grow
	_key.scale = Vector2.ONE * (1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)) # springt leicht über
	_key.modulate.a = minf(k * 2.0, 1.0)


## Dialogzeile am unteren Rand.
func say(text: String, seconds: float) -> void:
	if _speech_tween:
		_speech_tween.kill()
	_speech_label.text = text
	_speech.reset_size()
	_speech.modulate.a = 1.0
	_speech.pivot_offset = _speech.size * Vector2(0.5, 1.0)
	_speech.scale = Vector2.ONE * 0.7
	_speech_tween = create_tween()
	_speech_tween.tween_property(_speech, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_speech_tween.tween_interval(maxf(seconds - 0.3, 0.1))
	_speech_tween.tween_property(_speech, "modulate:a", 0.0, 0.3)


func show_title(big: String, small: String) -> void:
	_title = Zuckertitel.new(big, small, 112)
	add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_title.offset_top = -150
	get_tree().create_timer(2.9).timeout.connect(_title.leave)


## Ergebnis: Schriftzug, die Taler laufen hoch, die Mützen hüpfen nacheinander herein.
func show_result(level: String, coins: int, all: int, chefs: int, chef_total: int) -> void:
	_message.visible = false
	_cinema = true # die kleine Anzeige räumt den Platz
	var big := Zuckertitel.new("%s geschafft!" % level, "", 84)
	add_child(big)
	big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	big.offset_top = 150
	var p := _bubble(-60.0)
	var list := HBoxContainer.new()
	list.add_theme_constant_override("separation", 18)
	p.add_child(list)
	var coin := Symbol.new(Symbol.TALER, 72.0)
	list.add_child(coin)
	var sum := _ink(list, 48, "0 / %d" % all)
	sum.add_theme_font_override("font", Ui.bold())
	sum.custom_minimum_size.x = Ui.bold().get_string_size("%d / %d" % [all, all], HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	var hats: Array[Symbol] = []
	for i in chef_total:
		if i == 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 14
			list.add_child(gap)
		var hat := Symbol.new(Symbol.HAUBE, 64.0, Pickups.Konditor.TONES[i % 5], 0.0)
		list.add_child(hat)
		hats.append(hat)
	p.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.25).set_delay(0.5)
	var last := [0]
	t.tween_method(func(v: float) -> void:
		var n := roundi(v)
		sum.text = "%d / %d" % [n, all]
		if n >= last[0] + maxi(coins / 14, 1):
			last[0] = n
			coin.spin = 12.0
			Sfx.play("coin", 0.9 + 0.5 * v / maxf(coins, 1.0), -15.0), 0.0, float(coins), 0.2 if coins == 0 else 1.0)
	if all > 0 and coins >= all:
		t.tween_callback(func() -> void:
			coin.pop(1.7, 1.0)
			sum.add_theme_color_override("font_color", Color(0.85, 0.42, 0.0)))
	var here: Array = found if found.size() >= chefs else range(chefs)
	for i in hats.size():
		if i in here:
			t.tween_callback(func() -> void:
				hats[i].full = 1.0
				hats[i].pop(1.8, 1.0)
				Sfx.play("pop", 1.0 + i * 0.12, -8.0))
			t.tween_interval(0.16)


func boss_bar(boss: String, value: int, most: int) -> void:
	if _boss_box == null:
		_boss_box = VBoxContainer.new()
		_boss_box.add_theme_constant_override("separation", -4)
		add_child(_boss_box)
		_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_boss_box.offset_top = 16
		var l := Ui.label(_boss_box, 36, Color.WHITE, boss)
		l.add_theme_font_override("font", Ui.bold())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss = ColorRect.new()
		_boss.custom_minimum_size = Vector2(660, 60)
		_boss.pivot_offset = Vector2(330, 30)
		_boss_mat = ShaderMaterial.new()
		_boss_mat.shader = preload("res://shaders/ui/bonbon.gdshader")
		_boss_mat.set_shader_parameter("groesse", _boss.custom_minimum_size)
		_boss.material = _boss_mat
		_boss_box.add_child(_boss)
		_boss_box.visible = false
	var before := _boss_value
	_boss_value = float(value) / maxf(most, 1.0)
	_boss_mat.set_shader_parameter("teile", float(maxi(most, 1)))
	if value > 0 and not _boss_box.visible: # Auftritt: rollt auf
		_boss_box.visible = true
		_boss_box.modulate.a = 1.0
		_boss_rest = _boss_value
		_boss.scale = Vector2(0.0, 1.0)
		create_tween().tween_property(_boss, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _boss_value < before:
		_boss_wait = 0.45
		_boss.scale = Vector2(1.04, 1.35)
		var t := create_tween().set_parallel()
		t.tween_property(_boss, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		t.tween_method(func(k: float) -> void: _boss_mat.set_shader_parameter("blitz", k), 1.0, 0.0, 0.3)
	if value <= 0 and _boss_box.visible:
		create_tween().tween_property(_boss_box, "modulate:a", 0.0, 0.4).set_delay(0.6 if before > 0.0 else 0.0)


func _show_boss(delta: float) -> void:
	if _boss_box == null or not _boss_box.visible:
		return
	if _boss_box.modulate.a <= 0.01:
		_boss_box.visible = false
		return
	_boss_wait -= delta
	if _boss_wait <= 0.0:
		_boss_rest = move_toward(_boss_rest, _boss_value, delta * 0.5) if _boss_rest > _boss_value else _boss_value
	_boss_mat.set_shader_parameter("wert", _boss_value)
	_boss_mat.set_shader_parameter("rest", _boss_rest)


## Blase mit einer Taste, deren Spitze auf Klecks zeigt.
class Blase extends PanelContainer:
	var grow := 0.0

	func _init() -> void:
		var look := Ui.box(Ui.CREAM, 26, 4, Ui.PINK)
		look.content_margin_left = 18
		look.content_margin_right = 18
		add_theme_stylebox_override("panel", look)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func show_key(action: String, how: String) -> void:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		add_child(row)
		row.add_child(Tastenbild.new(action, how, 52.0))
		if how != "tap":
			Hud._ink(row, 30, "halten" if how == "hold" else "loslassen!")
		reset_size()
		pivot_offset = Vector2(0, size.y)

	func _draw() -> void: # Spitze nach links unten
		var h := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(10, h - 30), Vector2(36, h - 3), Vector2(-20, h + 12)]), Ui.PINK)
		draw_colored_polygon(PackedVector2Array([Vector2(13, h - 32), Vector2(38, h - 7), Vector2(-9, h + 6)]), Ui.CREAM)
