extends Control
## Main UI prototype controller for "waiting for the pitchdrop".

const SHOP_ITEM_SCENE := preload("res://scenes/components/shop_item.tscn")
const SUPERNOVA_SCENE := preload("res://scenes/supernova_3d.tscn")
const BLACK_HOLE_SCENE := preload("res://scenes/black_hole_3d.tscn")

const EXPERIMENTS: Array[Dictionary] = [
	{
		"id": "pitch_drop",
		"label": "1. ピッチドロップ",
		"goal": "目標：太陽の超新星爆発を待つ",
		"duration": 3153600000.0, # 100 Years
		"min_clear_seconds": 60.0,
	},
	{
		"id": "supernova",
		"label": "2. 太陽の超新星爆発",
		"goal": "目標：白色矮星の誕生を待つ",
		"duration": 1.5768e17, # 5.0e9 Years
		"min_clear_seconds": 90.0,
	},
	{
		"id": "black_hole",
		"label": "3. ブラックホールの蒸発",
		"goal": "目標：宇宙の熱的死を待つ",
		"duration": 3.1536e107, # 1.0e100 Years
		"min_clear_seconds": 120.0,
	},
]

# In GDScript: int = 64-bit signed integer (long), float = 64-bit IEEE-754 (double).
var _tp: float = 0.0
var _click_power: int = 1
var _tp_boost_level: int = 0
var _tp_boost_phase2_level: int = 0
var _tp_boost_phase3_level: int = 0
var _accel_level: int = 0
var _click_tps_ratio: float = 0.0
var _combo_unlocked: bool = false
var _combo_charge: float = 0.0
var _combo_hold_timer: float = 0.0
var _combo_max_bonus: float = 1.0
var _click_time_unlocked: bool = false
var _click_time_base: float = 0.1
var _facility_speed_bonus_level: int = 0
var _bulk_buy_unlocked: bool = false
var _buy_mode: int = 1
var _bulk_style_active: StyleBox
var _bulk_style_normal: StyleBox
var _base_experiment_speed: float = 1.0
var _experiment_speed: float = 1.0
var _remaining_seconds: float = 3153600000.0 # 100 years
var _total_seconds: float = 3153600000.0

var _facilities: Array[Dictionary] = [
	{
		"id": "hourglass",
		"name": "砂時計",
		"desc": "+0.4 TP / 秒",
		"base_cost": 15.0,
		"cost_scale": 1.15,
		"tps": 0.4,
		"count": 0,
		"icon": "res://assets/icons/hourglass.svg",
		"flavor": "細かな砂粒が落ちるたび、わずかな時間が結晶化する。"
	},
	{
		"id": "wall_clock",
		"name": "掛け時計",
		"desc": "+4.0 TP / 秒",
		"base_cost": 200.0,
		"cost_scale": 1.15,
		"tps": 4.0,
		"count": 0,
		"icon": "res://assets/icons/wall_clock.svg",
		"flavor": "壁に掛けられた針が、規則正しく無言で時を刻みはじめた。"
	},
	{
		"id": "sundial",
		"name": "日時計",
		"desc": "+36.0 TP / 秒",
		"base_cost": 2500.0,
		"cost_scale": 1.15,
		"tps": 36.0,
		"count": 0,
		"icon": "res://assets/icons/sundial.svg",
		"flavor": "部屋の電灯の影が、太陽の代わりに盤面へ時間を落とす。"
	},
	{
		"id": "calendar",
		"name": "カレンダー",
		"desc": "+336.0 TP / 秒",
		"base_cost": 35000.0,
		"cost_scale": 1.15,
		"tps": 336.0,
		"count": 0,
		"icon": "res://assets/icons/calendar.svg",
		"flavor": "一枚めくるごとに、実験室の季節だけが静かに進んでいく。"
	},
	{
		"id": "orrery",
		"name": "太陽系儀",
		"desc": "+3,200.0 TP / 秒",
		"base_cost": 500000.0,
		"cost_scale": 1.15,
		"tps": 3200.0,
		"count": 0,
		"icon": "res://assets/icons/orrery.svg",
		"flavor": "小さな真鍮の惑星たちが、いつか迎える終わりの周回を始めた。"
	},
	{
		"id": "atomic_clock",
		"name": "原子時計",
		"desc": "+32,000.0 TP / 秒",
		"base_cost": 7500000.0,
		"cost_scale": 1.15,
		"tps": 32000.0,
		"count": 0,
		"icon": "res://assets/icons/atomic_clock.svg",
		"flavor": "セシウム原子の超微細遷移が、実験室の揺らぎすら許さぬ精度で時を刻み出す。"
	},
	{
		"id": "solar_probe",
		"name": "太陽観測衛星",
		"desc": "+350,000.0 TP / 秒",
		"base_cost": 1.5e8,
		"cost_scale": 1.15,
		"tps": 3.5e5,
		"count": 0,
		"min_phase": 1,
		"phase_first": true,
		"icon": "res://assets/icons/solar_probe.svg",
		"flavor": "耐熱シールドを太陽へ向け、コロナの嵐の中から最初の宇宙スケールTPを掬い取る。"
	},
	{
		"id": "artificial_comet",
		"name": "人工彗星",
		"desc": "+3,850,000.0 TP / 秒",
		"base_cost": 2.0e9,
		"cost_scale": 1.15,
		"tps": 3.85e6,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/artificial_comet.svg",
		"flavor": "長大な楕円軌道に放たれた氷塊が、太陽風を受けて青白い時間の尾を引く。"
	},
	{
		"id": "space_telescope",
		"name": "宇宙望遠鏡",
		"desc": "+45,500,000.0 TP / 秒",
		"base_cost": 3.0e10,
		"cost_scale": 1.15,
		"tps": 4.55e7,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/space_telescope.svg",
		"flavor": "眩い太陽の光を背に遠方の宙域へ展開され、深宇宙の星々から時間の揺らぎを観測する。"
	},
	{
		"id": "dyson_belt",
		"name": "ダイソンスフィア",
		"desc": "+560,000,000.0 TP / 秒",
		"base_cost": 4.5e11,
		"cost_scale": 1.15,
		"tps": 5.6e8,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/dyson_belt.svg",
		"flavor": "太陽の赤道面から両極へと広がる巨大な集光殻が、恒星の放射エネルギーを余さずTPへ変換する。"
	},
	{
		"id": "deep_space_probe",
		"name": "深宇宙探査機",
		"desc": "+7,000,000,000.0 TP / 秒",
		"base_cost": 7.0e12,
		"cost_scale": 1.15,
		"tps": 7.0e9,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/deep_space_probe.svg",
		"flavor": "太陽圏の境界を越えて星間空間へと旅立ち、遠い宇宙の果てから微弱な時間信号を送り返す。"
	},
	{
		"id": "cmb_observer",
		"name": "宇宙背景放射観測機",
		"desc": "+84,000,000,000.0 TP / 秒",
		"base_cost": 1.0e14,
		"cost_scale": 1.15,
		"tps": 8.4e10,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/cmb_observer.svg",
		"flavor": "絶対零度近くに冷却された観測器で宇宙最古の残光を捉え、開闢から続く時間の総量を測る。"
	},
	{
		"id": "penrose_gen",
		"name": "ペンローズ発電機",
		"desc": "+3.00e13 TP / 秒",
		"base_cost": 2.0e16,
		"cost_scale": 1.15,
		"tps": 3.0e13,
		"count": 0,
		"min_phase": 2,
		"phase_first": true,
		"icon": "res://assets/icons/penrose_gen.svg",
		"flavor": "ブラックホールのエルゴ領域に質量を投げ込み、回転エネルギーとTPを強引に掠め取る。"
	},
	{
		"id": "hawking_condenser",
		"name": "ホーキング放射凝縮器",
		"desc": "+2.60e14 TP / 秒",
		"base_cost": 3.0e17,
		"cost_scale": 1.15,
		"tps": 2.6e14,
		"count": 0,
		"min_phase": 2,
		"icon": "res://assets/icons/hawking_condenser.svg",
		"flavor": "事象の地平面から滲み出るわずかな量子ゆらぎを捕獲し、純粋な時間粒子へと凝縮する。"
	},
	{
		"id": "time_machine",
		"name": "タイムマシン",
		"desc": "+2.20e15 TP / 秒",
		"base_cost": 4.5e18,
		"cost_scale": 1.15,
		"tps": 2.2e15,
		"count": 0,
		"min_phase": 2,
		"icon": "res://assets/icons/time_machine.svg",
		"flavor": "同じ一秒をワームホールで過去へ送り返し、因果律を無視して何度もTPを搾り取る。"
	},
	{
		"id": "gravity_crystal",
		"name": "重力時間結晶炉",
		"desc": "+1.90e16 TP / 秒",
		"base_cost": 7.0e19,
		"cost_scale": 1.15,
		"tps": 1.9e16,
		"count": 0,
		"min_phase": 2,
		"icon": "res://assets/icons/gravity_crystal.svg",
		"flavor": "事象境界ギリギリの極端な重力で外宇宙の数億年を一瞬へ圧縮し、時間の結晶を精製する。"
	},
	{
		"id": "vacuum_pump",
		"name": "量子真空汲み上げ機",
		"desc": "+1.60e17 TP / 秒",
		"base_cost": 1.0e21,
		"cost_scale": 1.15,
		"tps": 1.6e17,
		"count": 0,
		"min_phase": 2,
		"icon": "res://assets/icons/vacuum_pump.svg",
		"flavor": "虚無の底をわずかに突き崩し、ゼロ点エネルギーの海から未発生の時間を直接汲み上げる。"
	},
	{
		"id": "entropy_reverser",
		"name": "エントロピー逆転機関",
		"desc": "+1.40e18 TP / 秒",
		"base_cost": 1.5e22,
		"cost_scale": 1.15,
		"tps": 1.4e18,
		"count": 0,
		"min_phase": 2,
		"icon": "res://assets/icons/entropy_reverser.svg",
		"flavor": "熱力学第二法則を力技でねじ伏せ、終わりゆく宇宙の果てから時間を逆流させる究極の機関。"
	},
]

