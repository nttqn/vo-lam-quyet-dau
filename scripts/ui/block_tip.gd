class_name BlockTip
extends Control
## Teaches blocking when it matters (1.7.0): in one of the first story duels,
## once the hero has eaten a few blows without a single block, the foe slows to
## one easy punch at a time and the pad points backwards, until one is blocked or
## a few seconds have passed. Nothing in the sim is touched except the foe's
## inputs (which the replay records), so saved fights still play back.
## h.tips.block = done. Funnel: t_blk (shown), t_blk_ok (blocked one).

const AFTER_HITS := 4
const MAX := 9.0

var fs: FightScene
var on := false
var _hits := 0
var _blocks := 0
var _t := 0.0
var _frame := 0
var _over := false
var _box: PanelContainer

func _init(p_fs: FightScene) -> void:
	fs = p_fs

## Story duels 2-4 of region 1, until learned.
static func due(h: Dictionary, r: int, s: int) -> bool:
	return r == 0 and s in [1, 2, 3] and int(h.get("gen", 0)) >= 17 and not Dictionary(h.get("tips", {})).get("block", false)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = Tutorial.tip_box()
	_box.visible = false
	add_child(_box)
	var l := UI.label("Đối thủ sắp ra đòn! Kéo cần về phía SAU (xa đối thủ) để đỡ.", 27, Color(1, 0.96, 0.88), UI.bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(760, 0)
	_box.add_child(l)

func enemy_input(ein: Dictionary) -> Dictionary:
	_frame += 1
	if not on:
		return ein
	var me: Fighter = fs.sim.f[1]
	var dx: float = fs.sim.f[0].x - me.x
	if absf(dx) > 1.4:
		return {"mx": 1 if dx > 0 else -1}
	return {"btn": "p"} if _frame % 80 == 0 else {}

func after_tick() -> void:
	if _over:
		return
	for e in fs.sim.events:
		if e.t == "hit" and int(e.i) == 0:
			_hits += 1
		elif e.t == "block" and int(e.i) == 0:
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
			_stop(true)
	elif _blocks >= 2:
		_stop(true)   # already knows
	elif _hits >= AFTER_HITS and _blocks == 0:
		on = true
		_t = 0.0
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
	if learned and not Game.hero.is_empty():
		Game.hero.tips["block"] = true

func _process(delta: float) -> void:
	if on and not fs.paused:
		_t += delta
		if _t > MAX:
			_stop(false)
