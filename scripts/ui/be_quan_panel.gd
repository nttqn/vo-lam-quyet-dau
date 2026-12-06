class_name BeQuanPanel
extends Control
## Bế Quan Tu Luyện: hours banked, the haul, "Nhận" or a rewarded ad for ×2.

var on_close: Callable
var _info: Label
var _bar: ProgressBar
var _haul: Label
var _take: Button
var _ad: Button
var collected := false

func _init(p_on_close := Callable()) -> void:
	on_close = p_on_close

func _ready() -> void:
	add_to_group("modal")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(760, 0)
	c.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	var t := UI.heading("Bế Quan Tu Luyện", 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := UI.label(L.f("Rời game nhân vật vẫn tu luyện, tối đa %d giờ. Đầy rồi thì không tích thêm, nhớ quay lại nhận.", int(BeQuan.FULL_H)), 18, Color(0.85, 0.82, 0.75))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	_info = UI.label("", 24, UI.PAPER, UI.bold)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 18)
	_bar.max_value = BeQuan.FULL_H
	_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.75, 0.3)
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.set_corner_radius_all(8)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", bg)
	v.add_child(_bar)
	_haul = UI.label("", 22, Color(0.6, 1.0, 0.65), UI.bold)
	_haul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_haul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_haul)
	var br := UI.hbox(14)
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(br)
	_ad = UI.gold_button("▶ Quảng cáo: nhận x2", _take_ad, 22, 260)
	br.add_child(_ad)
	_take = UI.button("Nhận", _take_one, 22, 150)
	br.add_child(_take)
	br.add_child(UI.button("Đóng", _close, 22, 130))
	Ads.ready_changed.connect(_build)
	_build()
	Funnel.device("g_bq_open")

func _build() -> void:
	if not is_inside_tree():
		return
	var h := Game.hero
	var hrs := BeQuan.hours(h)
	_bar.value = hrs
	if collected:
		return
	var ok := BeQuan.ready(h)
	_info.text = (L.f("Đã tu luyện đủ %d giờ — viên mãn!", int(BeQuan.FULL_H)) if BeQuan.full(h)
		else L.f("Đã tu luyện %s / %d giờ", [BeQuan.span_text(hrs), int(BeQuan.FULL_H)]))
	_haul.text = BeQuan.text(BeQuan.haul(h)) if ok else L.f("Tu luyện ít nhất %d phút mới nhận được. Đầy %d giờ: %s", [int(BeQuan.MIN_MIN), int(BeQuan.FULL_H), BeQuan.text(BeQuan.full_haul(int(h.level)))])
	_take.disabled = not ok
	_ad.disabled = not ok or not Ads.is_ready()

func _take_one() -> void:
	_give(1)

func _take_ad() -> void:
	_ad.disabled = true
	if not Ads.show_rewarded(func(): _give(2), Callable(), "bq"):
		_ad.disabled = false
		var s := Game._current
		if s is Screen:
			(s as Screen).toast("Chưa có quảng cáo, thử lại sau", Color(1, 0.7, 0.5))

func _give(mult: int) -> void:
	if collected:
		return
	var rw := BeQuan.collect(Game.hero, mult)
	if rw.is_empty():
		return
	collected = true
	Game.sfx("coin")
	Game.save()
	_info.text = L.t("Đã nhận x2!") if mult > 1 else L.t("Đã nhận!")
	_info.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	_haul.text = BeQuan.text(rw)
	if int(rw.get("levels", 0)) > 0:
		Game.sfx("levelup")
		_haul.text += "\n" + L.f("Thăng cấp! Đạt cấp %d", int(Game.hero.level))
	_take.visible = false
	_ad.visible = false
	var s := Game._current
	if s is Screen:
		(s as Screen).refresh_wallet()

func _close() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()