var _researches: Array[Dictionary] = [
	{
		"id": "pitch_accel_1",
		"name": "実験加速装置",
		"desc": "実験の進行速度 x3.0 / 全TP入手量 x1.05",
		"cost": 270.0,
		"cost_scale": 2.7,
		"count": 0,
		"repeatable": true,
		"pin_top": true,
		"purchased": false,
		"effect": "accel",
		"value": 3.0,
		"tp_mult": 1.05,
		"icon": "res://assets/icons/accelerator.svg",
		"flavor": "恒温槽の温度をわずかに上げ、粘性の壁を揺さぶる。"
	},
	{
		"id": "tp_boost_all",
		"name": "TP生産強化",
		"desc": "全TP入手量 +20%",
		"cost": 75000000.0,
		"cost_scale": 1.5,
		"count": 0,
		"max_level": 10,
		"repeatable": true,
		"purchased": false,
		"effect": "tp_boost",
		"unlock_all_facilities": true,
		"value": 0.20,
		"icon": "res://assets/icons/tp_boost.svg",
		"flavor": "観測系全体の時間抽出率を底上げし、あらゆる計器からより多くのTPを汲み上げる。"
	},
	{
		"id": "hourglass_x2",
		"name": "石英粒の砂時計",
		"desc": "砂時計のTP生産量 x2.0",
		"cost": 1500.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "hourglass",
		"unlock_facility": "hourglass",
		"value": 2.0,
		"icon": "res://assets/icons/hourglass_gold.svg",
		"flavor": "極細の石英砂は摩擦を知らず、より濃密な時間を刻む。"
	},
	{
		"id": "wall_clock_x2",
		"name": "トゥールビヨン掛け時計",
		"desc": "掛け時計のTP生産量 x2.0",
		"cost": 20000.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "wall_clock",
		"unlock_facility": "wall_clock",
		"value": 2.0,
		"icon": "res://assets/icons/wall_clock_gold.svg",
		"flavor": "重力誤差を打ち消す脱進機が、壁の秒針を二倍の精度で回す。"
	},
	{
		"id": "sundial_x2",
		"name": "恒星時日時計",
		"desc": "日時計のTP生産量 x2.0",
		"cost": 250000.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "sundial",
		"unlock_facility": "sundial",
		"value": 2.0,
		"icon": "res://assets/icons/sundial_gold.svg",
		"flavor": "太陽ではなく恒星時を基準に刻まれた盤面が、電灯の影さえも鋭く切り取る。"
	},
	{
		"id": "calendar_x2",
		"name": "万年暦カレンダー",
		"desc": "カレンダーのTP生産量 x2.0",
		"cost": 3500000.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "calendar",
		"unlock_facility": "calendar",
		"value": 2.0,
		"icon": "res://assets/icons/calendar_gold.svg",
		"flavor": "めくっても終わらない永久暦が、月の重みを倍加させる。"
	},
	{
		"id": "orrery_x2",
		"name": "ケプラー式太陽系儀",
		"desc": "太陽系儀のTP生産量 x2.0",
		"cost": 50000000.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "orrery",
		"unlock_facility": "orrery",
		"value": 2.0,
		"icon": "res://assets/icons/orrery_gold.svg",
		"flavor": "楕円軌道まで再現した精密歯車が、惑星の公転に共鳴して時の奔流を生み出す。"
	},
	{
		"id": "atomic_clock_x2",
		"name": "光格子時計",
		"desc": "原子時計のTP生産量 x2.0",
		"cost": 750000000.0,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "atomic_clock",
		"unlock_facility": "atomic_clock",
		"value": 2.0,
		"icon": "res://assets/icons/atomic_clock_gold.svg",
		"flavor": "魔法波長のレーザー格子に閉じ込めた原子が、宇宙の年齢に匹敵する安定度で時を紡ぐ。"
	},
	{
		"id": "click_combo_mult",
		"name": "増幅クリック",
		"desc": "連続クリックでTP入手量が最大 x2.0 まで上昇",
		"cost": 80000.0,
		"purchased": false,
		"effect": "combo_mult",
		"unlock_facility": "sundial",
		"value": 2.0,
		"icon": "res://assets/icons/click_combo.svg",
		"flavor": "一定の律動で刻む観測が、時間の収穫効率を共鳴的に引き上げる。"
	},
	{
		"id": "click_time_skip",
		"name": "時間干渉クリック",
		"desc": "クリックごとに進行速度に応じた時間（基本 0.1秒）を進める",
		"cost": 75000000.0,
		"purchased": false,
		"effect": "click_time",
		"unlock_all_facilities": true,
		"value": 0.1,
		"icon": "res://assets/icons/click_time.svg",
		"flavor": "観測者の視線そのものが因果を押し進め、一拍ごとに実験時間を削り取る。"
	},
	{
		"id": "tp_boost_phase2",
		"name": "恒星エネルギー転用",
		"desc": "全TP入手量 +25%",
		"cost": 1.5e12,
		"cost_scale": 1.6,
		"count": 0,
		"max_level": 10,
		"repeatable": true,
		"purchased": false,
		"effect": "tp_boost_p2",
		"min_phase": 1,
		"unlock_facility": "space_telescope",
		"value": 0.25,
		"icon": "res://assets/icons/stellar_boost.svg",
		"flavor": "恒星内部の核融合出力を観測回路へ直結し、全系のTP抽出効率を飛躍させる。"
	},
	{
		"id": "solar_probe_x2",
		"name": "ラグランジュ太陽観測網",
		"desc": "太陽観測衛星のTP生産量 x2.0",
		"cost": 1.5e10,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "solar_probe",
		"unlock_facility": "solar_probe",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/solar_probe_gold.svg",
		"flavor": "重力平衡点に展開された同期衛星網が、太陽活動の微細な脈動まで逃さず捉える。"
	},
	{
		"id": "artificial_comet_x2",
		"name": "ハレー軌道共鳴彗星",
		"desc": "人工彗星のTP生産量 x2.0",
		"cost": 2.0e11,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "artificial_comet",
		"unlock_facility": "artificial_comet",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/artificial_comet_gold.svg",
		"flavor": "近日点通過のたびに再結晶化する軌道共鳴体が、双対の尾から倍の時間を振り撒く。"
	},
	{
		"id": "space_telescope_x2",
		"name": "赤外線宇宙望遠鏡",
		"desc": "宇宙望遠鏡のTP生産量 x2.0",
		"cost": 3.0e12,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "space_telescope",
		"unlock_facility": "space_telescope",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/space_telescope_gold.svg",
		"flavor": "黄金の分割鏡が塵の向こうの太古の光を捉え、時間観測の感度を倍増させる。"
	},
	{
		"id": "dyson_belt_x2",
		"name": "多層ダイソン・スウォーム",
		"desc": "ダイソンスフィアのTP生産量 x2.0",
		"cost": 4.5e13,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "dyson_belt",
		"unlock_facility": "dyson_belt",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/dyson_belt_gold.svg",
		"flavor": "軌道傾斜角をずらした幾重もの集光群が、恒星の全立体角から光を余さず刈り取る。"
	},
	{
		"id": "deep_space_probe_x2",
		"name": "原子力深宇宙探査機",
		"desc": "深宇宙探査機のTP生産量 x2.0",
		"cost": 7.0e14,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "deep_space_probe",
		"unlock_facility": "deep_space_probe",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/deep_space_probe_gold.svg",
		"flavor": "放射性同位体電池と大型アンテナにより、恒星間空間からの時間送信出力を倍加させる。"
	},
	{
		"id": "cmb_observer_x2",
		"name": "極低温CMB干渉計",
		"desc": "宇宙背景放射観測機のTP生産量 x2.0",
		"cost": 1.0e16,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "cmb_observer",
		"unlock_facility": "cmb_observer",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/cmb_observer_gold.svg",
		"flavor": "希釈冷凍機と超伝導検出器の連携により、宇宙の残光に刻まれた時間ゆらぎを倍精度で抽出する。"
	},
	{
		"id": "click_tps_synergy",
		"name": "時間流フィードバック",
		"desc": "秒間TP生産量の 1% をクリック獲得量に加算",
		"cost": 5.0e12,
		"purchased": false,
		"effect": "click_tps",
		"unlock_facility": "dyson_belt",
		"min_phase": 1,
		"value": 0.01,
		"icon": "res://assets/icons/click_synergy.svg",
		"flavor": "巨大構造物が紡ぐ時間の奔流を観測者の指先へと還流し、一撃に恒星規模の重みを与える。"
	},
	{
		"id": "click_combo_cap_p2",
		"name": "増幅クリック+",
		"desc": "増幅クリックの最大倍率を x2.5 に拡張",
		"cost": 1.5e11,
		"purchased": false,
		"effect": "combo_cap",
		"unlock_facility": "space_telescope",
		"min_phase": 1,
		"value": 2.5,
		"icon": "res://assets/icons/click_combo_p2.svg",
		"flavor": "宇宙観測網との同期により、連続クリックの共鳴限界をさらに一段階押し上げる。"
	},
	{
		"id": "click_time_skip_p2",
		"name": "時間干渉クリック+",
		"desc": "時間干渉クリックの基本進行時間を 0.15秒 に強化",
		"cost": 1.0e15,
		"purchased": false,
		"effect": "click_time_base",
		"unlock_facility": "cmb_observer",
		"min_phase": 1,
		"value": 0.15,
		"icon": "res://assets/icons/click_time_p2.svg",
		"flavor": "宇宙最古の残光を観測する視線が因果を深く貫き、一拍の重みを増大させる。"
	},
	{
		"id": "tp_boost_phase3",
		"name": "事象の地平面抽出",
		"desc": "全TP入手量 +30%",
		"cost": 1.0e20,
		"cost_scale": 3.0,
		"count": 0,
		"max_level": 10,
		"repeatable": true,
		"purchased": false,
		"effect": "tp_boost_p3",
		"min_phase": 2,
		"unlock_facility": "gravity_crystal",
		"value": 0.30,
		"icon": "res://assets/icons/bh_boost.svg",
		"flavor": "事象の地平面に刻まれたホログラフィック情報そのものを読み取り、全系のTP産出を底上げする。"
	},
	{
		"id": "penrose_gen_x2",
		"name": "超放射ペンローズ発電機",
		"desc": "ペンローズ発電機のTP生産量 x2.0",
		"cost": 2.0e18,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "penrose_gen",
		"unlock_facility": "penrose_gen",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/penrose_gen_gold.svg",
		"flavor": "ブラックホール周囲の鏡面共鳴により、エルゴ領域からの超放射増幅を倍加させる。"
	},
	{
		"id": "hawking_condenser_x2",
		"name": "量子ホーキング放射凝縮器",
		"desc": "ホーキング放射凝縮器のTP生産量 x2.0",
		"cost": 3.0e19,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "hawking_condenser",
		"unlock_facility": "hawking_condenser",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/hawking_condenser_gold.svg",
		"flavor": "事象境界で生まれる仮想粒子対を強制分離し、蒸発エネルギーの回収効率を倍にする。"
	},
	{
		"id": "time_machine_x2",
		"name": "多層ループタイムマシン",
		"desc": "タイムマシンのTP生産量 x2.0",
		"cost": 4.5e20,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "time_machine",
		"unlock_facility": "time_machine",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/time_machine_gold.svg",
		"flavor": "自己無撞着な閉じた時間的曲線を二重に折り畳み、一秒から二倍の時間粒子を取り出す。"
	},
	{
		"id": "gravity_crystal_x2",
		"name": "臨界重力時間結晶炉",
		"desc": "重力時間結晶炉のTP生産量 x2.0",
		"cost": 7.0e21,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "gravity_crystal",
		"unlock_facility": "gravity_crystal",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/gravity_crystal_gold.svg",
		"flavor": "無限に近い重力赤方偏移の中で結晶格子を成長させ、時間密度を二倍に凝縮する。"
	},
	{
		"id": "vacuum_pump_x2",
		"name": "深層量子真空汲み上げ機",
		"desc": "量子真空汲み上げ機のTP生産量 x2.0",
		"cost": 1.0e23,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "vacuum_pump",
		"unlock_facility": "vacuum_pump",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/vacuum_pump_gold.svg",
		"flavor": "偽の真空をトンネル効果でさらに深く掘り下げ、無の深淵から倍の時間を引き上げる。"
	},
	{
		"id": "entropy_reverser_x2",
		"name": "マクスウェルの悪魔",
		"desc": "エントロピー逆転機関のTP生産量 x2.0",
		"cost": 1.5e24,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "entropy_reverser",
		"unlock_facility": "entropy_reverser",
		"min_phase": 2,
		"value": 2.0,
		"icon": "res://assets/icons/entropy_reverser_gold.svg",
		"flavor": "あらゆる熱揺らぎを選別する究極の知性が、宇宙の熱的死を逆転させて倍のTPを生み出す。"
	},
	{
		"id": "facility_speed_bonus",
		"name": "時空並列同調",
		"desc": "各生産施設の所持数に応じた進行速度ボーナスを強化（Lv毎に実験室 +0.004 / 太陽 +0.02 / BH +0.04）",
		"cost": 2.0e17,
		"cost_scale": 15.0,
		"count": 0,
		"max_level": 5,
		"repeatable": true,
		"purchased": false,
		"effect": "facility_speed_bonus",
		"unlock_facility": "penrose_gen",
		"min_phase": 2,
		"value": 1.0,
		"icon": "res://assets/icons/facility_speed.svg",
		"flavor": "あらゆる時代の計器と超技術を単一の時間軸へ同期させ、その総数そのものを加速の推進力へ変える。"
	},
	{
		"id": "bulk_buy_unlock",
		"name": "一括購買プロトコル",
		"desc": "生産施設の一括購入（x1 / x10 / x100 / 最大）を解放",
		"cost": 2.0e17,
		"purchased": false,
		"effect": "bulk_buy",
		"unlock_facility": "penrose_gen",
		"min_phase": 2,
		"value": 1.0,
		"icon": "res://assets/icons/bulk_buy.svg",
		"flavor": "時空を超えて資材を同時に転送し、あらゆる施設を束で構築する購買プロトコルを確立する。"
	},
	{
		"id": "click_time_skip_p3",
		"name": "時間干渉クリック++",
		"desc": "時間干渉クリックの基本進行時間を 0.25秒 に強化",
		"cost": 1.5e23,
		"purchased": false,
		"effect": "click_time_base",
		"unlock_facility": "entropy_reverser",
		"min_phase": 2,
		"value": 0.25,
		"icon": "res://assets/icons/click_time_p2.svg",
		"flavor": "エントロピーの矢をも指先で押し進め、一撃ごとに宇宙の寿命を大きく削り取る。"
	},
]

