extends CanvasLayer
## 画面に重ねて出す文字やメーター

const INK := Color(0.23, 0.15, 0.12)
const CREAM := Color(1.0, 0.96, 0.88)
const RED := Color(0.86, 0.24, 0.22)
const GOLD := Color(0.98, 0.72, 0.22)
var _order: Label
var _hint: PanelContainer
var _hint_label: Label
var _bubble: PanelContainer
var _bubble_label: Label
var _toast: Label
var _bar: Control
var _marker: ColorRect
var _card: PanelContainer
var _card_label: RichTextLabel
var _shade: ColorRect
var _order_panel: PanelContainer
var _logo: Label

func _box(c: Color, r := 18, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = 22; s.content_margin_right = 22
	s.content_margin_top = 12; s.content_margin_bottom = 12
	if border.a > 0.0:
		s.set_border_width_all(4); s.border_color = border
	s.shadow_color = Color(0, 0, 0, 0.28); s.shadow_size = 8; s.shadow_offset = Vector2(0, 4)
	return s

func _label(size: int, c := INK) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l

func _panel(l: Control, c := CREAM, r := 18, b := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(c, r, b))
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_order = _label(24)
	_order_panel = _panel(_order, CREAM, 18, Color(0.62, 0.40, 0.24))
	_order_panel.position = Vector2(24, 22)
	add_child(_order_panel)
	_bubble_label = _label(24)
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble = _panel(_bubble_label, Color.WHITE, 24)
	add_child(_bubble)
	_hint_label = _label(26, Color.WHITE)
	_hint = _panel(_hint_label, Color(0.10, 0.13, 0.20, 0.88), 26)
	add_child(_hint)
	_toast = _label(34, Color.WHITE)
	_toast.add_theme_color_override("font_outline_color", INK)
	_toast.add_theme_constant_override("outline_size", 12)
	_toast.modulate.a = 0.0
	add_child(_toast)
	_make_bar()
	_logo = _label(92, Color(1.0, 0.95, 0.84))
	_logo.text = "ねむり森のカフェ"
	_logo.add_theme_color_override("font_outline_color", Color(0.42, 0.18, 0.12))
	_logo.add_theme_constant_override("outline_size", 26)
	_logo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	_logo.add_theme_constant_override("shadow_offset_y", 8)
	add_child(_logo)
	_shade = ColorRect.new()
	_shade.color = Color(0.03, 0.06, 0.11, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_card_label = RichTextLabel.new()
	_card_label.bbcode_enabled = true
	_card_label.fit_content = true
	_card_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_card_label.scroll_active = false
	_card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_label.add_theme_color_override("default_color", INK)
	_card_label.add_theme_font_size_override("normal_font_size", 25)
	_card_label.add_theme_font_override("normal_font", load("res://fonts/MPLUSRounded1c-Bold.ttf"))
	_card = _panel(_card_label, CREAM, 30, Color(0.62, 0.40, 0.24))
	var sb := _card.get_theme_stylebox("panel") as StyleBoxFlat
	sb.content_margin_left = 54; sb.content_margin_right = 54; sb.content_margin_top = 24; sb.content_margin_bottom = 24
	add_child(_card)
	for n in [_order_panel, _bubble, _hint, _bar, _card, _shade]: n.hide()

func _make_bar() -> void:
	_bar = Control.new()
	_bar.size = Vector2(560, 150)
	add_child(_bar)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", _box(CREAM, 24, Color(0.62, 0.40, 0.24)))
	bg.size = _bar.size
	_bar.add_child(bg)
	var t := _label(24)
	t.text = "オーブンの火かげん！ まん中で E をおしてね"
	t.size = Vector2(560, 40); t.position.y = 16
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar.add_child(t)
	for z in [[0.5, Color(0.80, 0.72, 0.62)], [0.2, GOLD], [0.07, RED]]:
		var r := ColorRect.new()
		r.color = z[1]
		r.size = Vector2(480 * z[0] * 2.0, 34)
		r.position = Vector2(280 - r.size.x / 2.0, 82)
		_bar.add_child(r)
	_marker = ColorRect.new()
	_marker.color = INK
	_marker.size = Vector2(10, 54)
	_bar.add_child(_marker)

func _center(c: Control, y: float) -> void:
	var v := get_viewport().get_visible_rect().size
	c.reset_size()
	c.position = Vector2((v.x - c.size.x) / 2.0, v.y * y - c.size.y / 2.0)

func order(t: String) -> void:
	_order.text = t
	_order_panel.visible = t != ""
	_order_panel.reset_size()

func hint(t: String) -> void:
	_hint.visible = t != ""
	if _hint_label.text != t: _hint_label.text = t
	if t != "": _center(_hint, 0.90)

func bubble(t: String, world: Vector3, cam: Camera3D) -> void:
	_bubble.visible = t != "" and not cam.is_position_behind(world)
	if not _bubble.visible: return
	if _bubble_label.text != t: _bubble_label.text = t
	_bubble.reset_size()
	var p := cam.unproject_position(world)
	var v := get_viewport().get_visible_rect().size
	_bubble.position = Vector2(clampf(p.x - _bubble.size.x / 2.0, 16, v.x - _bubble.size.x - 16), p.y - _bubble.size.y)
	if p.y > v.y + 40 or p.y < 0 or p.x < -80 or p.x > v.x + 80: _bubble.hide()

func toast(t: String, c := Color.WHITE) -> void:
	_toast.text = t
	_toast.add_theme_color_override("font_color", c)
	_center(_toast, 0.30)
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_toast, "position:y", _toast.position.y - 26, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(_toast, "modulate:a", 0.0, 0.5).set_delay(1.1)

func bar(on: bool, p := 0.0) -> void:
	_bar.visible = on
	if not on: return
	var v := get_viewport().get_visible_rect().size
	_bar.position = Vector2((v.x - 560) / 2.0, v.y * 0.68)
	_marker.position = Vector2(40 + 480 * p - 5, 72)

func logo(on: bool) -> void:
	_logo.visible = on
	if on: _center(_logo, 0.17)

func card(t: String, y := 0.5, shade := 0.5) -> void:
	_card.visible = t != ""
	_shade.visible = t != "" and shade > 0.0
	_shade.color.a = shade
	if t == "": return
	_card_label.text = t
	_center(_card, y)
	await get_tree().process_frame
	if _card.visible: _center(_card, y)
