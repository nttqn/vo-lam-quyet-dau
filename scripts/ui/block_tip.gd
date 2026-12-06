class_name BlockTip
extends Control
## Teaches blocking when it matters (1.7.0): in one of the first story duels,
## once the hero has eaten a few blows without a single block, the foe slows to
## one easy punch at a time and the pad points backwards, until one is blocked
## or the tries run out. Nothing in the sim is touched except the foe's inputs
## (which the replay records), so saved fights still play back.
## 1.8.1: the 1.7.0 window worked for 23% of players (46 of 198), because a
## punch is over in a blink. Now each punch's wind-up runs in slow motion
## until the stick is pulled back, with a big "LÙI!" call; three punches
## (was one every 1.3 s for 9 s), a reward for the block, and the lesson comes
## back in the next duel if it still failed.
## h.tips.block = done. Funnel: t_blk (shown), t_blk_ok (blocked one),
## t_blk_ok1/2/3 (on which punch), t_blk_miss (all three hit).
## 1.10.0: still only 27.6% blocked one (163 of 591). The first punch of the
## lesson is now blocked FOR the player (the stick is pulled back for them on
## its last wind-up frames, recorded like any input, so replays hold), with a
## "see? now you" call; three more punches are theirs. Funnel t_blk_assist.

const AFTER_HITS := 3
const PUNCHES := 4         # the first one is blocked for the player
const SLOW := 0.12         # Engine.time_scale while a punch winds up and the stick is not back
const GAP := 70            # sim frames between the foe's punches

var fs: FightScene
var on := false
var _hits := 0
var _blocks := 0
var _frame := 0
var _thrown := 0           # punches thrown while on
var _hit_on := 0           # of those, how many landed
var _next := 0             # frame of the next punch
var _over := false
var _slow := false
var _box: PanelContainer
var _call: Label
var _assist := false       # the stick was held back for the player on punch 1
var _assisted := false     # the shown block is done
var _lbl: Label

func _init(p_fs: FightScene) -> void:
	fs = p_fs