const DEBUG_FONTS: Array[Dictionary] = [
	{"label": "Font: DotGothic16", "path": "res://assets/fonts/DotGothic16-Regular.ttf"},
	{"label": "Font: Consolas + BIZ UD", "names": ["Consolas", "BIZ UDGothic", "BIZ UDゴシック"]},
	{"label": "Font: BIZ UDGothic", "names": ["BIZ UDGothic", "BIZ UDゴシック"]},
	{"label": "Font: BIZ UDMincho", "names": ["BIZ UDMincho", "BIZ UD明朝"]},
	{"label": "Font: Yu Gothic UI", "names": ["Yu Gothic UI", "Yu Gothic"]},
	{"label": "Font: Meiryo", "names": ["Meiryo", "メイリオ"]},
	{"label": "Font: Noto Sans JP", "names": ["Noto Sans JP"]},
	{"label": "Font: Noto Serif JP", "names": ["Noto Serif JP"]},
]

var _facility_nodes: Dictionary = {}
var _research_nodes: Dictionary = {}
var _initial_facility_tps: Dictionary = {}
var _use_log_progress: bool = false
var _hovered_facility_id: String = ""
var _hovered_research_id: String = ""
var _debug_ignore_cost: bool = false
var _current_experiment_id: String = "pitch_drop"
var _supernova_3d: Supernova3D
var _black_hole_3d: BlackHole3D
var _cutscene_phase: int = 0
var _cutscene_tween: Tween
var _cutscene_vignette: float = 0.0
var _ui_bg_fade: float = 0.0
var _fade_bg_nodes: Array[CanvasItem] = []
var _empty_style: StyleBoxEmpty
var _btn_empty_styles: Dictionary = {}
var _btn_empty_applied: bool = false

@onready var _left_panel: PanelContainer = $RootMargin/Columns/LeftPanel
@onready var _right_panel: PanelContainer = $RootMargin/Columns/RightPanel
@onready var _top_chrome_panel: PanelContainer = %TopChromePanel
@onready var _h_sep_top: HSeparator = $RootMargin/Columns/CenterPanel/CenterVBox/HSeparatorTop
@onready var _h_sep_bottom: HSeparator = $RootMargin/Columns/CenterPanel/CenterVBox/HSeparatorBottom
@onready var _bottom_chrome_panel: PanelContainer = %BottomChromePanel

