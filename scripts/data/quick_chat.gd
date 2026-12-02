class_name QuickChat
extends RefCounted
## Chat nhanh (1.8.0, like Kiếm Hiệp 1.24.0): ready-made lines and emotes
## behind the smiley next to the chat box.
##
## A line is sent as its Vietnamese text, so older apps show it as if it were
## typed, and each reader's app shows it in their own language (shown()).
## Nothing new is stored and firestore.rules is unchanged.

const PHRASES := [
	"Chào mọi người!",
	"Cảm ơn nhé!",
	"Không có gì.",
	"Xin lỗi.",
	"Chúc mừng!",
	"Đánh hay lắm!",
	"Đi đánh Boss Thế Giới không?",
	"Môn phái mình cố lên!",
	"Tỉ võ với mình không?",
	"Phái nào mạnh nhất vậy?",
	"Cần giúp gì không?",
	"Tôi là người mới, xin chỉ giáo.",
	"Đợi mình chút.",
	"Hẹn gặp lại!",
	"Chúc ngủ ngon!",
	"Tôi nói tiếng Việt.",
	"Tôi nói tiếng Trung.",
	"Tôi nói tiếng Hàn.",
	"Tôi nói tiếng Anh.",
]

## Emotes: the same in every language, added to what is being typed.
const EMOTES := ["👋", "👍", "🙏", "😂", "😭", "😡", "❤️", "🔥", "💪", "🎉", "⚔️", "🐉"]

## The text as the reader sees it: a quick line in their language, anything
## else as it was written.
static func shown(text: String) -> String:
	return L.t(text) if text in PHRASES else text
