class_name DawmanaProgressionData
extends RefCounted
## Phase 4 — جداول بيانات التقدم والاقتصاد للعبة «ضومنة».
## كل الأرقام هنا بس، عشان تعديل التوازن يبقى من مكان واحد من غير لمس المنطق.
## العملة واحدة: «رصيد» (credits). مفيش عملة تانية ولا شراء حقيقي في المرحلة دي.

const STARTING_CREDITS := 1000          # رصيد البداية المتفق عليه
const STARTING_COFFEE := 5              # قهوة = طاقة دخول ماتشات القهاوي العالية
const MAX_COFFEE := 5
const COFFEE_REGEN_SECONDS := 1800      # قهوة تتجدد كل 30 دقيقة
const XP_PER_LEVEL_BASE := 100          # XP المستوى = BASE * المستوى الحالي

# مكافأة الدخول اليومي: سلسلة 7 أيام وبعدين تعيد من الأول (اليوم السابع أكبر).
const LOGIN_REWARDS: Array[int] = [50, 75, 100, 125, 150, 200, 400]

# عجلة الحظ اليومية: وزن = احتمال نسبي. النوع: credits / coffee / xp
const WHEEL_SEGMENTS: Array[Dictionary] = [
	{"id": "c50",   "type": "credits", "amount": 50,   "weight": 30, "label_ar": "50 رصيد",   "label_en": "50 credits"},
	{"id": "c100",  "type": "credits", "amount": 100,  "weight": 22, "label_ar": "100 رصيد",  "label_en": "100 credits"},
	{"id": "xp40",  "type": "xp",      "amount": 40,   "weight": 16, "label_ar": "40 خبرة",   "label_en": "40 XP"},
	{"id": "cof2",  "type": "coffee",  "amount": 2,    "weight": 12, "label_ar": "قهوتين",    "label_en": "2 coffee"},
	{"id": "c250",  "type": "credits", "amount": 250,  "weight": 10, "label_ar": "250 رصيد",  "label_en": "250 credits"},
	{"id": "c500",  "type": "credits", "amount": 500,  "weight": 6,  "label_ar": "500 رصيد",  "label_en": "500 credits"},
	{"id": "c1000", "type": "credits", "amount": 1000, "weight": 3,  "label_ar": "1000 رصيد", "label_en": "1000 credits"},
	{"id": "c2500", "type": "credits", "amount": 2500, "weight": 1,  "label_ar": "2500 رصيد", "label_en": "2500 credits"},
]

# مهام يومية: بيتم اختيار 3 كل يوم بشكل ثابت حسب رقم اليوم (نفس المهام طول اليوم).
# metric = عدّاد في stats اليومية: matches / wins / points / qafala / wheel / shop
const DAILY_MISSIONS: Array[Dictionary] = [
	{"id": "play_3",    "metric": "matches", "target": 3,   "reward_credits": 100, "reward_xp": 30, "label_ar": "العب 3 ماتشات",          "label_en": "Play 3 matches"},
	{"id": "win_2",     "metric": "wins",    "target": 2,   "reward_credits": 150, "reward_xp": 40, "label_ar": "اكسب ماتشين",            "label_en": "Win 2 matches"},
	{"id": "points_101","metric": "points",  "target": 101, "reward_credits": 120, "reward_xp": 30, "label_ar": "اجمع 101 نقطة",          "label_en": "Score 101 points"},
	{"id": "qafala_1",  "metric": "qafala",  "target": 1,   "reward_credits": 200, "reward_xp": 50, "label_ar": "اقفل قفلة واحدة",        "label_en": "Win one qafala (lock)"},
	{"id": "play_5",    "metric": "matches", "target": 5,   "reward_credits": 200, "reward_xp": 50, "label_ar": "العب 5 ماتشات",          "label_en": "Play 5 matches"},
	{"id": "win_3",     "metric": "wins",    "target": 3,   "reward_credits": 250, "reward_xp": 60, "label_ar": "اكسب 3 ماتشات",          "label_en": "Win 3 matches"},
	{"id": "points_201","metric": "points",  "target": 201, "reward_credits": 200, "reward_xp": 50, "label_ar": "اجمع 201 نقطة",          "label_en": "Score 201 points"},
	{"id": "wheel_1",   "metric": "wheel",   "target": 1,   "reward_credits": 50,  "reward_xp": 20, "label_ar": "لف عجلة الحظ",           "label_en": "Spin the lucky wheel"},
	{"id": "shop_1",    "metric": "shop",    "target": 1,   "reward_credits": 50,  "reward_xp": 20, "label_ar": "اشتري حاجة من الدكان",   "label_en": "Buy something from the shop"},
]
const DAILY_MISSION_COUNT := 3