@onready var _tp_value_label: Label = %TpValueLabel
@onready var _tps_label: Label = %TpsLabel
@onready var _tp_mult_label: Label = %TpMultLabel
@onready var _tp_final_label: Label = %TpFinalLabel
@onready var _click_button: PulseClickButton = %ClickButton
@onready var _facility_list: VBoxContainer = %FacilityList
@onready var _bulk_buy_bar: HBoxContainer = %BulkBuyBar
@onready var _buy_1_btn: Button = %Buy1Btn
@onready var _buy_10_btn: Button = %Buy10Btn
@onready var _buy_100_btn: Button = %Buy100Btn
@onready var _buy_max_btn: Button = %BuyMaxBtn
@onready var _goal_label: Label = %GoalLabel
@onready var _pitch_drop_viewport: SubViewport = %PitchDropViewport
@onready var _pitch_drop_3d: PitchDrop3D = %PitchDrop3D
@onready var _lcd_dot_overlay: ColorRect = %LcdDotOverlay
@onready var _remaining_value_label: RichTextLabel = %RemainingValueLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _scale_mode_button: Button = %ScaleModeButton
@onready var _experiment_progress: ProgressBar = %ExperimentProgress
@onready var _flavor_label: RichTextLabel = %FlavorLabel
@onready var _research_list: VBoxContainer = %ResearchList
@onready var _debug_window_button: Button = %DebugWindowButton
@onready var _debug_window: PanelContainer = %DebugWindow
@onready var _debug_close_button: Button = %DebugCloseButton
@onready var _debug_experiment_select: OptionButton = %DebugExperimentSelect
@onready var _debug_font_select: OptionButton = %DebugFontSelect
@onready var _debug_ignore_cost_check: CheckBox = %DebugIgnoreCostCheck
@onready var _debug_speed_input: LineEdit = %DebugSpeedInput
@onready var _debug_speed_apply: Button = %DebugSpeedApply
@onready var _center_panel: PanelContainer = %CenterPanel
@onready var _shop_tooltip: ShopTooltip = %ShopTooltip


func _ready() -> void:
	_click_button.pressed.connect(_on_click_pressed)
	_scale_mode_button.pressed.connect(_on_scale_mode_pressed)
	_debug_window_button.pressed.connect(_on_debug_window_toggled)
	_debug_close_button.pressed.connect(_on_debug_window_closed)
	_debug_ignore_cost_check.toggled.connect(_on_debug_ignore_cost_toggled)
	_debug_speed_apply.pressed.connect(_on_debug_speed_apply_pressed)
	_debug_speed_input.text_submitted.connect(_on_debug_speed_submitted)
	_bulk_style_active = _buy_1_btn.get_theme_stylebox("normal")
	_bulk_style_normal = _buy_10_btn.get_theme_stylebox("normal")
	_buy_1_btn.pressed.connect(_set_buy_mode.bind(1))
	_buy_10_btn.pressed.connect(_set_buy_mode.bind(10))
	_buy_100_btn.pressed.connect(_set_buy_mode.bind(100))
	_buy_max_btn.pressed.connect(_set_buy_mode.bind(-1))
	_setup_experiments()
	_pitch_drop_3d.exit_cutscene_finished.connect(_on_pitch_drop_exit_cutscene_finished)
	_pitch_drop_3d.warp_cutscene_finished.connect(_on_supernova_warp_cutscene_finished)
	_setup_debug_font_select()
	for item in _facilities:
		_initial_facility_tps[str(item["id"])] = float(item["tps"])
	_populate_facilities()
	_populate_researches()
	_init_ui_fade_styles()
	_append_flavor("実験は静かに始まっている。落ちるまで、ただ待つだけだ。")
	_refresh_ui()


func _process(delta: float) -> void:
	if _combo_unlocked and _combo_charge > 0.0:
		if _combo_hold_timer > 0.0:
			_combo_hold_timer = maxf(0.0, _combo_hold_timer - delta)
		else:
			_combo_charge = maxf(0.0, _combo_charge - delta * 0.36)

	var tps := _get_total_tps()
	if tps > 0.0:
		_tp += tps * delta

	_remaining_seconds = maxf(0.0, _remaining_seconds - delta * _get_effective_experiment_speed())
	var linear_progress := clampf(1.0 - (_remaining_seconds / _total_seconds), 0.0, 1.0)
	_update_active_experiment_3d(linear_progress)

	var display_progress := linear_progress
	if _use_log_progress:
		var elapsed := maxf(0.0, _total_seconds - _remaining_seconds)
		display_progress = clampf(log(1.0 + elapsed) / log(1.0 + _total_seconds), 0.0, 1.0)
	_experiment_progress.value = display_progress * 100.0

	_refresh_ui()
	_update_shop_tooltip()


func _setup_experiments() -> void:
	_supernova_3d = SUPERNOVA_SCENE.instantiate() as Supernova3D
	_supernova_3d.visible = false
	_supernova_3d.process_mode = Node.PROCESS_MODE_DISABLED
	_pitch_drop_viewport.add_child(_supernova_3d)

	_black_hole_3d = BLACK_HOLE_SCENE.instantiate() as BlackHole3D
	_black_hole_3d.visible = false
	_black_hole_3d.process_mode = Node.PROCESS_MODE_DISABLED
	_black_hole_3d.approach_finished.connect(_on_black_hole_approach_finished)
	_pitch_drop_viewport.add_child(_black_hole_3d)

	for exp_data in EXPERIMENTS:
		_debug_experiment_select.add_item(exp_data["label"])
	_debug_experiment_select.item_selected.connect(_on_debug_experiment_selected)
	_debug_experiment_select.select(0)
	_pitch_drop_3d.make_camera_current()


func _on_debug_window_toggled() -> void:
	_debug_window.visible = not _debug_window.visible


func _on_debug_window_closed() -> void:
	_debug_window.visible = false


func _on_debug_experiment_selected(index: int) -> void:
	if index < 0 or index >= EXPERIMENTS.size():
		return
	_restore_ui_immediately()
	_pitch_drop_3d.set_room_visible(index == 0)
	_simulate_debug_progression(index)
	_apply_experiment_selection(index)


func _reset_progression_state() -> void:
	_tp = 0.0
	_click_power = 1
	_tp_boost_level = 0
	_tp_boost_phase2_level = 0
	_tp_boost_phase3_level = 0
	_accel_level = 0
	_combo_unlocked = false
	_combo_charge = 0.0
	_combo_hold_timer = 0.0
	_combo_max_bonus = 1.0
	_click_time_unlocked = false
	_click_time_base = 0.1
	_facility_speed_bonus_level = 0
	_bulk_buy_unlocked = false
	_buy_mode = 1
	_click_tps_ratio = 0.0
	_base_experiment_speed = 1.0
	_experiment_speed = 1.0
	_hovered_facility_id = ""
	_hovered_research_id = ""
	for item in _facilities:
		item["count"] = 0
		var fid: String = str(item["id"])
		if _initial_facility_tps.has(fid):
			item["tps"] = float(_initial_facility_tps[fid])
	for item in _researches:
		item["count"] = 0
		item["purchased"] = false
	for res_node in _research_nodes.values():
		if res_node is ShopItem:
			(res_node as ShopItem).cancel_purchase_hide()


func _simulate_debug_progression(target_phase_index: int) -> void:
	_reset_progression_state()
	if target_phase_index <= 0:
		return

	var total_budget: float = 3.0e9 if target_phase_index == 1 else 2.0e17
	var remaining: float = total_budget

	for _step in range(2000):
		var bought_any: bool = false
		var all_p0_owned: bool = _are_phase0_facilities_owned()

		# 1. Utility & acceleration researches unlocked in prior phases
		for item in _researches:
			if int(item.get("min_phase", 0)) >= target_phase_index:
				continue
			var effect: String = str(item["effect"])
			if effect != "accel" and effect != "facility_speed_bonus" and effect != "combo_mult" and effect != "combo_cap" and effect != "click_time" and effect != "click_time_base" and effect != "click_tps":
				continue
			var is_rep: bool = item.get("repeatable", false)
			if not is_rep and bool(item["purchased"]):
				continue
			if not _is_research_unlocked_for_phase(item, target_phase_index, all_p0_owned):
				continue
			var cost: float = _get_research_cost(item)
			var cap_ratio: float = 0.30 if effect == "accel" else 0.25
			if cost <= remaining * cap_ratio:
				remaining -= cost
				if is_rep:
					item["count"] = int(item.get("count", 0)) + 1
				else:
					item["purchased"] = true
				_apply_research_effect(item)
				bought_any = true
				break
		if bought_any:
			continue

		# 2. Best ROI among facilities and TP-boosting researches from prior phases
		var best_kind: String = ""
		var best_item: Dictionary = {}
		var best_cost: float = 0.0
		var best_roi: float = INF
		var boost_mult: float = _get_tp_boost_multiplier()

		for i in range(_facilities.size()):
			var fac: Dictionary = _facilities[i]
			var min_phase: int = int(fac.get("min_phase", 0))
			if min_phase >= target_phase_index:
				continue
			var phase_first: bool = fac.get("phase_first", false)
			var unlocked: bool = phase_first or (i == 0) or (int(_facilities[i - 1]["count"]) >= 1)
			if not unlocked:
				continue
			var cost: float = _get_facility_cost(fac)
			if cost > remaining:
				continue
			var delta_tps: float = float(fac["tps"]) * boost_mult
			if delta_tps > 0.0:
				var roi: float = cost / delta_tps
				if roi < best_roi:
					best_roi = roi
					best_kind = "facility"
					best_item = fac
					best_cost = cost

		for item in _researches:
			if int(item.get("min_phase", 0)) >= target_phase_index:
				continue
			var effect: String = str(item["effect"])
			if effect != "facility_mult" and effect != "tp_boost" and effect != "tp_boost_p2" and effect != "tp_boost_p3":
				continue
			var is_rep: bool = item.get("repeatable", false)
			var max_lv: int = int(item.get("max_level", -1))
			if is_rep and max_lv > 0 and int(item.get("count", 0)) >= max_lv:
				continue
			if not is_rep and bool(item["purchased"]):
				continue
			if not _is_research_unlocked_for_phase(item, target_phase_index, all_p0_owned):
				continue
			var cost: float = _get_research_cost(item)
			if cost > remaining:
				continue
			var delta_tps: float = 0.0
			if effect == "facility_mult":
				var target_fac: Dictionary = _find_item_by_id(_facilities, str(item.get("target_facility", "")))
				if not target_fac.is_empty():
					delta_tps = float(target_fac["tps"]) * float(target_fac["count"]) * (float(item["value"]) - 1.0) * boost_mult
			else:
				var base_boost_sum: float = 1.0 + 0.20 * float(_tp_boost_level) + 0.25 * float(_tp_boost_phase2_level) + 0.30 * float(_tp_boost_phase3_level)
				delta_tps = _get_base_tps() * boost_mult * (float(item["value"]) / base_boost_sum)
			if delta_tps > 0.0:
				var roi: float = cost / delta_tps
				if roi < best_roi:
					best_roi = roi
					best_kind = "research"
					best_item = item
					best_cost = cost

		if best_kind.is_empty():
			break
		remaining -= best_cost
		if best_kind == "facility":
			best_item["count"] = int(best_item["count"]) + 1
			_recompute_experiment_speed()
		else:
			if bool(best_item.get("repeatable", false)):
				best_item["count"] = int(best_item.get("count", 0)) + 1
			else:
				best_item["purchased"] = true
			_apply_research_effect(best_item)

	_tp = minf(remaining, total_budget * 0.05)


