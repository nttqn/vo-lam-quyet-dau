class_name UnlockPanel
extends Control
## "Mở khóa": the fight modes that have just opened (Unlock.fresh), each with
## its gift and a button straight into it. Opening the panel gives the gifts.

## id -> art key in assets/ui/menu + where "Thử ngay" goes.
static func go(id: String) -> void:
	match id:
		"dungeon": Game.goto(DungeonScreen.new())
		"arena": Flow.start_arena(0)
		"duel": Game.goto(DuelScreen.new())
		"tower": Flow.start_tower(Tower.best(Game.hero) + 1)
		"songhung": Game.goto(SongHungScreen.new())
		"wboss": Game.goto(WBossScreen.new())
		"tongsu": Game.goto(TongSuScreen.new())
		"km": Game.goto(KinhMachScreen.new())
		"lenhbai": Game.goto(LenhBaiScreen.new())
		"path7": Game.goto(Path7Screen.new())

var ids: Array
var on_close: Callable

func _init(p_ids: Array) -> void:
	ids = p_ids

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
	c.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	var t := UI.heading("Mở Khóa!", 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for id in ids:
		v.add_child(_row(id))
		Unlock.take(Game.hero, id)
	Game.save()
	Game.sfx("levelup")
	var br := UI.hbox(0)
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(br)
	br.add_child(UI.button("Để sau", _close, 24, 200))

func _close() -> void:
	queue_free()
	if on_close.is_valid():
		on_close.call()

func _row(id: String) -> Control:
	var d: Array = Unlock.LIST[id]
	var p := UI.panel(Color(0.12, 0.08, 0.06, 0.95), UI.GOLD_D)
	var row := UI.hbox(16)
	p.add_child(row)
	var path := "res://assets/ui/menu/%s.png" % id
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(84, 84)
		row.add_child(tr)
	var info := UI.vbox(2)
	info.custom_minimum_size.x = 470
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	info.add_child(UI.label(str(d[1]), 26, UI.GOLD, UI.bold))
	var l := UI.label(str(d[2]), 19, UI.PAPER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(l)
	info.add_child(UI.label(L.f("Quà: %s", Unlock.gift_text(id)), 18, Color(0.6, 1.0, 0.65), UI.bold))
	var cb := func(): go(id)
	if id == "bequan":   # nothing banked yet: show what it is, then the rest of the hub popups
		cb = func():
			var hub = Game._current
			queue_free()
			if hub is HubScreen:
				hub._open_bq()
	var b := UI.gold_button("Xem" if id == "bequan" else "Thử ngay", cb, 22, 160)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	return p
