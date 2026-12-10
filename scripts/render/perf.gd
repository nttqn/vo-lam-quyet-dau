class_name Perf
extends RefCounted
## In-fight frame-rate guard (1.5.0). The first-fight funnel had about half of
## the phones under 20 FPS (Mali on Thường, every PowerVR even on Thấp) and
## the Play reviews said "lag". While a duel is live, FightScene feeds every
## frame here; each 2 s window is judged:
##   slow   → the 3D render scale drops one step (floor 0.5),
##   smooth → after 3 such windows in a row it climbs back 0.1 toward the
##            level's base, unless a climb was followed by a slow window
##            this session (then it stays put: no see-saw).
## The scale is saved after the fight (settings "gfx_scale"), so the next one
## starts where this one ended. Slow while already at the floor →
## `struggling`, and the result screen offers Thấp (Thường/Cao only).
## Floor: Gfx.min_scale() (0.5, Siêu nhẹ 0.4).
## Phones only: desktop runs are tests and screenshots. No Game/Funnel here
## (tools/perf_check.gd runs without autoloads): FightScene saves and reports.

const WIN := 2.0          # seconds of live fight per judged window
const STEP_DOWN := 0.15
const STEP_UP := 0.1

static var _t := 0.0
static var _n := 0
static var _good := 0
static var _floor_bad := 0
static var _since_up := 99
static var _locked := false      # a climb went slow again: no more climbing this session
static var _ft := 0.0            # whole fight: live seconds and frames
static var _fn := 0
static var struggling := false   # this fight: still slow at the floor scale
static var lowered := false      # this fight lowered the scale at least once
static var test := false         # tools/perf_check.gd: run on desktop too

static func on() -> bool:
	return test or (OS.has_feature("mobile") and not Diag.on("no_perf"))

## Frame-time split over the whole fight, summed per live frame.
## 1.8.1 summed Performance.TIME_PROCESS, but Godot reports the SLOWEST frame
## of the last second there, not this frame: "cpu ge40" was mostly hitches.
## 1.11.0 measures each part per frame instead:
##   scr = fight scripts (FightScene ticks + events + Fx, Avatar animation),
##   rc  = render setup + submit on the CPU, gpu = measured GPU time (0 where
##   the driver cannot time it, i.e. GLES3 phones),
##   hitch = share of frames longer than 2.5 frame budgets,
##   gain = FPS at the floor scale / FPS at the level's base scale: ~1 means
##   lowering the resolution did not help (not fill-bound).
static var _cpu := 0.0    # rc
static var _gpu := 0.0
static var _scr := 0.0
static var _hitch := 0
static var work_us := 0   # FightScene adds its own script time here
static var _base_fps := []   # window FPS at the base scale / at the floor
static var _floor_fps := []

static func begin_fight() -> void:
	_cpu = 0.0
	_gpu = 0.0
	_scr = 0.0
	_hitch = 0
	work_us = 0
	Avatar.cost_us = 0
	_base_fps = []
	_floor_fps = []
	if on():
		var tree := Engine.get_main_loop() as SceneTree
		if tree:
			RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)
	_t = 0.0
	_n = 0
	_good = 0
	_floor_bad = 0
	_ft = 0.0
	_fn = 0
	struggling = false
	lowered = false

## Average FPS over the live part of the last fight (0 = too short to tell).
static func fight_avg() -> float:
	return _fn / _ft if _ft > 5.0 else 0.0

## Average milliseconds per live frame of the last fight: render CPU, GPU,
## fight scripts.
static func cpu_ms() -> float:
	return _cpu / _fn if _fn > 0 else 0.0

static func scr_ms() -> float:
	return _scr / _fn if _fn > 0 else 0.0

## Funnel bucket for the hitch share: h0 (<1%), h1 (<5%), h5 (<15%), h15.
static func hitch_bucket() -> String:
	if _fn <= 0:
		return "na"
	var r := float(_hitch) / _fn
	return "h0" if r < 0.01 else ("h1" if r < 0.05 else ("h5" if r < 0.15 else "h15"))

## Funnel bucket for gain ("" = never ran at both the base scale and the floor).
static func gain_bucket() -> String:
	if _base_fps.is_empty() or _floor_fps.is_empty():
		return ""
	var g := _avg(_floor_fps) / maxf(1.0, _avg(_base_fps))
	return "g_lt105" if g < 1.05 else ("g_lt125" if g < 1.25 else "g_ge125")

static func _avg(a: Array) -> float:
	var t := 0.0
	for v in a:
		t += float(v)
	return t / maxf(1, a.size())

static func gpu_ms() -> float:
	return _gpu / _fn if _fn > 0 else 0.0

## Funnel bucket for a frame-time part: na (not measured), lt8, lt16, lt25, lt40, ge40.
static func bucket(ms: float) -> String:
	if ms <= 0.01:
		return "na"
	for b in [8, 16, 25, 40]:
		if ms < b:
			return "lt%d" % b
	return "ge40"

## The last fight ran well: average at least 85% of the level's target.
static func ran_well() -> bool:
	var a := fight_avg()
	return a > 0.0 and a >= Gfx.fight_fps() * 0.85 and not struggling

## A frame that is not a live fight frame: its script time is not counted.
static func discard() -> void:
	work_us = 0
	Avatar.cost_us = 0

## One live frame (FIGHT phase, not paused, normal speed).
static func tick(delta: float) -> void:
	if delta > 2.5 / Gfx.fight_fps():
		_hitch += 1
	delta = minf(delta, 0.25)   # one hitch is not a slow phone
	_ft += delta
	_fn += 1
	_scr += (work_us + Avatar.cost_us) / 1000.0
	work_us = 0
	Avatar.cost_us = 0
	if not on():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		var vp := tree.root.get_viewport_rid()
		_cpu += RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(vp)
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_t += delta
	_n += 1
	if _t < WIN:
		return
	var fps := _n / _t
	_t = 0.0
	_n = 0
	_since_up += 1
	var target := Gfx.fight_fps()
	var slow := fps < (26.0 if target <= 30.0 else 40.0)
	var smooth := fps >= target * 0.93
	var s := Gfx.render_scale()
	if s >= Gfx.base_scale() - 0.01:
		_base_fps.append(fps)
	elif s <= Gfx.min_scale() + 0.01:
		_floor_fps.append(fps)
	if slow:
		_good = 0
		if _since_up <= 2:
			_locked = true
		if s > Gfx.min_scale() + 0.01:
			Gfx.set_render_scale(maxf(Gfx.min_scale(), s - STEP_DOWN))
			lowered = true
		else:
			_floor_bad += 1
			if _floor_bad >= 2:
				struggling = true
	elif smooth:
		_good += 1
		if _good >= 3 and not _locked and s < Gfx.base_scale() - 0.01:
			Gfx.set_render_scale(minf(Gfx.base_scale(), s + STEP_UP))
			_good = 0
			_since_up = 0
	else:
		_good = 0