func _are_phase0_facilities_owned() -> bool:
	for fac_item in _facilities:
		if int(fac_item.get("min_phase", 0)) == 0 and int(fac_item["count"]) < 1:
			return false
	return true


func _is_research_unlocked_for_phase(item: Dictionary, phase_idx: int, all_p0_owned: bool) -> bool:
	if phase_idx < int(item.get("min_phase", 0)):
		return false
	if bool(item.get("unlock_all_facilities", false)):
		return all_p0_owned
	if item.has("unlock_facility"):
		var fac: Dictionary = _find_item_by_id(_facilities, str(item["unlock_facility"]))
		return (not fac.is_empty()) and int(fac["count"]) >= 1
	return true


func _apply_experiment_selection(index: int) -> void:
	if index < 0 or index >= EXPERIMENTS.size():
		return
	var exp_data: Dictionary = EXPERIMENTS[index]
	_current_experiment_id = exp_data["id"]
	_goal_label.text = exp_data["goal"]
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds

	var show_pitch_drop: bool = (_current_experiment_id == "pitch_drop") or (_current_experiment_id == "supernova")
	_pitch_drop_3d.visible = show_pitch_drop
	_pitch_drop_3d.process_mode = Node.PROCESS_MODE_INHERIT if show_pitch_drop else Node.PROCESS_MODE_DISABLED
	if _current_experiment_id == "supernova":
		_supernova_3d.position = Vector3(0.15, 1.12, -11.5)
		_supernova_3d.set_doorway_backdrop_mode(true)
	else:
		_supernova_3d.position = Vector3.ZERO
		_supernova_3d.set_doorway_backdrop_mode(false)
	_supernova_3d.reset_viewpoint()
	_supernova_3d.visible = (_current_experiment_id == "supernova")
	_supernova_3d.process_mode = Node.PROCESS_MODE_INHERIT if _supernova_3d.visible else Node.PROCESS_MODE_DISABLED
	_black_hole_3d.reset_approach()
	_black_hole_3d.set_roar_active(_current_experiment_id == "black_hole")
	_black_hole_3d.visible = (_current_experiment_id == "black_hole")
	_black_hole_3d.process_mode = Node.PROCESS_MODE_INHERIT if _black_hole_3d.visible else Node.PROCESS_MODE_DISABLED

	match _current_experiment_id:
		"pitch_drop":
			_pitch_drop_3d.reset_exit_cutscene()
			_pitch_drop_3d.make_camera_current()
		"supernova":
			_pitch_drop_3d.jump_to_post_cutscene_state()
			_pitch_drop_3d.make_camera_current()
		"black_hole":
			_black_hole_3d.make_camera_current()

	_update_active_experiment_3d(0.0)
	_refresh_ui()


func _update_active_experiment_3d(linear_progress: float) -> void:
	match _current_experiment_id:
		"pitch_drop":
			_pitch_drop_3d.drop_progress = linear_progress
			_pitch_drop_3d.set_speed_multiplier(_experiment_speed)
			if linear_progress >= 1.0 and _cutscene_phase == 0:
				_begin_pitch_drop_exit_sequence()
		"supernova":
			_supernova_3d.experiment_progress = linear_progress
			_supernova_3d.speed_multiplier = _experiment_speed
			if linear_progress >= 1.0 and _cutscene_phase == 0:
				_begin_supernova_warp_sequence()
		"black_hole":
			_black_hole_3d.experiment_progress = linear_progress
			_black_hole_3d.speed_multiplier = _experiment_speed
	if _lcd_dot_overlay != null and _lcd_dot_overlay.material is ShaderMaterial:
		var prism_val := linear_progress if _current_experiment_id == "black_hole" else 0.0
		(_lcd_dot_overlay.material as ShaderMaterial).set_shader_parameter("prism_collapse", prism_val)
	var target_bg_fade := smoothstep(0.35, 0.96, linear_progress) if _current_experiment_id == "black_hole" else 0.0
	_apply_ui_bg_fade(target_bg_fade)


func _on_debug_ignore_cost_toggled(toggled_on: bool) -> void:
	_debug_ignore_cost = toggled_on
	_refresh_ui()


func _on_debug_speed_apply_pressed() -> void:
	_apply_debug_speed(_debug_speed_input.text)


func _on_debug_speed_submitted(new_text: String) -> void:
	_apply_debug_speed(new_text)


func _apply_debug_speed(raw_text: String) -> void:
	var cleaned := raw_text.strip_edges().replace(",", "")
	if cleaned.is_valid_float():
		var val := maxf(0.0, float(cleaned))
		_base_experiment_speed = val / maxf(_get_facility_speed_multiplier(), 1.0)
		_recompute_experiment_speed()
		_refresh_ui()


func _on_scale_mode_pressed() -> void:
	_use_log_progress = not _use_log_progress
	_scale_mode_button.text = "表示: 対数" if _use_log_progress else "表示: 通常"


func _setup_debug_font_select() -> void:
	for preset in DEBUG_FONTS:
		_debug_font_select.add_item(preset["label"])
	_debug_font_select.item_selected.connect(_on_debug_font_selected)
	_debug_font_select.select(0)


func _on_debug_font_selected(index: int) -> void:
	if index < 0 or index >= DEBUG_FONTS.size():
		return
	var entry: Dictionary = DEBUG_FONTS[index]
	var selected_font: Font
	if entry.has("path"):
		selected_font = load(entry["path"])
	else:
		var sys_font := SystemFont.new()
		var names: PackedStringArray = PackedStringArray(entry["names"])
		sys_font.font_names = names
		sys_font.font_weight = 700
		selected_font = sys_font
	if theme != null and selected_font != null:
		theme.default_font = selected_font
	_click_button.queue_redraw()


func _populate_facilities() -> void:
	for item in _facilities:
		var node: ShopItem = SHOP_ITEM_SCENE.instantiate()
		_facility_list.add_child(node)
		var icon_tex: Texture2D = load(item["icon"]) if item.has("icon") else null
		node.setup(
			item["id"],
			item["name"],
			"%s TP" % _format_tp(float(item["base_cost"])),
			"0",
			icon_tex
		)
		node.item_requested.connect(_on_facility_requested)
		node.hover_changed.connect(_on_facility_hover_changed)
		_facility_nodes[item["id"]] = node


func _populate_researches() -> void:
	for item in _researches:
		var node: ShopItem = SHOP_ITEM_SCENE.instantiate()
		_research_list.add_child(node)
		var is_rep: bool = item.get("repeatable", false)
		var icon_tex: Texture2D = load(item["icon"]) if item.has("icon") else null
		node.setup(
			item["id"],
			_get_research_display_name(item),
			"%s TP" % _format_tp(_get_research_cost(item)),
			"",
			icon_tex
		)
		if item.get("pin_top", false):
			_research_list.move_child(node, 0)
		node.item_requested.connect(_on_research_requested)
		node.hover_changed.connect(_on_research_hover_changed)
		_research_nodes[item["id"]] = node


func _on_click_pressed() -> void:
	if _combo_unlocked:
		_combo_charge = minf(_combo_max_bonus, _combo_charge + 0.14)
		_combo_hold_timer = 0.35
	_tp += _get_click_gain()
	if _click_time_unlocked:
		_remaining_seconds = maxf(0.0, _remaining_seconds - _click_time_base * _get_effective_experiment_speed())
	_refresh_ui()


