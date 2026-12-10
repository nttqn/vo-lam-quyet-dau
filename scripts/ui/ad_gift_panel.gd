class_name AdGiftPanel
extends Control
## Quà Giang Hồ: today's three gifts, one rewarded ad each.

var on_close: Callable
var _rows: Array[Label] = []
var _info: Label
var _got: Label
var _ad: Button
var _tick := 0.0
var _changed := false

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
	var v := UI.vbox(12)
	p.add_child(v)
	var t := UI.heading("Quà Giang Hồ", 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := UI.label(L.f("Mỗi ngày %d phần quà, mỗi phần một quảng cáo. Phần sau lớn hơn phần trước.", AdGift.PER_DAY), 18, Color(0.85, 0.82, 0.75))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	for i in AdGift.PER_DAY:
		var l := UI.label("", 20, UI.PAPER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		_rows.append(l)
	_got = UI.label("", 22, Color(0.6, 1.0, 0.65), UI.bold)
	_got.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_got.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_got.visible = false
	v.add_child(_got)
	_info = UI.label("", 20, UI.GOLD, UI.bold)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	var br := UI.hbox(14)
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(br)
	_ad = UI.gold_button("▶ Xem quảng cáo nhận quà", _watch, 22, 320)
	br.add_child(_ad)
	br.add_child(UI.button("Đóng", _close, 22, 130))
	Ads.ready_changed.connect(_build)
	_build()
	Funnel.device("f_ag_open")

func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_build()

func _build() -> void:
	if not is_inside_tree():
		return
	var h := Game.hero
	var n := AdGift.taken(h)
	for i in _rows.size():
		var mark := "✓ " if i < n else ("▶ " if i == n else "· ")
		_rows[i].text = mark + L.f("Quà %d: %s", [i + 1, AdGift.text(AdGift.gift(i, int(h.level)))])
		_rows[i].modulate = Color(0.55, 0.55, 0.55) if i < n else (Color.WHITE if i == n else Color(0.8, 0.8, 0.8))
	var w := AdGift.wait_s(h)
	if w < 0:
		_info.text = L.t("Hôm nay đã nhận hết, mai quay lại nhé!")
	elif w > 0:
		_info.text = L.f("Phần quà kế sau %d:%02d", [w / 60, w % 60])
	else:
		_info.text = L.f("Còn %d/%d phần hôm nay", [AdGift.left(h), AdGift.PER_DAY])
	_ad.disabled = w != 0 or not Ads.is_ready()
	_ad.visible = w >= 0

func _watch() -> void:
	_ad.disabled = true
	if not Ads.show_rewarded(_give, Callable(), "gift"):
		var s := Game._current
		if s is Screen:
			(s as Screen).toast("Chưa có quảng cáo, thử lại sau", Color(1, 0.7, 0.5))
		_build()

func _give() -> void:
	var rw := AdGift.take(Game.hero)
	if rw.is_empty():
		return
	_changed = true
	Game.sfx("coin")
	Game.save()
	_got.visible = true
	_got.text = L.t("Đã nhận!") + "  " + AdGift.text(rw)
	if int(rw.get("levels", 0)) > 0:
		Game.sfx("levelup")
		_got.text += "\n" + L.f("Thăng cấp! Đạt cấp %d", int(Game.hero.level))
	var s := Game._current
	if s is Screen:
		(s as Screen).refresh_wallet()
	_build()

func _close() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call(_changed)