# إنجازات مدى الحياة: metric من stats الكلية.
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_win",   "metric": "wins",    "target": 1,    "reward_credits": 100,  "label_ar": "أول فوز",              "label_en": "First win"},
	{"id": "wins_10",     "metric": "wins",    "target": 10,   "reward_credits": 300,  "label_ar": "10 فوز",               "label_en": "10 wins"},
	{"id": "wins_50",     "metric": "wins",    "target": 50,   "reward_credits": 1000, "label_ar": "50 فوز",               "label_en": "50 wins"},
	{"id": "wins_100",    "metric": "wins",    "target": 100,  "reward_credits": 2500, "label_ar": "100 فوز",              "label_en": "100 wins"},
	{"id": "matches_25",  "metric": "matches", "target": 25,   "reward_credits": 300,  "label_ar": "25 ماتش",              "label_en": "25 matches"},
	{"id": "matches_100", "metric": "matches", "target": 100,  "reward_credits": 1000, "label_ar": "100 ماتش",             "label_en": "100 matches"},
	{"id": "qafala_10",   "metric": "qafala",  "target": 10,   "reward_credits": 500,  "label_ar": "10 قفلات",             "label_en": "10 qafala locks"},
	{"id": "points_5000", "metric": "points",  "target": 5000, "reward_credits": 1000, "label_ar": "5000 نقطة",            "label_en": "5000 points"},
	{"id": "streak_5",    "metric": "best_streak", "target": 5, "reward_credits": 500, "label_ar": "5 فوز ورا بعض",        "label_en": "5-win streak"},
	{"id": "level_10",    "metric": "level",   "target": 10,   "reward_credits": 1000, "label_ar": "وصل مستوى 10",         "label_en": "Reach level 10"},
]

# مستويات القهاوي: رهان مرة واحدة أول الماتش (Phase 1 بيحجز ويسلّم).
# min_balance = أقل رصيد للدخول، min_level = أقل مستوى لاعب،
# win_bonus = مكافأة ثابتة فوق الرهان عند الفوز، loan = سلفة القهوجي الأوفلاين التجريبية،
# coffee_cost = قهوة بتتخصم عند دخول ماتش في القهوة دي (0 = دخول حر).
const CAFE_TIERS: Array[Dictionary] = [
	{"id": "shaabi",  "label_ar": "قهوة شعبي",  "label_en": "Shaabi Cafe",  "bet": 50,   "min_balance": 0,     "min_level": 1,  "win_bonus": 25,   "loan": 200,   "coffee_cost": 0},
	{"id": "credit",  "label_ar": "قهوة كريديت","label_en": "Credit Cafe",  "bet": 200,  "min_balance": 500,   "min_level": 3,  "win_bonus": 100,  "loan": 500,   "coffee_cost": 1},
	{"id": "vip",     "label_ar": "قهوة VIP",   "label_en": "VIP Cafe",     "bet": 500,  "min_balance": 2000,  "min_level": 6,  "win_bonus": 300,  "loan": 1000,  "coffee_cost": 1},
	{"id": "pro",     "label_ar": "قهوة برو",   "label_en": "Pro Cafe",     "bet": 1000, "min_balance": 5000,  "min_level": 10, "win_bonus": 750,  "loan": 2000,  "coffee_cost": 2},
	{"id": "basha",   "label_ar": "قهوة الباشا","label_en": "Basha Cafe",   "bet": 2500, "min_balance": 15000, "min_level": 15, "win_bonus": 2000, "loan": 5000,  "coffee_cost": 2},
]

# الدكان: تجميلي بس (مفيش أفضلية لعب للبيع). category: tiles / table / celebration / consumable
const SHOP_ITEMS: Array[Dictionary] = [
	{"id": "tiles_classic",  "category": "tiles",       "price": 0,    "label_ar": "ورق كلاسيك",        "label_en": "Classic tiles"},
	{"id": "tiles_ivory",    "category": "tiles",       "price": 800,  "label_ar": "ورق عاجي",          "label_en": "Ivory tiles"},
	{"id": "tiles_gold",     "category": "tiles",       "price": 3000, "label_ar": "ورق دهبي",          "label_en": "Golden tiles"},
	{"id": "tiles_neon",     "category": "tiles",       "price": 2000, "label_ar": "ورق نيون",          "label_en": "Neon tiles"},
	{"id": "table_wood",     "category": "table",       "price": 0,    "label_ar": "طرابيزة خشب",       "label_en": "Wooden table"},
	{"id": "table_marble",   "category": "table",       "price": 1500, "label_ar": "طرابيزة رخام",      "label_en": "Marble table"},
	{"id": "table_basha",    "category": "table",       "price": 5000, "label_ar": "طرابيزة الباشا",    "label_en": "Basha table"},
	{"id": "celeb_confetti", "category": "celebration", "price": 600,  "label_ar": "احتفال كونفيتي",    "label_en": "Confetti celebration"},
	{"id": "celeb_fireworks","category": "celebration", "price": 2500, "label_ar": "احتفال ألعاب نارية","label_en": "Fireworks celebration"},
	{"id": "coffee_1",       "category": "consumable",  "price": 100,  "coffee": 1, "label_ar": "قهوة واحدة",   "label_en": "1 coffee"},
	{"id": "coffee_5",       "category": "consumable",  "price": 400,  "coffee": 5, "label_ar": "5 قهاوي",      "label_en": "5 coffee"},
]

static func cafe_by_id(cafe_id: String) -> Dictionary:
	for cafe in CAFE_TIERS:
		if cafe["id"] == cafe_id:
			return cafe
	return {}

static func item_by_id(item_id: String) -> Dictionary:
	for item in SHOP_ITEMS:
		if item["id"] == item_id:
			return item
	return {}

static func mission_by_id(mission_id: String) -> Dictionary:
	for mission in DAILY_MISSIONS:
		if mission["id"] == mission_id:
			return mission
	return {}