func _on_facility_requested(item_id: String) -> void:
	for item in _facilities:
		if item["id"] == item_id:
			var buy_info := _get_facility_buy_info(item)
			var qty: int = int(buy_info["qty"])
			var cost: float = float(buy_info["cost"])
			if qty > 0 and bool(buy_info["affordable"]):
				if not _debug_ignore_cost:
					_tp -= cost
				var was_zero := (int(item["count"]) == 0)
				item["count"] = int(item["count"]) + qty
				if was_zero:
					_append_flavor(item["flavor"])
				var fac_node: ShopItem = _facility_nodes.get(item_id, null) as ShopItem
				_recompute_experiment_speed()
				_refresh_ui()
				if fac_node != null:
					fac_node.play_purchase_feedback(Color(0.18, 0.96, 0.64, 1.0), false)
			return


func _get_research_display_name(item: Dictionary) -> String:
	if item.get("repeatable", false):
		if item["id"] == "pitch_accel_1":
			return "%s Mk.%d" % [item["name"], int(item.get("count", 0)) + 1]
		return "%s Lv.%d" % [item["name"], int(item.get("count", 0)) + 1]
	return item["name"]


func _get_research_cost(item: Dictionary) -> float:
	if item.get("repeatable", false):
		return round(float(item["cost"]) * pow(float(item.get("cost_scale", 2.0)), int(item.get("count", 0))))
	return float(item["cost"])


func _on_research_requested(item_id: String) -> void:
	for item in _researches:
		if item["id"] == item_id:
			var is_rep: bool = item.get("repeatable", false)
			var max_lv: int = int(item.get("max_level", -1))
			if not is_rep and item["purchased"]:
				return
			if is_rep and max_lv > 0 and int(item.get("count", 0)) >= max_lv:
				return
			var cost := _get_research_cost(item)
			if _debug_ignore_cost or _tp >= cost:
				if not _debug_ignore_cost:
					_tp -= cost
				if is_rep:
					item["count"] = int(item.get("count", 0)) + 1
					if item["count"] == 1:
						_append_flavor(item["flavor"])
					if max_lv > 0 and int(item["count"]) >= max_lv and _hovered_research_id == item_id:
						_hovered_research_id = ""
				else:
					item["purchased"] = true
					_append_flavor(item["flavor"])
					if _hovered_research_id == item_id:
						_hovered_research_id = ""
				var res_node: ShopItem = _research_nodes.get(item_id, null) as ShopItem
				var will_hide: bool = (not is_rep) or (max_lv > 0 and int(item.get("count", 0)) >= max_lv)
				if res_node != null:
					res_node.play_purchase_feedback(Color(0.18, 0.96, 0.64, 1.0), will_hide)
				_apply_research_effect(item)
				_refresh_ui()
				_update_shop_tooltip()
			return


func _apply_research_effect(item: Dictionary) -> void:
	var effect: String = str(item["effect"])
	if effect == "accel":
		_base_experiment_speed *= float(item["value"])
		_accel_level += 1
		_recompute_experiment_speed()
	elif effect == "click":
		_click_power += int(item["value"])
	elif effect == "facility_mult":
		var target_fac: Dictionary = _find_item_by_id(_facilities, str(item.get("target_facility", "")))
		if not target_fac.is_empty():
			target_fac["tps"] = float(target_fac["tps"]) * float(item["value"])
	elif effect == "combo_mult":
		_combo_unlocked = true
	elif effect == "combo_cap":
		_combo_max_bonus = maxf(_combo_max_bonus, float(item["value"]) - 1.0)
	elif effect == "tp_boost":
		_tp_boost_level += 1
	elif effect == "tp_boost_p2":
		_tp_boost_phase2_level += 1
	elif effect == "tp_boost_p3":
		_tp_boost_phase3_level += 1
	elif effect == "facility_speed_bonus":
		_facility_speed_bonus_level += 1
		_recompute_experiment_speed()
	elif effect == "bulk_buy":
		_bulk_buy_unlocked = true
	elif effect == "click_tps":
		_click_tps_ratio += float(item["value"])
	elif effect == "click_time":
		_click_time_unlocked = true
	elif effect == "click_time_base":
		_click_time_base = maxf(_click_time_base, float(item["value"]))


func _get_facility_unit_speed_mult(item: Dictionary) -> float:
	if _facility_speed_bonus_level <= 0:
		return 1.0
	var min_phase: int = int(item.get("min_phase", 0))
	var base_bonus := 0.004 if min_phase == 0 else (0.02 if min_phase == 1 else 0.04)
	return 1.0 + base_bonus * float(_facility_speed_bonus_level)


func _get_facility_speed_total(item: Dictionary) -> float:
	return pow(_get_facility_unit_speed_mult(item), float(int(item["count"])))


func _get_facility_speed_multiplier() -> float:
	if _facility_speed_bonus_level <= 0:
		return 1.0
	var total := 1.0
	for item in _facilities:
		var count: int = int(item["count"])
		if count > 0:
			total *= _get_facility_speed_total(item)
	return total


func _recompute_experiment_speed() -> void:
	_experiment_speed = _base_experiment_speed * _get_facility_speed_multiplier()


func _get_phase_speed_cap() -> float:
	var phase_idx := _get_current_phase_index()
	if phase_idx >= 0 and phase_idx < EXPERIMENTS.size():
		var exp_data: Dictionary = EXPERIMENTS[phase_idx]
		var dur: float = float(exp_data.get("duration", _total_seconds))
		var min_clear: float = float(exp_data.get("min_clear_seconds", 60.0))
		if min_clear > 0.0:
			return dur / min_clear
	return INF


func _get_effective_experiment_speed() -> float:
	return minf(_experiment_speed, _get_phase_speed_cap())


func _get_facility_cost_at(item: Dictionary, count_idx: int) -> float:
	return floor(float(item["base_cost"]) * pow(float(item["cost_scale"]), float(count_idx)))


func _get_facility_cost(item: Dictionary) -> float:
	return _get_facility_cost_at(item, int(item["count"]))


func _get_facility_bulk_cost(item: Dictionary, qty: int) -> float:
	if qty <= 0:
		return 0.0
	var base_count: int = int(item["count"])
	var total := 0.0
	for i in range(qty):
		total += _get_facility_cost_at(item, base_count + i)
	return total


func _get_facility_max_affordable(item: Dictionary) -> Dictionary:
	var base_count: int = int(item["count"])
	var budget: float = _tp
	var qty: int = 0
	var total_cost: float = 0.0
	while qty < 10000:
		var next_cost := _get_facility_cost_at(item, base_count + qty)
		if total_cost + next_cost > budget:
			break
		total_cost += next_cost
		qty += 1
	return {"qty": qty, "cost": total_cost}


func _get_facility_buy_info(item: Dictionary) -> Dictionary:
	if not _bulk_buy_unlocked or _buy_mode == 1:
		var single_cost := _get_facility_cost(item)
		return {
			"qty": 1,
			"cost": single_cost,
			"affordable": _debug_ignore_cost or (_tp >= single_cost),
			"cost_text": "%s TP" % _format_tp(single_cost),
		}
	if _buy_mode == -1:
		if _debug_ignore_cost:
			var dbg_cost := _get_facility_bulk_cost(item, 100)
			return {
				"qty": 100,
				"cost": dbg_cost,
				"affordable": true,
				"cost_text": "%s TP (x100)" % _format_tp(dbg_cost),
			}
		var max_info := _get_facility_max_affordable(item)
		var max_qty: int = int(max_info["qty"])
		if max_qty <= 0:
			var one_cost := _get_facility_cost(item)
			return {
				"qty": 0,
				"cost": one_cost,
				"affordable": false,
				"cost_text": "%s TP" % _format_tp(one_cost),
			}
		var max_cost: float = float(max_info["cost"])
		return {
			"qty": max_qty,
			"cost": max_cost,
			"affordable": true,
			"cost_text": "%s TP (x%d)" % [_format_tp(max_cost), max_qty],
		}
	var bulk_qty := _buy_mode
	var bulk_cost := _get_facility_bulk_cost(item, bulk_qty)
	return {
		"qty": bulk_qty,
		"cost": bulk_cost,
		"affordable": _debug_ignore_cost or (_tp >= bulk_cost),
		"cost_text": "%s TP (x%d)" % [_format_tp(bulk_cost), bulk_qty],
	}


func _set_buy_mode(mode: int) -> void:
	_buy_mode = mode
	_refresh_ui()


func _update_bulk_buy_buttons() -> void:
	_bulk_buy_bar.visible = _bulk_buy_unlocked
	var btns: Array[Array] = [
		[_buy_1_btn, 1],
		[_buy_10_btn, 10],
		[_buy_100_btn, 100],
		[_buy_max_btn, -1],
	]
	for pair in btns:
		var btn: Button = pair[0]
		var mode: int = pair[1]
		var is_active: bool = (_buy_mode == mode)
		btn.add_theme_stylebox_override("normal", _bulk_style_active if is_active else _bulk_style_normal)
		btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36, 1.0) if is_active else Color(0.75, 0.80, 0.86, 1.0))


func _get_tp_boost_multiplier() -> float:
	var tp_boost_mult := 1.0 + 0.20 * float(_tp_boost_level) + 0.25 * float(_tp_boost_phase2_level) + 0.30 * float(_tp_boost_phase3_level)
	var accel_tp_mult := pow(1.05, float(_accel_level))
	return tp_boost_mult * accel_tp_mult


func _get_click_gain() -> float:
	var boost_mult := _get_tp_boost_multiplier()
	var combo_mult := _get_combo_multiplier()
	var base_click := float(_click_power) * boost_mult + _get_base_tps() * boost_mult * _click_tps_ratio
	return round(base_click * combo_mult)


