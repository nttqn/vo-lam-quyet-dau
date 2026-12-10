class_name Coach
extends RefCounted
## Sư Phụ Chỉ Điểm (1.6.0): reads a fight as it happens and, after a loss, says
## what went wrong and where to go next. FightScene feeds it the sim's events;
## the result travels in res.coach, the result screen shows reasons() + grow().

var d := {
	"hits": 0, "dmg": 0.0, "blocked": 0,
	"low": 0, "over": 0, "throw": 0, "proj": 0,      # hits taken, by what kind
	"low_d": 0.0, "over_d": 0.0, "throw_d": 0.0, "proj_d": 0.0,   # damage, same kinds
	"seals": 0, "timeup": false,
}

func event(e: Dictionary) -> void:
	match str(e.t):
		"hit":
			if int(e.i) != 0:
				return
			d.hits += 1
			d.dmg += float(e.dmg)
			var k := kind(e)
			if k != "":
				d[k] += 1
				d[k + "_d"] += float(e.dmg)
		"block":
			if int(e.i) == 0:
				d.blocked += 1
		"seal":
			if int(e.i) == 0:
				d.seals += 1
		"ko":
			d.timeup = bool(e.get("timeup", false))

static func kind(e: Dictionary) -> String:
	var k := str(e.get("k", "strike"))
	if k == "throw":
		return "throw"
	if k in ["proj", "rain"]:
		return "proj"
	match str(e.get("h", "mid")):
		"low": return "low"
		"over": return "over"
	return ""

## What went wrong, worst first: lines of text (at most n). c = res.coach.
static func reasons(c: Dictionary, res: Dictionary, n := 2) -> Array:
	var out := []   # [weight, text]
	var dmg := maxf(1.0, float(c.get("dmg", 0.0)))
	var hits := int(c.get("hits", 0))
	var blocked := int(c.get("blocked", 0))
	var lw := int(c.get("low", 0))
	if lw >= 3:
		out.append([float(c.low_d) / dmg, L.f("Trúng %d đòn thấp. Đứng đỡ không chặn được đòn quét: kéo cần chéo LÙI + XUỐNG để ngồi đỡ.", lw)])
	var ov := int(c.get("over", 0))
	if ov >= 3:
		out.append([float(c.over_d) / dmg, L.f("Trúng %d đòn đánh từ trên xuống. Ngồi đỡ không chặn được: đứng thẳng và giữ LÙI, hoặc Né ra sau.", ov)])
	var th := int(c.get("throw", 0))
	if th >= 2:
		out.append([float(c.throw_d) / dmg + 0.1, L.f("Bị cầm nã quật %d lần. Cầm nã phá được đỡ: khi đối thủ áp sát thì nhảy lên hoặc tung Quyền trước.", th)])
	var pj := int(c.get("proj", 0))
	if pj >= 4:
		out.append([float(c.proj_d) / dmg, L.f("Trúng %d ám khí, chưởng phong. Bấm Tiến + Né để lướt xuyên qua và áp sát.", pj)])
	if hits >= 8 and blocked * 5 < hits:
		out.append([0.45, L.f("Chỉ đỡ được %d trong %d đòn. Thấy đối thủ vung tay thì giữ LÙI, đỡ xong phản công ngay.", [blocked, hits + blocked])])
	if int(res.get("skills", 0)) <= 1 and float(res.get("seconds", 0.0)) >= 25.0:
		out.append([0.4, "Gần như chưa dùng võ công. Nội Lực đầy thì bấm nút chiêu: sát thương gấp nhiều lần đòn thường."])
	if int(res.get("max_combo", 0)) <= 2 and hits >= 5:
		out.append([0.25, "Chưa nối được combo. Đánh trúng rồi bấm Quyền tiếp 2–3 lần và kết bằng chiêu thức."])
	if int(c.get("seals", 0)) >= 2:
		out.append([0.3, L.f("Bị phong huyệt %d lần. Chiêu tăng lực hoặc hồi phục sẽ giải huyệt ngay.", int(c.seals))])
	if c.get("timeup", false):
		out.append([0.5, "Thua vì hết giờ. Ai còn nhiều máu hơn thì thắng hiệp: chủ động tấn công sớm hơn."])
	out.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	return out.slice(0, n).map(func(x): return x[1])

## The quickest way to get stronger right now: [id, label, why].
static func grow(h: Dictionary) -> Array:
	if int(h.get("free_pts", 0)) > 0:
		return ["char", "Cộng điểm tiềm năng", L.f("Còn %d điểm tiềm năng chưa cộng.", int(h.free_pts))]
	for it in h.get("bag", []):
		if it is Dictionary and Items.SLOTS.has(str(it.get("slot", ""))):
			var worn: Dictionary = h.gear.get(it.slot, {})
			if worn.is_empty() or Items.score(it) > Items.score(worn):
				return ["gear", "Mặc đồ tốt hơn", "Trong túi có món tốt hơn món đang mặc."]
	if int(h.get("skill_pts", 0)) > 0:
		return ["skill", "Nâng võ công", L.f("Còn %d điểm võ công chưa dùng.", int(h.skill_pts))]
	for slot in h.get("gear", {}):
		var g = h.gear[slot]
		if g is Dictionary and not g.is_empty() and int(g.get("plus", 0)) < 8 \
				and Items.iron_cost(g) <= Mats.count(h, "iron") and Items.upgrade_cost(g) <= int(h.gold):
			return ["gear", "Cường hóa trang bị", "Đủ vàng và Huyền Thiết để cường hóa."]
	# 1.11.0: Bế Quan has banked an hour or more: free experience, one tap away
	if BeQuan.unlocked(h) and BeQuan.hours(h) >= 1.0:
		return ["bequan", "Nhận Bế Quan", L.f("Bế Quan đã tích %s tu luyện: nhận kinh nghiệm rồi đấu lại.", BeQuan.span_text(BeQuan.hours(h)))]
	if Unlock.open(h, "dungeon") and Dungeon.left(h) > 0:
		return ["dungeon", "Vào Phó Bản", L.f("Phó Bản còn %d lượt: kiếm Huyền Thiết để cường hóa.", Dungeon.left(h))]
	if not Unlock.open(h, "arena"):
		return ["train", "Luyện Công", "Tập với mộc nhân để quen tay rồi đấu lại."]
	return ["arena", "Rèn luyện ở Lôi Đài", "Lôi Đài cho kinh nghiệm và Huyền Thiết, không giới hạn lượt."]

static func go(id: String) -> void:
	Funnel.device("f_coach")
	match id:
		"char": Game.goto(CharacterScreen.new())
		"gear": Game.goto(GearScreen.new(false))
		"skill": Game.goto(SkillScreen.new())
		"dungeon": Game.goto(DungeonScreen.new())
		"train": Flow.start_training()
		"bequan": open_bq()
		_: Flow.start_arena(0)

## Bế Quan over the current screen (the result screen: collect, then "Đấu lại"
## is right there). after(collected) runs when the panel closes.
static func open_bq(after := Callable()) -> void:
	Funnel.device("f_coach")
	var cur = Game._current
	if not (cur is Screen and (cur as Screen).ui != null):
		Game.goto(HubScreen.new())
		return
	var p := BeQuanPanel.new()
	p.on_close = func():
		if after.is_valid():
			after.call(p.collected)
	(cur as Screen).ui.add_child(p)
