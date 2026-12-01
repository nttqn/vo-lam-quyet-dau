class_name Tutorial
extends Control
## Trận nhập môn: the very first story duel teaches the controls, then lets the
## new hero finish it with the sect's ultimate (1.7.0: 57% skipped the old five
## lessons and 93% never reached the level the ultimate opens at).
##
## Steps: LESSONS (move, strike, skill) → FREE (the foe fights back for a few
## seconds) → ULT (the foe stands still, the ultimate is ready and kills) → DONE.
## Until the ultimate is out neither fighter can drop below a floor of HP and the
## round clock is frozen. Every step gives up after a while, so nobody is stuck;
## "Bỏ qua" skips the lessons, then the ultimate.
## Blocking is taught later, when it is needed: BlockTip.
## Funnel device steps: t_1..t_3 (lesson reached), t_skip, t_ult (shown),
## t_ult_ok (ultimate used).

const LESSONS := [
	{"id": "move", "t": "Kéo cần điều khiển bên trái về phía đối thủ để tiến lại gần.", "hint": "stick", "max": 20.0},
	{"id": "strike", "t": "Bấm Quyền hoặc Cước liên tục để tung cả chuỗi đòn.", "hint": "p", "need": 4, "max": 20.0},
	{"id": "skill", "t": "Chiêu thức tốn Nội Lực nhưng rất mạnh. Bấm nút đang sáng để tung chiêu!", "hint": "skill", "need": 1, "max": 15.0},
]
const ULT_T := "Nội Lực đã đầy! Bấm nút đang sáng để tung TUYỆT KỸ: %s"
const FLOOR_LESSON := 0.6     # both fighters during the lessons
const FLOOR_FREE := 0.3       # the hero afterwards
const FLOOR_FOE := 0.3        # the foe until the ultimate is out
const FREE_MAX := 9.0         # seconds of free fight before the ultimate
const ULT_MAX := 20.0
enum { FREE = 3, ULT = 4, DONE = 5 }   # FREE == LESSONS.size()

var fs: FightScene
var step := -1                # -1 = waiting for "Đấu!"
var _t := 0.0                 # seconds in this step
var _count := 0
var _cast := false            # the ultimate has been used
var _ult = null               # the ultimate, kept off the pad until its step
var _box: PanelContainer
var _text: Label
var _num: Label
var _skip: Button
var _auto := false            # autoplay test run: lessons time out fast

func _init(p_fs: FightScene) -> void:
	fs = p_fs

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_auto = fs.ai_p != null
	var sk: Array = fs.sim.f[0].skills
	if sk.size() > Hero.ULT_SLOT:
		_ult = sk[Hero.ULT_SLOT]
		sk[Hero.ULT_SLOT] = null
	_box = tip_box()
	_box.visible = false
	add_child(_box)
	var v := UI.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(v)
	var top := UI.hbox(10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	_num = UI.label("", 20, UI.GOLD, UI.bold)
	_num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_num)
	_skip = UI.button("Bỏ qua ›", _skip_all, 18, 130)
	top.add_child(_skip)
	_text = UI.label("", 27, Color(1, 0.96, 0.88), UI.bold)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(760, 0)
	v.add_child(_text)

## The gold-rimmed box of the lessons (also BlockTip's).
static func tip_box() -> PanelContainer:
	var b := PanelContainer.new()
	b.add_theme_stylebox_override("panel", UI.box(Color(0.08, 0.06, 0.05, 0.86), UI.GOLD, 3, 16, 18))
	b.set_anchors_preset(Control.PRESET_CENTER_TOP)
	b.offset_left = -400
	b.offset_right = 400
	b.offset_top = 160
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func lesson() -> bool:
	return step >= 0 and step < LESSONS.size()

## Started once the fight phase begins (after the intro walk-in).
func _begin(i: int) -> void:
	step = i
	_t = 0.0
	_count = 0
	fs.pad.hint = ""
	if i == ULT and _ult == null:
		step = DONE
	if step == FREE or step == DONE:
		_box.visible = false
		if step == FREE:
			fs.hud.banner("Hạ gục hắn!", "Dùng tất cả những gì vừa học", 1.6, UI.GOLD)
		return
	_box.visible = true
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, "modulate:a", 1.0, 0.25)
	if step == ULT:
		fs.sim.f[0].skills[Hero.ULT_SLOT] = _ult
		_num.text = "Tuyệt Kỹ môn phái"
		_text.text = L.f(ULT_T, str(_ult.name))
		fs.pad.hint = "s%d" % (Hero.ULT_SLOT + 1)
		Funnel.device("t_ult")
		Game.sfx("gong")
		return
	var l: Dictionary = LESSONS[i]
	_num.text = L.f("Nhập môn  %d / %d", [i + 1, LESSONS.size()])
	_text.text = l.t
	var hint: String = l.hint
	if hint == "skill":
		hint = "s%d" % (_skill_slot() + 1)
	fs.pad.hint = hint
	Funnel.device("t_%d" % (i + 1))
	Game.sfx("click")