func _get_current_phase_index() -> int:
	for i in range(EXPERIMENTS.size()):
		if str(EXPERIMENTS[i]["id"]) == _current_experiment_id:
			return i
	return 0


func _get_combo_multiplier() -> float:
	return (1.0 + _combo_charge) if _combo_unlocked else 1.0


func _get_tp_multiplier() -> float:
	return _get_tp_boost_multiplier() * _get_combo_multiplier()


func _get_base_tps() -> float:
	var total := 0.0
	for item in _facilities:
		total += item["tps"] * item["count"]
	return total


func _get_total_tps() -> float:
	return _get_base_tps() * _get_tp_multiplier()


func _on_facility_hover_changed(item_id: String, hovered: bool) -> void:
	if hovered:
		_hovered_facility_id = item_id
		_hovered_research_id = ""
	elif _hovered_facility_id == item_id:
		_hovered_facility_id = ""
	_update_shop_tooltip()


func _on_research_hover_changed(item_id: String, hovered: bool) -> void:
	if hovered:
		_hovered_research_id = item_id
		_hovered_facility_id = ""
	elif _hovered_research_id == item_id:
		_hovered_research_id = ""
	_update_shop_tooltip()


func _update_shop_tooltip() -> void:
	if not _hovered_facility_id.is_empty():
		var target_item := _find_item_by_id(_facilities, _hovered_facility_id)
		if target_item.is_empty():
			_shop_tooltip.visible = false
			return
		var node: ShopItem = _facility_nodes.get(_hovered_facility_id, null)
		var icon_tex: Texture2D = node.get_icon_texture() if node != null else null
		var count: int = target_item["count"]
		var buy_info := _get_facility_buy_info(target_item)
		var affordable: bool = bool(buy_info["affordable"])
		var cost_text: String = str(buy_info["cost_text"])
		var display_name: String = target_item["name"] if count >= 1 else "???"
		var boost_mult := _get_tp_boost_multiplier()
		var unit_tps: float = target_item["tps"] * boost_mult
		var total_tps := unit_tps * float(count)
		var all_tps := _get_base_tps() * boost_mult
		var share_pct := (total_tps / all_tps) * 100.0 if all_tps > 0.0 else 0.0

		var unit_speed_text := ""
		var total_speed_text := ""
		if _facility_speed_bonus_level > 0:
			var unit_spd := _get_facility_unit_speed_mult(target_item)
			var total_spd := _get_facility_speed_total(target_item)
			var min_phase: int = int(target_item.get("min_phase", 0))
			unit_speed_text = ("x%.3f" % unit_spd) if min_phase == 0 else ("x%.2f" % unit_spd)
			total_speed_text = "x%s" % (_format_float(total_spd, 2) if total_spd <= 1.0e10 else _format_double(total_spd))

		_shop_tooltip.set_data(
			icon_tex,
			display_name,
			"所持数: %s" % _format_int(count),
			"%s" % cost_text,
			affordable,
			"%s TP/s" % _format_float(unit_tps, 1),
			"%s TP/s\n(%.1f%%)" % [_format_float(total_tps, 1), share_pct],
			unit_speed_text,
			total_speed_text
		)
		_position_tooltip(true)
	elif not _hovered_research_id.is_empty():
		var target_res := _find_item_by_id(_researches, _hovered_research_id)
		if target_res.is_empty():
			_shop_tooltip.visible = false
			return
		var res_node: ShopItem = _research_nodes.get(_hovered_research_id, null)
		var icon_tex: Texture2D = res_node.get_icon_texture() if res_node != null else null
		var is_rep: bool = target_res.get("repeatable", false)
		var purchased: bool = false if is_rep else target_res["purchased"]
		var cost := _get_research_cost(target_res)
		var affordable := (not purchased) and (_debug_ignore_cost or (_tp >= cost))
		var price_text := "完了" if purchased else "%s TP" % _format_tp(cost)
		_shop_tooltip.set_research_data(
			icon_tex,
			_get_research_display_name(target_res),
			price_text,
			purchased,
			affordable,
			target_res["desc"]
		)
		_position_tooltip(false)
	else:
		_shop_tooltip.visible = false


func _find_item_by_id(list: Array[Dictionary], item_id: String) -> Dictionary:
	for item in list:
		if item["id"] == item_id:
			return item
	return {}


func _position_tooltip(align_left: bool) -> void:
	_shop_tooltip.visible = true
	var vp_height := get_viewport_rect().size.y
	var tip_size := _shop_tooltip.size
	var pos_x: float
	if align_left:
		pos_x = _center_panel.global_position.x + 8.0
	else:
		pos_x = _center_panel.global_position.x + _center_panel.size.x - tip_size.x - 8.0
	var pos_y := clampf(get_global_mouse_position().y - tip_size.y * 0.5, 8.0, vp_height - tip_size.y - 8.0)
	_shop_tooltip.global_position = Vector2(pos_x, pos_y)


func _refresh_ui() -> void:
	var boost_mult := _get_tp_boost_multiplier()
	var combo_mult := _get_combo_multiplier()
	var boosted_base_tps := _get_base_tps() * boost_mult
	var total_tps := boosted_base_tps * combo_mult
	_tp_value_label.text = "%s TP" % _format_tp(_tp)
	_tps_label.text = "%s TP/s" % _format_float(boosted_base_tps, 1)
	var show_mult := _combo_unlocked
	_tp_mult_label.visible = show_mult
	_tp_mult_label.text = "x%.1f" % combo_mult
	_tp_final_label.visible = show_mult
	_tp_final_label.text = "= %s TP/s" % _format_float(total_tps, 1)
	_click_button.show_combo_mult = _combo_unlocked
	_click_button.combo_multiplier = combo_mult
	_click_button.combo_max_multiplier = 1.0 + _combo_max_bonus
	_click_button.show_click_time = _click_time_unlocked
	_click_button.click_time_seconds = _click_time_base * _experiment_speed
	_click_button.click_amount = _get_click_gain()

	_update_remaining_time_labels(_remaining_seconds)
	_speed_label.text = "進行速度 x%s" % _format_double(_experiment_speed)

	_update_bulk_buy_buttons()
	var phase_idx := _get_current_phase_index()
	for i in range(_facilities.size()):
		var item: Dictionary = _facilities[i]
		var node: ShopItem = _facility_nodes[item["id"]]
		var buy_info := _get_facility_buy_info(item)
		var count: int = item["count"]
		var min_phase: int = int(item.get("min_phase", 0))
		var phase_first: bool = item.get("phase_first", false)
		var unlocked := (phase_idx >= min_phase) and (phase_first or (i == 0) or (int(_facilities[i - 1]["count"]) >= 1))
		node.visible = unlocked
		node.set_title_text(item["name"] if count >= 1 else "???")
		node.update_state(
			str(buy_info["cost_text"]),
			_format_int(count),
			bool(buy_info["affordable"])
		)
		_pitch_drop_3d.set_facility_count(item["id"], count)
		_supernova_3d.set_facility_count(item["id"], count)

	var all_phase0_facilities_owned: bool = _are_phase0_facilities_owned()

	for item in _researches:
		var node: ShopItem = _research_nodes[item["id"]]
		if node.is_hiding_after_purchase():
			continue
		var is_rep: bool = item.get("repeatable", false)
		var max_lv: int = int(item.get("max_level", -1))
		var maxed := is_rep and max_lv > 0 and int(item.get("count", 0)) >= max_lv
		var purchased: bool = maxed if is_rep else item["purchased"]
		var unlocked: bool = _is_research_unlocked_for_phase(item, phase_idx, all_phase0_facilities_owned)
		var cost := _get_research_cost(item)
		node.visible = unlocked and (not maxed) and (is_rep or not purchased)
		if item.get("pin_top", false):
			_research_list.move_child(node, 0)
		node.set_title_text(_get_research_display_name(item))
		node.update_state(
			"完了" if purchased else "%s TP" % _format_tp(cost),
			"",
			(not purchased) and (_debug_ignore_cost or (_tp >= cost))
		)


func _append_flavor(text: String) -> void:
	if not _flavor_label.text.is_empty():
		_flavor_label.text += "\n\n"
	_flavor_label.text += text


func _update_remaining_time_labels(seconds: float) -> void:
	var sec_ceiled: float = ceilf(maxf(0.0, seconds))
	var years_f: float = floorf(sec_ceiled / 31536000.0)
	if years_f > 1.0e10:
		var exponent := int(floor(log(absf(years_f)) / log(10.0)))
		var mantissa := years_f / pow(10.0, float(exponent))
		if mantissa < 1.0:
			mantissa *= 10.0
			exponent -= 1
		elif mantissa >= 9.999995:
			mantissa /= 10.0
			exponent += 1
		var rand_days := randi_range(0, 364)
		var rand_hours := randi_range(0, 23)
		var rand_mins := randi_range(0, 59)
		var rand_secs := randi_range(0, 59)
		_remaining_value_label.text = "%.5fe%d [font_size=31][color=#7d8590]Years[/color][/font_size] %03d [font_size=31][color=#7d8590]days[/color][/font_size] %02d:%02d:%02d" % [
			mantissa,
			exponent,
			rand_days,
			rand_hours,
			rand_mins,
			rand_secs
		]
		return

	var total_sec := int(sec_ceiled)
	var years := total_sec / 31536000
	var rem := total_sec % 31536000
	var days := rem / 86400
	rem = rem % 86400
	var hours := rem / 3600
	rem = rem % 3600
	var mins := rem / 60
	var secs := rem % 60
	_remaining_value_label.text = "%s [font_size=31][color=#7d8590]Years[/color][/font_size] %03d [font_size=31][color=#7d8590]days[/color][/font_size] %02d:%02d:%02d" % [
		_format_double(float(years)),
		days,
		hours,
		mins,
		secs
	]


