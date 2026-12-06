class_name Unlock
extends RefCounted
## The hub opens step by step for heroes made in 1.7.0+ (h.gen >= 17): a level-1
## hero sees the story and the hero screens only; each feature appears at its
## level. Fight modes are introduced once by UnlockPanel with a small gift and a
## "try it now". Older heroes have everything.
## h.opened = ids already introduced.

## id -> [level, name, what it is, gift {gold, jade, mats}]; no gift = it just appears.
const LIST := {
	"quest": [2, "Nhiệm Vụ", "", {}],
	"path7": [2, "Hành Trình 7 Ngày", "Bảy ngày, mỗi ngày ba việc nhỏ và một rương. Rương ngày 7: Y Phục cao cấp của môn phái (+5% Công và Nội công).", {"jade": 5}],
	"bequan": [3, "Bế Quan Tu Luyện", "Rời game nhân vật vẫn tu luyện, tối đa 12 giờ. Quay lại nhận kinh nghiệm, vàng và Huyền Thiết, xem quảng cáo được gấp đôi.", {"gold": 100}],
	"train": [2, "Luyện Công", "", {}],
	"gear": [3, "Trang Bị", "", {}],
	"shop": [3, "Tiệm Binh Khí", "", {}],
	"rank": [3, "Xếp Hạng", "", {}],
	"chat": [3, "Thế Giới", "", {}],
	"dungeon": [3, "Phó Bản", "Ba ải liền, rơi Huyền Thiết để cường hóa trang bị.", {"mats": {"iron": 6}}],
	"arena": [4, "Lôi Đài", "Thắng liên tiếp càng nhiều, thưởng càng lớn.", {"gold": 300}],
	"duel": [5, "Tỉ Võ", "So tài với bóng của người chơi khác, leo hạng hàng tuần.", {"jade": 5}],
	"tower": [5, "Tháp Thí Luyện", "Leo từng tầng, mỗi tầng một luật lạ.", {"mats": {"charm": 1}}],
	"monphai": [5, "Môn Phái Tranh Hùng", "", {}],
	"outfit": [6, "Y Phục", "", {}],
	"songhung": [8, "Song Hùng", "Mang hai nhân vật vào trận, đổi người giữa chừng.", {"mats": {"star": 1}}],
	"wboss": [10, "Boss Thế Giới", "Cùng cả giang hồ đánh boss mỗi ngày.", {"jade": 5}],
	"tongsu": [10, "Con Đường Tông Sư", "Sáu chương mục tiêu từ cấp 10 đến 30, mỗi việc một phần thưởng.", {"jade": 5}],
	"lenhbai": [5, "Lệnh Bài Võ Lâm", "Mùa 4 tuần, 30 bậc: đánh trận và làm nhiệm vụ để lên bậc, mỗi bậc một phần thưởng.", {"jade": 5}],
	"km": [20, "Kinh Mạch", "Đả thông tám mạch, tăng chỉ số vĩnh viễn. Vào từ Nhân Vật.", {"mats": {"dan": 6}}],
}
## Introduced to every hero, also those made before 1.7.0 (new in 1.8.0).
const ALL_GENS := ["tongsu", "km", "lenhbai", "bequan"]   # bequan: 1.10.0

static func stepwise(h: Dictionary) -> bool:
	return int(h.get("gen", 0)) >= 17

static func level(id: String) -> int:
	return int(LIST[id][0]) if LIST.has(id) else 1

static func open(h: Dictionary, id: String) -> bool:
	return not stepwise(h) or int(h.level) >= level(id)

## Open fight modes the hero has not been shown yet.
static func fresh(h: Dictionary) -> Array:
	var ids: Array = LIST.keys() if stepwise(h) else ALL_GENS
	return ids.filter(func(id): return int(h.level) >= level(id) and not Dictionary(LIST[id][3]).is_empty() and not id in h.get("opened", []))

## What introducing a feature gives, as text.
static func gift_text(id: String) -> String:
	return Checkin.text(LIST[id][3])

## Marks a feature as introduced and gives its gift.
static func take(h: Dictionary, id: String) -> void:
	if not (h.get("opened") is Array):
		h.opened = []
	if id in h.opened:
		return
	h.opened.append(id)
	var g: Dictionary = LIST[id][3]
	h.gold = int(h.gold) + int(g.get("gold", 0))
	h.jade = int(h.jade) + int(g.get("jade", 0))
	Mats.give(h, g.get("mats", {}))

## The next level that opens something: [level, [names]] or [].
static func next(h: Dictionary) -> Array:
	if not stepwise(h):
		return []
	var lv := 999
	for id in LIST:
		if level(id) > int(h.level):
			lv = mini(lv, level(id))
	if lv == 999:
		return []
	return [lv, LIST.keys().filter(func(id): return level(id) == lv).map(func(id): return LIST[id][1])]
