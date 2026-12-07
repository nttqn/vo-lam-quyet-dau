class_name MemWatch
extends RefCounted
## Field memory watch (1.10.0). Play vitals showed native aborts such as
## "Scudo ERROR: internal map failure (NO MEMORY)" inside the Adreno shader
## compiler (Sharp AQUOS R7, 12 GB, 1.9.0), while a desktop soak keeps the
## engine heap flat (~90 MB over many fights). So: measure the real process
## size on phones (VmRSS from /proc/self/status, which includes driver memory)
## and tell whether the sessions that die are the ones that grew.
##
## Every TICK_S while in the foreground: peak RSS and the engine heap are kept
## in settings["mem"] {open, peak, heap, scr}. PAUSED/close marks the session
## closed; a session still "open" at the next launch died in the foreground
## (crash, or the system killed it). TitleScreen then sends plain events
## died_rss_<bucket>, died_heap_<bucket>, died_scr_<screen>. Per phone, the
## device steps f_rss_ge<n> say how big healthy sessions get.

const TICK_S := 20.0
const BUCKETS := [300, 500, 800, 1200, 2000, 3000]

static var _peak := 0
static var _heap := 0
static var _saved_peak := 0
static var _last_save := 0
static var _reported := false

static func on() -> bool:
	return OS.get_name() in ["Android", "iOS"] or "--memwatch" in OS.get_cmdline_user_args()

## Resident size of this process in MB (-1 when /proc is not readable).
static func rss_mb() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return -1
	for _i in 80:
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return int(line.substr(6).strip_edges().to_int() / 1024)
		if line == "" and f.eof_reached():
			break
	return -1

static func bucket(mb: int) -> String:
	if mb < 0:
		return "na"
	for b in BUCKETS:
		if mb < b:
			return "lt%d" % b
	return "ge%d" % BUCKETS[-1]

## Called every TICK_S by Game.
static func tick() -> void:
	var r := rss_mb()
	var hp := int(OS.get_static_memory_usage() / 1048576)
	_heap = maxi(_heap, hp)
	if r > _peak:
		_peak = r
		for b in BUCKETS:
			if r >= b:
				Funnel.device("f_rss_ge%d" % b)
	var now := Time.get_ticks_msec()
	# write on the first tick, when the peak grew by 50 MB, or every 2 minutes (screen changes)
	if _last_save == 0 or _peak >= _saved_peak + 50 or now - _last_save > 120000:
		_store(true)

static func _store(open: bool) -> void:
	var sc := ""
	if Game._current and is_instance_valid(Game._current):
		var s: Script = Game._current.get_script()
		sc = str(s.get_global_name()) if s else str(Game._current.name)
	Game.settings["mem"] = {"open": open, "peak": _peak, "heap": _heap, "scr": sc}
	Game.save_settings()
	_saved_peak = _peak
	_last_save = Time.get_ticks_msec()

static func paused() -> void:
	if on():
		_store(false)

static func resumed() -> void:
	if on():
		_store(true)

## TitleScreen, once per launch: report a session that died in the foreground.
static func report_last() -> void:
	if _reported:   # the title screen comes back during a session: only the launch counts
		return
	_reported = true
	var m = Game.settings.get("mem")
	if not (m is Dictionary) or not bool(m.get("open", false)):
		return
	Funnel.event("died_rss_" + bucket(int(m.get("peak", -1))))
	Funnel.event("died_heap_" + bucket(int(m.get("heap", -1))))
	Funnel.event(Funnel.clean("died_scr_" + str(m.get("scr", "")).to_lower()))
	m.open = false
	Game.settings["mem"] = m
	Game.save_settings()
