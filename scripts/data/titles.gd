class_name Titles
extends RefCounted
## Danh hiệu: earned by milestones, one worn at a time (h.title = id, "" = none).
## Earned ids stick in h.titles once met, so a new Tỉ Võ season or a reset
## never takes one away. Only the id travels to the rank board; the name is
## looked up here, so no player text is involved.

## id -> [name, colour, how to earn it]
const LIST := {
	"tan_hiep": ["Tân Hiệp Khách", Color(0.75, 0.9, 0.75), "Đạt cấp 10"],
	"chuyen_can": ["Chuyên Cần", Color(0.6, 0.85, 1.0), "Điểm danh đủ 30 ngày"],
	"giang_ho": ["Danh Chấn Giang Hồ", Color(1.0, 0.8, 0.4), "Hạ Vô Danh Lão Nhân trên Thiên Trụ Phong"],
	"nguyet_cung": ["Phá Nguyệt Cung", Color(0.75, 0.8, 1.0), "Hạ Nguyệt Cung Chủ ở Nguyệt Ảnh Cốc"],
	"ac_mong": ["Ác Mộng Hành Giả", Color(0.85, 0.6, 1.0), "Hạ một thủ lĩnh Ác Mộng"],
	"ac_mong_chu": ["Chúa Tể Ác Mộng", Color(0.95, 0.45, 1.0), "Hạ cả 8 thủ lĩnh Ác Mộng"],
	"thap_chu": ["Thủ Tháp Nhân", Color(0.7, 0.6, 1.0), "Vượt tầng 30 Tháp Thí Luyện"],
	"thap_vuong": ["Tháp Vương", Color(0.85, 0.5, 1.0), "Vượt tầng 60 Tháp Thí Luyện"],
	"loi_dai": ["Lôi Đài Bá Chủ", Color(1.0, 0.6, 0.3), "Thắng liền 20 trận Lôi Đài"],
	"tong_su": ["Tông Sư Tỉ Võ", Color(1.0, 0.55, 0.25), "Đạt 1.400 điểm Tỉ Võ trong một mùa"],
	"diet_ma": ["Diệt Ma Anh Hùng", Color(1.0, 0.4, 0.4), "Gây 20.000 sát thương lên Boss Thế Giới trong một ngày"],
	"than_binh": ["Thần Binh Chủ", Color(1.0, 0.85, 0.3), "Cường hóa một món trang bị lên +15"],
	"bach_chien": ["Bách Chiến Bách Thắng", Color(1.0, 0.7, 0.5), "Thắng tổng cộng 300 trận"],
	"cong_than": ["Công Thần Môn Phái", Color(0.95, 0.75, 0.45), "Góp 500 công trạng cho môn phái trong một tuần"],
	"de_nhat_phai": ["Đệ Nhất Môn Phái", Color(1.0, 0.82, 0.25), "Môn phái của bạn đứng đầu một tuần Tranh Hùng"],
	"ky_duyen": ["Kỳ Duyên Giang Hồ", Color(0.6, 0.9, 1.0), "Vượt qua 10 Kỳ Ngộ"],
	"tong_su_lo": ["Tông Sư Chi Lộ", Color(1.0, 0.78, 0.5), "Hoàn thành Con Đường Tông Sư"],
	"tieu_chu_thien": ["Tiểu Chu Thiên", Color(0.8, 0.65, 1.0), "Đả thông 4 huyệt Kinh Mạch"],
	"dai_chu_thien": ["Đại Chu Thiên", Color(0.92, 0.55, 1.0), "Đả thông cả 8 huyệt Kinh Mạch"],
	"lb_hiep": ["Lệnh Bài Hiệp Khách", Color(0.7, 0.95, 0.85), "Nhận bậc 30 Lệnh Bài Võ Lâm"],
	"lb_hao": ["Lệnh Bài Hào Kiệt", Color(1.0, 0.72, 0.3), "Nhận bậc 30 Hào Kiệt của Lệnh Bài Võ Lâm"],
	"thap_dai": ["Thập Đại Cao Thủ", Color(1.0, 0.62, 0.35), "Lọt top 10 bảng Tỉ Võ cuối một mùa"],
	"thien_ha": ["Thiên Hạ Đệ Nhất", Color(1.0, 0.35, 0.3), "Đứng hạng 1 bảng Tỉ Võ cuối một mùa"],
}

static func met(h: Dictionary, id: String) -> bool:
	match id:
		"tan_hiep": return int(h.level) >= 10
		"tong_su_lo": return TongSu.finished(h)
		"tieu_chu_thien": return KinhMach.opened(h) >= KinhMach.TIEU_AT
		"dai_chu_thien": return KinhMach.opened(h) >= KinhMach.LIST.size()
		"lb_hiep", "lb_hao": return LenhBai.has_title(h, id)
		"thap_dai": return int(Dictionary(h.get("duel", {})).get("best_place", 0)) in range(1, 11)
		"thien_ha": return int(Dictionary(h.get("duel", {})).get("best_place", 0)) == 1
		"chuyen_can": return Checkin.days(h) >= 30
		"giang_ho": return Dictionary(h.get("stars", {})).has("6_5")
		"nguyet_cung": return Dictionary(h.get("stars", {})).has("7_5")
		"ac_mong": return Journey.nm_bosses(h) >= 1
		"ac_mong_chu": return Journey.nm_bosses(h) >= Journey.REGIONS.size()
		"thap_chu": return Tower.best(h) >= 30
		"thap_vuong": return Tower.best(h) >= 60
		"loi_dai": return int(h.get("arena_best", 0)) >= 20
		"tong_su":
			var d: Dictionary = h.get("duel", {})
			return maxi(int(d.get("score", 0)), int(d.get("last_score", 0))) >= 1400
		"diet_ma":
			var w: Dictionary = h.get("wboss", {})
			return maxi(int(w.get("dmg", 0)), int(w.get("best", 0))) >= 20000
		"than_binh": return Achieve.max_plus(h) >= 15
		"bach_chien": return int(h.get("wins", 0)) >= 300
		"cong_than": return int(Dictionary(h.get("mp", {})).get("best", 0)) >= 500
		"de_nhat_phai": return int(Dictionary(h.get("mp", {})).get("wins", 0)) >= 1
		"ky_duyen": return int(Dictionary(h.get("kn", {})).get("done", 0)) >= 10
	return false

## Adds newly met titles to h.titles; returns their ids.
static func refresh(h: Dictionary) -> Array:
	if not (h.get("titles") is Array):
		h.titles = []
	var got: Array = h.titles
	var fresh := []
	for id in LIST:
		if not id in got and met(h, id):
			got.append(id)
			fresh.append(id)
	return fresh

static func owned(h: Dictionary) -> Array:
	refresh(h)
	return h.titles

static func name_of(id) -> String:
	return str(LIST[id][0]) if LIST.has(str(id)) else ""

static func color(id) -> Color:
	return LIST[id][1] if LIST.has(str(id)) else UI.PAPER

## The worn title's id ("" if none or not owned any more).
static func worn(h: Dictionary) -> String:
	var id := str(h.get("title", ""))
	return id if LIST.has(id) and id in owned(h) else ""

static func wear(h: Dictionary, id: String) -> void:
	h.title = id if (id == "" or id in owned(h)) else ""
