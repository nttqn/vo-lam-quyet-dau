class_name Notify
extends RefCounted
## Local reminders (1.3.0, Android only: VLNotify in the VLGoogleAuth AAR).
## When the game goes to the background it schedules up to three reminders at
## 19:00 local time (tomorrow, +3 days, +7 days) and cancels them all when it
## comes back, so a player who opens the game daily never sees one. Day-1
## return was 11% and day-7 0.4% in the funnel. Off with settings["notify"].
## Silent no-op on desktop and iOS.

const _PLUGIN := "VLNotify"
const HOUR := 19
const IDS := [101, 102, 103, 107]
## Days ahead of each reminder. 1.8.1 added day 2: D1 18% fell to 10% on D2.
const AHEAD := [1, 2, 3, 7]
## 1.10.0: Bế Quan full, moved out of the night (22:00-08:00 → 08:00).
const BQ_ID := 110
static var _p: Object = null
static var _looked := false

static func _plugin() -> Object:
	if not _looked:
		_looked = true
		if Engine.has_singleton(_PLUGIN):
			_p = Engine.get_singleton(_PLUGIN)
	return _p

static func enabled() -> bool:
	return bool(Game.settings.get("notify", true))

static func allowed() -> bool:
	var p := _plugin()
	return p != null and bool(p.allowed())

## Android 13+ permission prompt, once per phone (after the first won duel).
static func ask_once() -> void:
	var p := _plugin()
	if p == null or Game.settings.get("notify_asked", false) or not enabled():
		return
	Game.settings["notify_asked"] = true
	Game.save_settings()
	p.requestPermission()

static func ask() -> void:
	var p := _plugin()
	if p:
		p.requestPermission()

static func on_foreground() -> void:
	var p := _plugin()
	if p:
		p.cancelAll()

static func on_background() -> void:
	var p := _plugin()
	if p == null:
		return
	p.cancelAll()
	if not enabled() or Game.hero.is_empty():
		return
	for i in IDS.size():
		var m := message(Game.hero, i)
		if not m.is_empty():
			p.schedule(IDS[i], seconds_to(HOUR, AHEAD[i]), m.title, m.body)
	var bq := bq_delay(Game.hero)
	if bq > 0:
		var h := Game.hero
		p.schedule(BQ_ID, bq, L.t("Bế quan đã viên mãn"),
			L.f("%s đã tu luyện đủ %d giờ: %s đang chờ nhận.", [str(h.get("name", "")), int(BeQuan.FULL_H), BeQuan.text(BeQuan.full_haul(int(h.level)))]))

## Seconds from now until the Bế Quan bank is full, shifted out of the night;
## 0 = no reminder (locked, or full within 30 minutes / already).
static func bq_delay(h: Dictionary) -> int:
	if not BeQuan.unlocked(h):
		return 0
	var secs := int(BeQuan.full_at(h) - GameClock.now())
	if secs < 1800:
		return 0
	var at := int(Time.get_unix_time_from_system()) + secs
	var local := at + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var hr := posmod(local, 86400) / 3600
	if hr >= 22:
		secs += 86400 - posmod(local, 86400) + 8 * 3600
	elif hr < 8:
		secs += 8 * 3600 - posmod(local, 86400)
	return secs

## Seconds from now until `hour`:00 local time, `days` days ahead.
static func seconds_to(hour: int, days: int) -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var now := int(Time.get_unix_time_from_system())
	var local := now + bias
	var day_start := local - posmod(local, 86400)
	return day_start + days * 86400 + hour * 3600 - local

## Reminder i (0 = tomorrow, 1 = two days, 2 = three days, 3 = a week) for hero h.
static func message(h: Dictionary, i: int) -> Dictionary:
	var name := str(h.get("name", "Hiệp khách"))
	if i <= 1 and Checkin.return_gift_tomorrow(h):
		return {"title": "Quà Tái Ngộ đang chờ",
			"body": L.f("%s, điểm danh hôm nay nhận ngay %s!", [name, Checkin.text(Checkin.reward(h, 1))])}
	if i == 1:
		var nx2 := next_stage(h)
		if not nx2.is_empty():
			return {"title": L.f("%s vẫn đang chờ", nx2.foe),
				"body": L.f("%s, trận kế ở %s chưa có người thắng. Quà điểm danh hôm nay cũng đã sẵn sàng!", [name, nx2.region])}
		return {"title": "Quà điểm danh đang chờ", "body": L.f("%s, quà điểm danh hôm nay đã sẵn sàng.", name)}
	if i == 0:
		if Revenge.pending() > 0:
			return {"title": "Món nợ Tỉ Võ chưa trả", "body": L.f("%d cao thủ đã thắng bóng của %s. Vào Phục Thù, không tốn lượt, thắng thêm nửa số điểm!", [Revenge.pending(), name])}
		var pn := int(Path7.state(h).n)
		if Path7.active(h) and pn < Path7.DAYS:
			return {"title": L.f("Hành Trình ngày %d đã mở", pn + 1), "body": L.f("%s, rương hôm nay có: %s", [name, Path7.box_text(h, pn)])}
		if WBoss.unlocked(h):
			var tomorrow := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) + 86400 + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
			var b := WBoss.today_boss(tomorrow)
			return {"title": L.f("Boss Thế Giới: %s", b.name),
				"body": L.f("%s đã xuất hiện! Cùng cả giang hồ dồn sát thương, chia thưởng theo hạng. Đừng quên điểm danh nhận quà.", b.name)}
		var nx := next_stage(h)
		if not nx.is_empty():
			return {"title": L.f("%s đang chờ %s", [nx.foe, name]),
				"body": L.f("Trận kế ở %s: %s — %s. Thắng để lên cấp và nhận trang bị mới!", [nx.region, nx.foe, nx.title])}
		return {"title": "Quà điểm danh đang chờ", "body": L.f("%s, quà điểm danh hôm nay đã sẵn sàng.", name)}
	if i == 2:
		return {"title": L.f("Giang hồ nhắc tên %s", name),
			"body": "Đã ba ngày vắng bóng. Quà điểm danh, Lôi Đài và Tháp Thí Luyện vẫn đang chờ."}
	return {"title": "Võ lâm chưa có hồi kết",
		"body": L.f("%s ơi, cao thủ khắp nơi đã mạnh lên nhiều. Quay lại luyện công kẻo tụt hạng!", name)}

## The next story duel the hero has not won ({} when the story is done).
static func next_stage(h: Dictionary) -> Dictionary:
	for r in Journey.REGIONS.size():
		for s in 6:
			if not Dictionary(h.get("stars", {})).has(Journey.stage_id(r, s)):
				var reg: Dictionary = Journey.REGIONS[r]
				return {"region": reg.name, "foe": reg.foes[s][0], "title": reg.foes[s][1]}
	return {}
