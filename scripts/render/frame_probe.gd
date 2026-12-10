extends Node
## Frame-time probe (Diag "memlog"): frame-to-frame time and the slowest frames,
## to tell steady cost from hitches. Printed every memlog_s seconds.
var _last := 0
var _ts: Array[int] = []

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_ts.append(now - _last)
	_last = now

func report() -> String:
	if _ts.is_empty():
		return ""
	var s := _ts.duplicate()
	s.sort()
	var sum := 0
	for v in s:
		sum += v
	var n := s.size()
	var big := 0
	for v in s:
		if v > 2 * s[n / 2]:
			big += 1
	var out := "FRAMES n=%d avg=%.1f p50=%.1f p95=%.1f max=%.1f hitches(>2x p50)=%d" % [n, sum / 1000.0 / n, s[n / 2] / 1000.0, s[int(n * 0.95)] / 1000.0, s[n - 1] / 1000.0, big]
	_ts.clear()
	return out