## Story duels 2-4 of region 1 (and the ones after, while not learned).
static func due(h: Dictionary, r: int, s: int) -> bool:
	return r == 0 and s in [1, 2, 3, 4, 5] and int(h.get("gen", 0)) >= 17 and not Dictionary(h.get("tips", {})).get("block", false)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = Tutorial.tip_box()
	_box.visible = false
	add_child(_box)
	var l := UI.label("Đối thủ sắp ra đòn! Kéo cần về phía SAU (xa đối thủ) và GIỮ để đỡ. Xem sư phụ đỡ mẫu một lần.", 27, Color(1, 0.96, 0.88), UI.bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(760, 0)
	_box.add_child(l)
	_lbl = l
	# the big call while time runs slow
	_call = UI.label("◀ LÙI ĐỂ ĐỠ!", 64, Color(1.0, 0.86, 0.35), UI.bold)
	_call.add_theme_constant_override("outline_size", 14)
	_call.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_call.offset_left = -500
	_call.offset_right = 500
	_call.offset_top = 130    # over the floor, below the fighters' chests
	_call.offset_bottom = 210
	_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call.visible = false
	add_child(_call)

func enemy_input(ein: Dictionary) -> Dictionary:
	_frame += 1
	if not on:
		return ein
	var me: Fighter = fs.sim.f[1]
	var dx: float = fs.sim.f[0].x - me.x
	if absf(dx) > 1.4:
		return {"mx": 1 if dx > 0 else -1}
	if _frame >= _next and me.is_free() and _thrown < PUNCHES:
		_thrown += 1
		_next = _frame + GAP
		return {"btn": "p"}
	return {}

## The first punch of the lesson: on its last wind-up frames the stick is
## held back for the player (unless they already do it themselves).
func player_input(inp: Dictionary) -> Dictionary:
	if not on or _assisted or _thrown != 1:
		return inp
	var me: Fighter = fs.sim.f[1]
	# from the last wind-up frames through the active ones, until it connects
	if me.state != Fighter.ATTACK or me.move.is_empty() or me.sf < int(me.move.get("st", 0)) - 3:
		return inp
	var p: Fighter = fs.sim.f[0]
	if int(inp.get("mx", 0)) == -p.facing and not _assist:
		return inp   # already doing it: their own block
	_assist = true
	return {"mx": -p.facing}

## The foe's punch is still winding up (not yet able to land).
func _winding() -> bool:
	var me: Fighter = fs.sim.f[1]
	return me.state == Fighter.ATTACK and not me.move.is_empty() and me.sf < int(me.move.get("st", 0)) + 1

func after_tick() -> void:
	if _over:
		return
	for e in fs.sim.events:
		if e.t == "hit" and int(e.i) == 0:
			_hits += 1
			if on:
				_hit_on += 1
		elif e.t == "block" and int(e.i) == 0:
			if on and _assist and not _assisted:   # the shown block
				_assisted = true
				Funnel.device("t_blk_assist")
				if "--blocktip" in OS.get_cmdline_user_args():
					print("BLOCKTIP assisted block at frame %d" % _frame)
				fs.fx.text(Vector3(fs.sim.f[0].x, 2.4, 0.3), "Đỡ như vậy đó!", Color(0.6, 0.85, 1.0))
				_lbl.text = L.t("Thấy chưa? Kéo cần về SAU và GIỮ là đỡ được. Giờ đến lượt bạn!")
				continue
			_blocks += 1
			if on:
				fs.fx.text(Vector3(fs.sim.f[0].x, 2.4, 0.3), "Đỡ được!", Color(0.6, 0.85, 1.0))
	if fs.sim.phase != FightSim.FIGHT:
		if on:
			_stop(false)
		return
	if on:
		if _blocks > 0:
			Funnel.device("t_blk_ok")
			Funnel.device("t_blk_ok%d" % clampi(_thrown - 1, 1, PUNCHES - 1))
			# a taste of why: energy for the counter
			var p: Fighter = fs.sim.f[0]
			p.en = minf(Fighter.EN_MAX, p.en + 15.0)
			fs.fx.text(Vector3(p.x, 2.9, 0.3), "+15 Nội lực", Color(1.0, 0.86, 0.35))
			Game.sfx("click")
			_stop(true)
		elif _thrown >= PUNCHES and _hit_on >= PUNCHES - (1 if _assist else 0) and fs.sim.f[1].is_free():
			Funnel.device("t_blk_miss")
			if "--blocktip" in OS.get_cmdline_user_args():
				print("BLOCKTIP miss: thrown %d hit %d" % [_thrown, _hit_on])
			_stop(false)
	elif _blocks >= 2:
		_stop(true)   # already knows
	elif _hits >= AFTER_HITS and _blocks == 0:
		on = true
		_next = _frame + 30
		_box.visible = true
		fs.pad.hint = "back"
		Funnel.device("t_blk")
		Game.sfx("click")

func _stop(learned: bool) -> void:
	_over = true
	if on:
		fs.pad.hint = ""
	on = false
	_box.visible = false
	_set_slow(false)
	if learned and not Game.hero.is_empty():
		Game.hero.tips["block"] = true

func _set_slow(v: bool) -> void:
	if v == _slow:
		return
	_slow = v
	_call.visible = v
	if v:
		Engine.time_scale = SLOW
	elif Engine.time_scale < 1.0 and fs._slowmo <= 0.0:
		Engine.time_scale = 1.0

func _process(_delta: float) -> void:
	if not on or fs.paused:
		if _slow and fs.paused:
			_set_slow(false)
		return
	var back: bool = fs.sim.f[0].hold_back
	_set_slow(_winding() and not back)
	if _slow:
		_call.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)

func _exit_tree() -> void:
	if _slow:
		Engine.time_scale = 1.0