func _skip_all() -> void:
	if lesson():
		Funnel.device("t_skip")
		_begin(FREE)
	else:
		_begin(DONE)

func _ok() -> void:
	Game.sfx("coin")
	_begin(step + 1)

## First skill slot holding a move (a new hero has one).
func _skill_slot() -> int:
	var f: Fighter = fs.sim.f[0]
	for i in mini(3, f.skills.size()):
		if f.skills[i] != null:
			return i
	return 0

## Enemy input for this frame (replaces the AI's while a lesson runs).
func enemy_input(ein: Dictionary) -> Dictionary:
	if step == FREE or step == DONE:
		return ein
	if step == ULT:   # within reach of every sect's ultimate, fists down
		var dx: float = fs.sim.f[0].x - fs.sim.f[1].x
		return {"mx": 1 if dx > 0 else -1} if absf(dx) > 1.5 and not _cast else {}
	return {}

func _floor(f: Fighter, k: float) -> void:
	if not f.dead:
		f.hp = maxf(f.hp, f.st.hp_max * k)

## Before the sim steps: HP floors, frozen clock, energy for the skill lesson.
func before_tick() -> void:
	var sim := fs.sim
	if sim.phase != FightSim.FIGHT:
		return
	if step < 0:
		_begin(0)
	var p: Fighter = sim.f[0]
	var e: Fighter = sim.f[1]
	_floor(p, FLOOR_LESSON if lesson() else FLOOR_FREE)
	if step == DONE:
		return
	sim.timer = sim.round_frames
	_floor(e, FLOOR_LESSON if lesson() else FLOOR_FOE)
	if lesson() and str(LESSONS[step].id) == "skill":
		_ready_skill(p, _skill_slot())
	if step == ULT:
		p.seal[2] = 0
		p.press[2] = 0.0
		_ready_skill(p, Hero.ULT_SLOT)

func _ready_skill(p: Fighter, slot: int) -> void:
	var m = p.skills[slot] if slot < p.skills.size() else null
	if m != null:
		p.en = maxf(p.en, minf(Fighter.EN_MAX, float(m.cost) + 1.0))
	p.cds.erase(slot)

## After the sim steps: the player's input and the frame's events.
func after_tick(_inp: Dictionary) -> void:
	if step < 0 or step == DONE:
		return
	var sim := fs.sim
	if step == FREE:
		if sim.f[1].hp <= sim.f[1].st.hp_max * 0.45 and _t > 2.0:
			_begin(ULT)
		return
	if step == ULT:
		for e in sim.events:
			if e.t == "skill" and int(e.i) == 0 and e.get("ult", false):
				_cast = true
				Funnel.device("t_ult_ok")
				# the first ultimate always ends it
				sim.f[1].hp = minf(sim.f[1].hp, sim.f[1].st.hp_max * 0.05)
				_begin(DONE)
				return
		return
	var l: Dictionary = LESSONS[step]
	match str(l.id):
		"move":
			if absf(sim.f[0].x - sim.f[1].x) < 2.0:
				_ok()
		"strike":
			for e in sim.events:
				if e.t == "hit" and int(e.by) == 0:
					_count += 1
			fs.pad.hint = "p" if _count < 2 else "k"
			if _count >= int(l.need):
				_ok()
		"skill":
			for e in sim.events:
				if e.t == "skill" and int(e.i) == 0:
					_count += 1
			if _count >= int(l.need):
				_ok()

func _process(delta: float) -> void:
	if fs.paused or step < 0 or step == DONE:
		return
	_t += delta
	var lim := FREE_MAX if step == FREE else ULT_MAX
	if lesson():
		lim = 2.5 if _auto else float(LESSONS[step].max)
	if _t > lim:
		_begin(step + 1)   # never stuck: move on without the cheer