func _format_tp(value: float) -> String:
	var floored: float = floor(value)
	if absf(floored) <= 1.0e10:
		return _format_int(int(floored))
	return _format_double(floored)


func _format_double(value: float) -> String:
	if absf(value) <= 1.0e10:
		return _format_int(int(round(value)))
	var exponent := int(floor(log(absf(value)) / log(10.0)))
	var mantissa := value / pow(10.0, float(exponent))
	return "%.2fe%d" % [mantissa, exponent]


func _format_int(value: int) -> String:
	var sign_prefix := "-" if value < 0 else ""
	var s := str(absi(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return sign_prefix + out


func _format_float(value: float, decimals: int) -> String:
	if absf(value) > 1.0e10:
		return _format_double(value)
	var formatted := ("%." + str(decimals) + "f") % value
	var parts := formatted.split(".")
	var int_val := int(parts[0])
	if parts.size() == 2:
		return "%s.%s" % [_format_int(int_val), parts[1]]
	return _format_int(int_val)


func _get_chrome_nodes() -> Array[Control]:
	return [_left_panel, _right_panel, _top_chrome_panel, _h_sep_top, _h_sep_bottom, _bottom_chrome_panel]


func _set_ui_hidden_vignette(val: float) -> void:
	_cutscene_vignette = val
	_sync_lcd_vignette_param()


func _sync_lcd_vignette_param() -> void:
	if _lcd_dot_overlay != null and _lcd_dot_overlay.material is ShaderMaterial:
		var eff_vig := maxf(_cutscene_vignette, _ui_bg_fade)
		(_lcd_dot_overlay.material as ShaderMaterial).set_shader_parameter("ui_hidden_vignette", eff_vig)


func _init_ui_fade_styles() -> void:
	_fade_bg_nodes.clear()
	_empty_style = StyleBoxEmpty.new()
	_btn_empty_styles.clear()
	for btn_raw in [_click_button, _scale_mode_button, _debug_window_button]:
		var btn: Button = btn_raw as Button
		if btn == null:
			continue
		var sb := StyleBoxEmpty.new()
		var orig: StyleBox = btn.get_theme_stylebox("normal")
		if orig != null:
			sb.content_margin_left = orig.content_margin_left
			sb.content_margin_top = orig.content_margin_top
			sb.content_margin_right = orig.content_margin_right
			sb.content_margin_bottom = orig.content_margin_bottom
		_btn_empty_styles[btn] = sb
	for node in [_left_panel, _right_panel, _top_chrome_panel, _bottom_chrome_panel, _h_sep_top, _h_sep_bottom]:
		if node != null:
			_fade_bg_nodes.append(node)
	var left_sep := _left_panel.get_node_or_null("LeftVBox/HSeparator") as CanvasItem
	if left_sep != null:
		_fade_bg_nodes.append(left_sep)
	var right_sep := _right_panel.get_node_or_null("RightVBox/HSeparator") as CanvasItem
	if right_sep != null:
		_fade_bg_nodes.append(right_sep)
	var flavor_box := _right_panel.get_node_or_null("RightVBox/FlavorBox") as CanvasItem
	if flavor_box != null:
		_fade_bg_nodes.append(flavor_box)


func _apply_ui_bg_fade(fade_t: float) -> void:
	var clamped := clampf(fade_t, 0.0, 1.0)
	if absf(clamped - _ui_bg_fade) < 0.001:
		return
	_ui_bg_fade = clamped
	var alpha_mult := 1.0 - _ui_bg_fade
	for item in _fade_bg_nodes:
		if item != null:
			item.self_modulate.a = alpha_mult
	for fac_node in _facility_nodes.values():
		if fac_node is ShopItem:
			(fac_node as ShopItem).set_bg_alpha(alpha_mult)
	for res_node in _research_nodes.values():
		if res_node is ShopItem:
			(res_node as ShopItem).set_bg_alpha(alpha_mult)

	var should_clear_btn := _ui_bg_fade >= 0.85
	if should_clear_btn != _btn_empty_applied:
		_btn_empty_applied = should_clear_btn
		for btn in [_click_button, _scale_mode_button, _debug_window_button]:
			if btn == null:
				continue
			if should_clear_btn:
				var empty_sb: StyleBoxEmpty = _btn_empty_styles.get(btn, _empty_style)
				for sb_name in ["normal", "hover", "disabled", "pressed"]:
					btn.add_theme_stylebox_override(sb_name, empty_sb)
			else:
				for sb_name in ["normal", "hover", "disabled", "pressed"]:
					btn.remove_theme_stylebox_override(sb_name)
		if _experiment_progress != null:
			if should_clear_btn:
				_experiment_progress.add_theme_stylebox_override("background", _empty_style)
			else:
				_experiment_progress.remove_theme_stylebox_override("background")

	_sync_lcd_vignette_param()


func _begin_pitch_drop_exit_sequence() -> void:
	_cutscene_phase = 1
	_shop_tooltip.visible = false
	_goal_label.text = "実験完了"
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		_cutscene_tween.tween_property(node, "modulate:a", 0.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 0.0, 1.0, 0.90)
	_cutscene_tween.chain().tween_callback(_enter_fullscreen_exit_cutscene)


func _enter_fullscreen_exit_cutscene() -> void:
	if _cutscene_phase != 1:
		return
	_cutscene_phase = 2
	_pitch_drop_3d.start_exit_cutscene()
	_supernova_3d.position = Vector3(0.15, 1.12, -11.5)
	_supernova_3d.experiment_progress = 0.0
	_supernova_3d.set_doorway_backdrop_mode(true)
	_supernova_3d.visible = true
	_supernova_3d.process_mode = Node.PROCESS_MODE_INHERIT


func _on_pitch_drop_exit_cutscene_finished() -> void:
	if _cutscene_phase != 2:
		return
	_cutscene_phase = 3
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()
	_cutscene_tween = create_tween()
	_cutscene_tween.tween_interval(0.85)
	_cutscene_tween.tween_callback(_transition_to_supernova_with_ui)


func _transition_to_supernova_with_ui() -> void:
	if _cutscene_phase != 3:
		return
	# Discard the lab room behind the camera, but keep PitchDrop3D's camera, starfield, and orbiting asteroids live!
	_pitch_drop_3d.set_room_visible(false)
	var exp_data: Dictionary = EXPERIMENTS[1]
	_current_experiment_id = exp_data["id"]
	_goal_label.text = exp_data["goal"]
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds
	_debug_experiment_select.select(1)
	_update_active_experiment_3d(0.0)
	_refresh_ui()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0
		_cutscene_tween.tween_property(node, "modulate:a", 1.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 1.0, 0.0, 0.90)
	_cutscene_tween.chain().tween_callback(func() -> void:
		_cutscene_phase = 0
	)


func _restore_ui_immediately() -> void:
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()
	_cutscene_phase = 0
	_set_ui_hidden_vignette(0.0)
	for node in _get_chrome_nodes():
		node.visible = true
		node.modulate.a = 1.0


func _begin_supernova_warp_sequence() -> void:
	_cutscene_phase = 11
	_shop_tooltip.visible = false
	_goal_label.text = "実験完了"
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		_cutscene_tween.tween_property(node, "modulate:a", 0.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 0.0, 1.0, 0.90)
	_cutscene_tween.chain().tween_callback(_enter_supernova_warp_cutscene)


func _enter_supernova_warp_cutscene() -> void:
	if _cutscene_phase != 11:
		return
	_cutscene_phase = 12
	_pitch_drop_3d.start_supernova_warp_cutscene()


func _on_supernova_warp_cutscene_finished() -> void:
	if _cutscene_phase != 12:
		return
	_cutscene_phase = 13
	_pitch_drop_3d.visible = false
	_pitch_drop_3d.process_mode = Node.PROCESS_MODE_DISABLED
	_supernova_3d.visible = false
	_supernova_3d.process_mode = Node.PROCESS_MODE_DISABLED

	_black_hole_3d.experiment_progress = 0.0
	_black_hole_3d.visible = true
	_black_hole_3d.process_mode = Node.PROCESS_MODE_INHERIT
	_black_hole_3d.make_camera_current()
	_black_hole_3d.start_approach_from_warp(2.00, 4.80)


func _on_black_hole_approach_finished() -> void:
	if _cutscene_phase != 13:
		return
	_cutscene_phase = 14
	var exp_data: Dictionary = EXPERIMENTS[2]
	_current_experiment_id = exp_data["id"]
	_goal_label.text = exp_data["goal"]
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds
	_debug_experiment_select.select(2)
	_update_active_experiment_3d(0.0)
	_refresh_ui()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0
		_cutscene_tween.tween_property(node, "modulate:a", 1.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 1.0, 0.0, 0.90)
	_cutscene_tween.chain().tween_callback(func() -> void:
		_cutscene_phase = 0
	)
