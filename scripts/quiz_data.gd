extends RefCounted
# Memuat bank soal per tingkat kesulitan, memilih 10 soal acak tiap ronde,
# dan menyimpan tangga hadiah + checkpoint.

const QUESTIONS_PATH := "res://data/questions.json"
# Jumlah soal yang diambil dari tiap kelompok kesulitan per permainan (total 10).
const GROUP_CONFIG := [
	{"key": "mudah", "count": 5},
	{"key": "sedang", "count": 4},
	{"key": "sulit", "count": 3},
	{"key": "sangat_sulit", "count": 3},
]
const PRIZE_LADDER := [
	"Rp 100.000",
	"Rp 250.000",
	"Rp 500.000",
	"Rp 1.000.000",
	"Rp 5.000.000",
	"Rp 6.000.000",
	"Rp 7.000.000",
	"Rp 8.000.000",
	"Rp 9.000.000",
	"Rp 10.000.000",
	"Rp 50.000.000",
	"Rp 100.000.000",
	"Rp 250.000.000",
	"Rp 500.000.000",
	"Rp 1.000.000.000",
]
# Level soal (1-based) yang menjadi checkpoint aman.
const CHECKPOINT_LEVELS := [5, 10, 15]

var banks: Dictionary = {}
var questions: Array = []

func load_from(path: String = QUESTIONS_PATH) -> bool:
	banks.clear()
	questions.clear()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data = JSON.parse_string(file.get_as_text())
	if not (data is Dictionary):
		return false
	for cfg in GROUP_CONFIG:
		var key: String = cfg["key"]
		var arr = data.get(key, [])
		if arr is Array:
			banks[key] = arr
		else:
			banks[key] = []
	new_round()
	return true

func new_round() -> void:
	questions.clear()
	for cfg in GROUP_CONFIG:
		if questions.size() >= PRIZE_LADDER.size():
			break
		var key: String = cfg["key"]
		var pool: Array = (banks.get(key, []) as Array).duplicate()
		pool.shuffle()
		var take: int = mini(int(cfg["count"]), pool.size())
		for i in take:
			if questions.size() >= PRIZE_LADDER.size():
				break
			_append_question(pool[i], key)
	# Jaga-jaga bila salah satu kelompok kurang dari kuota: isi dari bank lain.
	if questions.size() < PRIZE_LADDER.size():
		var used := {}
		for q in questions:
			used[q.get("question", "")] = true
		for cfg in GROUP_CONFIG:
			if questions.size() >= PRIZE_LADDER.size():
				break
			var key: String = cfg["key"]
			for item in (banks.get(key, []) as Array):
				if questions.size() >= PRIZE_LADDER.size():
					break
				if used.has(item.get("question", "")):
					continue
				_append_question(item, key)
				used[item.get("question", "")] = true

func _append_question(source: Dictionary, group_key: String) -> void:
	var q: Dictionary = source.duplicate(true)
	q["difficulty"] = group_key
	q["prize"] = PRIZE_LADDER[questions.size()]
	questions.append(q)

func size() -> int:
	return questions.size()

func get_question(index: int) -> Dictionary:
	if index < 0 or index >= questions.size():
		return {}
	return questions[index]

func prize_amount(index: int) -> int:
	return parse_prize(str(get_question(index).get("prize", "Rp 0")))

func prize_list() -> Array[String]:
	var prizes: Array[String] = []
	for q in questions:
		prizes.append(str(q.get("prize", "Rp 0")))
	return prizes

func max_prize() -> int:
	var highest := 0
	for i in questions.size():
		highest = maxi(highest, prize_amount(i))
	return highest

func path_prize_text(index: int) -> String:
	return str(get_question(index).get("prize", "Rp 0"))

func checkpoint_indices() -> Array[int]:
	var result: Array[int] = []
	for level in CHECKPOINT_LEVELS:
		var idx: int = level - 1
		if idx >= 0 and idx < questions.size() and not result.has(idx):
			result.append(idx)
	return result

func is_checkpoint(index: int) -> bool:
	return checkpoint_indices().has(index)

func checkpoint_prizes() -> Array[String]:
	var prizes: Array[String] = []
	for idx in checkpoint_indices():
		prizes.append(path_prize_text(idx))
	return prizes

func jackpot_amount() -> int:
	if questions.is_empty():
		return 0
	return prize_amount(questions.size() - 1)

static func parse_prize(text: String) -> int:
	var digits := ""
	for ch in text:
		if ch in "0123456789":
			digits += ch
	if digits.is_empty():
		return 0
	return int(digits)

static func format_prize(amount: int) -> String:
	var digits := str(maxi(amount, 0))
	var formatted := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		formatted = digits[i] + formatted
		count += 1
		if count % 3 == 0 and i > 0:
			formatted = "." + formatted
	return "Rp " + formatted

static func format_compact(amount: int) -> String:
	if amount >= 1_000_000_000:
		var millions := float(amount) / 1_000_000_000.0
		if is_equal_approx(millions, round(millions)):
			return "Rp %d M" % int(round(millions))
		return "Rp %.1f M" % millions
	if amount >= 1_000_000:
		return "Rp %d jt" % int(round(float(amount) / 1_000_000.0))
	if amount >= 1_000:
		return "Rp %d rb" % int(round(float(amount) / 1_000.0))
	return "Rp %d" % amount
