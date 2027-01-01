extends Control
## Main UI prototype controller for "waiting for the pitchdrop".

const SHOP_ITEM_SCENE := preload("res://scenes/components/shop_item.tscn")
const SUPERNOVA_SCENE := preload("res://scenes/supernova_3d.tscn")
const BLACK_HOLE_SCENE := preload("res://scenes/black_hole_3d.tscn")
const FINAL_SINGULARITY_SCENE := preload("res://scenes/final_singularity_3d.tscn")
const BOLD_FONT := preload("res://resources/bold_dot_font.tres")
const DOT_FONT := preload("res://assets/fonts/DotGothic16-Regular.ttf")

const EXPERIMENTS: Array[Dictionary] = [
	{
		"id": "pitch_drop",
		"label": "1. ピッチドロップ",
		"goal": "目標：雫の落下を待つ",
		"duration": 3153600000.0, # 100 Years
		"min_clear_seconds": 60.0,
	},
	{
		"id": "supernova",
		"label": "2. 太陽の超新星爆発",
		"goal": "目標：太陽の終わりを見届ける",
		"duration": 1.5768e17, # 5.0e9 Years
		"min_clear_seconds": 90.0,
	},
	{
		"id": "black_hole",
		"label": "3. ブラックホールの蒸発",
		"goal": "目標：ブラックホールの蒸発を待つ",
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
var _elapsed_seconds: float = 0.0
var _elapsed_sub_accum: float = 0.0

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
		"name": "恒星間ワープ装置",
		"desc": "+84,000,000,000.0 TP / 秒",
		"base_cost": 1.0e14,
		"cost_scale": 1.15,
		"tps": 8.4e10,
		"count": 0,
		"min_phase": 1,
		"icon": "res://assets/icons/cmb_observer.svg",
		"flavor": "空間そのものを折り畳み、太陽圏の重力井戸を越えた長距離跳躍を可能にする。次なる観測対象への旅路を拓く機関。"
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
		"name": "超空間跳躍コア",
		"desc": "恒星間ワープ装置のTP生産量 x2.0",
		"cost": 1.0e16,
		"purchased": false,
		"effect": "facility_mult",
		"target_facility": "cmb_observer",
		"unlock_facility": "cmb_observer",
		"min_phase": 1,
		"value": 2.0,
		"icon": "res://assets/icons/cmb_observer_gold.svg",
		"flavor": "局所的な時空の歪みを極限まで安定させ、ワープ機関のエネルギー抽出効率と跳躍精度を倍加させる。"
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
	{
		"id": "negentropy_compressor",
		"name": "ネゲントロピー圧縮炉",
		"desc": "拡散した虚無から負のエントロピーを凝縮し、新たな特異点を創成する",
		"cost": 0.0,
		"pin_top": true,
		"purchased": false,
		"effect": "final_singularity",
		"requires_black_hole_complete": true,
		"min_phase": 2,
		"value": 1.0,
		"icon": "res://assets/icons/negentropy_compressor.svg",
		"flavor": "完全に平らにならされた宇宙の果てで、次の『生命の雫』を落とすための究極の炉。"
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
var _use_log_progress: bool = true
var _hovered_facility_id: String = ""
var _hovered_research_id: String = ""
var _debug_ignore_cost: bool = false
var _current_experiment_id: String = "pitch_drop"
var _supernova_3d: Supernova3D
var _black_hole_3d: BlackHole3D
var _final_singularity_3d: FinalSingularity3D
var _final_whiteout_rect: ColorRect
var _final_title_label: Label
var _final_title_tween: Tween
var _cutscene_phase: int = 0
var _cutscene_tween: Tween
var _cutscene_input_blocker: Control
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
@onready var _remaining_caption_label: Label = %RemainingCaptionLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _scale_mode_button: Button = %ScaleModeButton
@onready var _experiment_progress: ProgressBar = %ExperimentProgress
@onready var _flavor_box: PanelContainer = %FlavorBox
@onready var _flavor_scroll: ScrollContainer = %FlavorScroll
@onready var _flavor_list: VBoxContainer = %FlavorList
@onready var _flavor_new_log_btn: Button = %FlavorNewLogBtn
var _flavor_highlight_clip: Control
@onready var _dialogue_timer_bar: ProgressBar = %DialogueTimerBar
@onready var _research_list: VBoxContainer = %ResearchList
@onready var _debug_window_button: Button = %DebugWindowButton
@onready var _settings_button: Button = %SettingsButton
@onready var _pitch_drop_margin: MarginContainer = %PitchDropMargin
@onready var _debug_window: PanelContainer = %DebugWindow
@onready var _debug_close_button: Button = %DebugCloseButton
@onready var _debug_experiment_select: OptionButton = %DebugExperimentSelect
@onready var _debug_font_select: OptionButton = %DebugFontSelect
@onready var _debug_ignore_cost_check: CheckBox = %DebugIgnoreCostCheck
@onready var _debug_speed_input: LineEdit = %DebugSpeedInput
@onready var _debug_speed_apply: Button = %DebugSpeedApply
@onready var _debug_dialogue_test_btn: Button = %DebugDialogueTestBtn
@onready var _debug_complete_exp_btn: Button = %DebugCompleteExpBtn
@onready var _debug_restart_btn: Button = %DebugRestartBtn
@onready var _debug_reset_save_btn: Button = %DebugResetSaveBtn
var _debug_dialogue_idx: int = 0
var _flavor_cursor_row: HBoxContainer
var _flavor_cursor_label: Label
var _cursor_blink_timer: float = 0.0
var _dialogue_queue: Array[String] = []
var _dialogue_active: bool = false
var _dialogue_pending: bool = false
var _dialogue_pending_elapsed: float = 0.0
const DIALOGUE_PRE_DELAY: float = 2.05
const DIALOGUE_CHAR_INTERVAL: float = 0.068
var _dialogue_char_times: PackedFloat32Array = PackedFloat32Array()
var _dialogue_line_elapsed: float = 0.0
var _dialogue_type_duration: float = 0.0
var _dialogue_line_duration: float = 2.0
var _dialogue_body_label: RichTextLabel = null
var _dialogue_full_length: int = 0
var _dialogue_full_text: String = ""
var _dialogue_last_vis_chars: int = 0
var _dialogue_type_player: AudioStreamPlayer
var _dialogue_type_stream: AudioStreamWAV
var _ambient_brown_player: AudioStreamPlayer
var _ambient_brown_stream: AudioStreamWAV
var _facility_buy_player: AudioStreamPlayer
var _flavor_alert_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _bgm_stream: AudioStream
var _bgm_fade_tween: Tween
var _current_bgm_id: String = ""
var _intro_click_dialogue_shown: bool = false
var _phase1_click_count: int = 0
var _triggered_dialogues: Dictionary = {}
var _dialogue_on_finished: Callable = Callable()
var _flavor_highlight_frame: ReferenceRect
var _click_highlight_frame: ReferenceRect
var _click_highlight_tween: Tween
var _research_highlight_frame: ReferenceRect
var _research_highlight_tween: Tween
var _black_hole_completed: bool = false
var _experiment_assigned: bool = false
var _final_infty_assigned: bool = false
var _final_infty_text: String = ""
var _infty_overflow_label: RichTextLabel
const INFTY_GLITCH_WORDS: Array[String] = ["null", "invalid", "zero", "NaN", "ERR", "void", "undef", "0x00"]
var _infty_flicker_timer: float = 0.0
var _infty_flicker_next: float = 0.14
var _infty_flicker_seg_count: int = 16
var _assignment_typing: bool = false
var _assign_type_tween: Tween
var _top_highlight_frame: ReferenceRect
var _top_highlight_tween: Tween
var _experiment_ready_to_report: bool = false
var _experiment_reported: bool = false
var _top_wipe_rect: ColorRect
var _top_wipe_tween: Tween
var _time_readout_container: Control
var _time_readout_box: Control
var _report_complete_row: HBoxContainer
var _report_complete_button: Button
var _bottom_completed_label: Label
var _bottom_action_row: CenterContainer
var _bottom_action_button: Button
var _bottom_action_callback: Callable = Callable()
var _time_wipe_rect: ColorRect
var _time_wipe_tween: Tween
var _report_highlight_frame: ReferenceRect
var _report_highlight_tween: Tween
var _negentropy_research_unlocked: bool = false
var _final_freeze_dialogue_queued: bool = false
var _final_freeze_t: float = 0.0
var _final_phase_active: bool = false
var _final_click_started: bool = false
var _opening_active: bool = true
var _opening_black_overlay: ColorRect
var _opening_top_lid: ColorRect
var _opening_bottom_lid: ColorRect
var _lang_overlay: Control
var _opening_tween: Tween
var _final_click_count: int = 0
var _final_singularity_started: bool = false
var _final_intro_ready: bool = false
var _final_compressor_purchased: bool = false
var _final_system_dialogue_done: bool = false
var _final_drop_ready_flag: bool = false
var _final_warning_started: bool = false
var _final_caption_label: Label
var _final_caption_tween: Tween
var _detach_button: Button
var _detach_tween: Tween
var _safety_release_row: HBoxContainer
var _safety_release_button: Button
var _safety_highlight_frame: ReferenceRect
var _safety_highlight_tween: Tween
var _exit_door_row: HBoxContainer
var _exit_door_button: Button
var _exit_door_delay_tween: Tween
var _processing_row: HBoxContainer
var _processing_label: Label
var _processing_tween: Tween
var _warp_prepare_row: HBoxContainer
var _warp_prepare_button: Button
var _warp_prepare_delay_tween: Tween
var _current_lang: String = "ja"
var _dialogue_table: Dictionary = {}
var _ui_text_table: Dictionary = {}
var _saved_log_entries: Array[Dictionary] = []
var _pending_action_button: String = ""
var _autosave_accum: float = 0.0
var _is_loading_state: bool = false
var _volume_sliders: Dictionary = {}
var _volume_inputs: Dictionary = {}
var _volume_values: Dictionary = {
	&"Master": 100.0,
	&"BGM": 100.0,
	&"SFX": 100.0,
	&"Cinematic": 100.0,
}
var _settings_lang_option: OptionButton
var _settings_scale_option: OptionButton
var _settings_title_label: Label
var _settings_row_labels: Array = []
var _settings_fs_check: CheckBox
var _report_done_label: Label
var _warp_sfx_player: AudioStreamPlayer
var _warp_sfx_stream: AudioStream
var _warp_sfx_tween: Tween
var _warp_brownnoise_player: AudioStreamPlayer
var _warp_brownnoise_stream: AudioStream
var _warp_brownnoise_tween: Tween
var _settings_overlay: PanelContainer
var _pending_auto_scroll: bool = false
var _auto_scroll_token: int = 0
@onready var _center_panel: PanelContainer = %CenterPanel
@onready var _shop_tooltip: ShopTooltip = %ShopTooltip


func _ready() -> void:
	_click_button.pressed.connect(_on_click_pressed)
	_scale_mode_button.pressed.connect(_on_scale_mode_pressed)
	_debug_window_button.pressed.connect(_on_debug_window_toggled)
	if _settings_button != null:
		_setup_settings_button_style()
		_setup_settings_overlay()
		_settings_button.pressed.connect(_on_settings_button_pressed)
	_debug_close_button.pressed.connect(_on_debug_window_closed)
	_debug_ignore_cost_check.toggled.connect(_on_debug_ignore_cost_toggled)
	_debug_speed_apply.pressed.connect(_on_debug_speed_apply_pressed)
	_debug_speed_input.text_submitted.connect(_on_debug_speed_submitted)
	_debug_dialogue_test_btn.pressed.connect(_on_debug_dialogue_test_pressed)
	_debug_complete_exp_btn.pressed.connect(_on_debug_complete_exp_pressed)
	if _debug_restart_btn != null:
		_debug_restart_btn.pressed.connect(_on_debug_restart_pressed)
	if _debug_reset_save_btn != null:
		_debug_reset_save_btn.pressed.connect(_on_debug_reset_save_pressed)
	_flavor_new_log_btn.pressed.connect(_on_flavor_new_log_pressed)
	if _flavor_scroll != null and _flavor_scroll.get_parent() != null:
		var inner := _flavor_scroll.get_parent()
		_flavor_highlight_clip = Control.new()
		_flavor_highlight_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_flavor_highlight_clip.clip_contents = true
		_flavor_highlight_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(_flavor_highlight_clip)
		inner.move_child(_flavor_highlight_clip, _flavor_scroll.get_index() + 1)
	if _flavor_scroll.get_v_scroll_bar() != null:
		_flavor_scroll.get_v_scroll_bar().value_changed.connect(_on_flavor_scroll_changed)
		_flavor_scroll.get_v_scroll_bar().changed.connect(_on_flavor_vbar_changed)
	_bulk_style_active = _buy_1_btn.get_theme_stylebox("normal")
	_bulk_style_normal = _buy_10_btn.get_theme_stylebox("normal")
	_buy_1_btn.pressed.connect(_set_buy_mode.bind(1))
	_buy_10_btn.pressed.connect(_set_buy_mode.bind(10))
	_buy_100_btn.pressed.connect(_set_buy_mode.bind(100))
	_buy_max_btn.pressed.connect(_set_buy_mode.bind(-1))
	_setup_audio_buses()
	_load_dialogue_table()
	_load_ui_text_table()
	_setup_experiments()
	_setup_dialogue_type_audio()
	_setup_purchase_audio()
	_setup_ambient_brown_noise()
	_setup_space_bgm()
	_pitch_drop_3d.exit_cutscene_finished.connect(_on_pitch_drop_exit_cutscene_finished)
	_pitch_drop_3d.warp_cutscene_finished.connect(_on_supernova_warp_cutscene_finished)
	_pitch_drop_3d.intro_cutscene_finished.connect(_on_intro_cutscene_finished)
	_setup_debug_font_select()
	for item in _facilities:
		_initial_facility_tps[str(item["id"])] = float(item["tps"])
	_populate_facilities()
	_populate_researches()
	_init_ui_fade_styles()
	_ensure_flavor_cursor()
	_load_settings()
	if _load_game():
		_refresh_ui()
	else:
		_refresh_ui()
		_setup_opening_sequence()
	if Engine.has_meta("lang_reload_overlay"):
		var overlay := Engine.get_meta("lang_reload_overlay") as CanvasLayer
		Engine.remove_meta("lang_reload_overlay")
		if overlay != null and is_instance_valid(overlay):
			var fade_in_rect := overlay.get_child(0) as ColorRect if overlay.get_child_count() > 0 else null
			if fade_in_rect != null:
				fade_in_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var tw := create_tween()
				tw.tween_interval(0.08)
				tw.tween_property(fade_in_rect, "color:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(overlay.queue_free)
			else:
				overlay.queue_free()


func _process(delta: float) -> void:
	if _flavor_cursor_label != null:
		_cursor_blink_timer = fmod(_cursor_blink_timer + delta, 1.1)
		_flavor_cursor_label.modulate.a = 1.0 if _cursor_blink_timer < 0.55 else 0.0
	if _final_singularity_3d != null and _final_singularity_3d.visible and _final_whiteout_rect != null:
		_final_whiteout_rect.color.a = _final_singularity_3d.whiteout_amount
		if _lcd_dot_overlay != null and _lcd_dot_overlay.material is ShaderMaterial:
			(_lcd_dot_overlay.material as ShaderMaterial).set_shader_parameter("motion_blur", _final_singularity_3d.speed_blur_amount)
	if _final_infty_assigned and not _assignment_typing:
		_update_infty_flicker(delta)
	_update_dialogue_sequence(delta)
	if _can_autosave():
		_autosave_accum += delta
		if _autosave_accum >= 1.0:
			_autosave_accum = 0.0
			_save_game()
	if _black_hole_completed and _final_freeze_t < 1.0:
		_final_freeze_t = minf(1.0, _final_freeze_t + delta / 3.5)
		if _final_freeze_t >= 1.0 and not _final_freeze_dialogue_queued:
			_queue_black_hole_complete_dialogue()
	var time_scale := 0.0 if _final_phase_active else (1.0 - smoothstep(0.0, 1.0, _final_freeze_t))
	if time_scale > 0.0001:
		if _combo_unlocked and _combo_charge > 0.0:
			if _combo_hold_timer > 0.0:
				_combo_hold_timer = maxf(0.0, _combo_hold_timer - delta)
			else:
				_combo_charge = maxf(0.0, _combo_charge - delta * 0.36)

		var tps := _get_total_tps() * time_scale
		if tps > 0.0:
			_tp += tps * delta

		if _experiment_assigned:
			_advance_elapsed_seconds(delta * _get_effective_experiment_speed())
	var linear_progress := 1.0 if (_experiment_ready_to_report or _experiment_reported or _black_hole_completed) else (clampf(_elapsed_seconds / maxf(_total_seconds, 1.0), 0.0, 1.0) if _experiment_assigned else 0.0)
	_update_active_experiment_3d(linear_progress)

	var display_progress := linear_progress
	if _use_log_progress:
		display_progress = clampf(log(1.0 + _elapsed_seconds) / log(1.0 + _total_seconds), 0.0, 1.0)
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

	_final_singularity_3d = FINAL_SINGULARITY_SCENE.instantiate() as FinalSingularity3D
	_final_singularity_3d.visible = false
	_final_singularity_3d.process_mode = Node.PROCESS_MODE_DISABLED
	_final_singularity_3d.drop_ready.connect(_on_final_drop_ready)
	_final_singularity_3d.sequence_finished.connect(_on_final_singularity_sequence_finished)
	_pitch_drop_viewport.add_child(_final_singularity_3d)

	_final_whiteout_rect = ColorRect.new()
	_final_whiteout_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_final_whiteout_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	_final_whiteout_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_final_whiteout_rect.z_index = 180
	add_child(_final_whiteout_rect)

	_final_title_label = Label.new()
	_final_title_label.text = "waiting for the pitchdrop"
	_final_title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_final_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_final_title_label.add_theme_font_override("font", BOLD_FONT)
	_final_title_label.add_theme_font_size_override("font_size", 48)
	_final_title_label.add_theme_color_override("font_color", Color(0.24, 0.27, 0.32, 1.0))
	_final_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_final_title_label.z_index = 185
	_final_title_label.visible = false
	_final_title_label.modulate.a = 0.0
	add_child(_final_title_label)

	_final_caption_label = Label.new()
	_final_caption_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_final_caption_label.offset_top = -110.0
	_final_caption_label.offset_bottom = -48.0
	_final_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_final_caption_label.add_theme_font_override("font", BOLD_FONT)
	_final_caption_label.add_theme_font_size_override("font_size", 24)
	_final_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_final_caption_label.z_index = 185
	_final_caption_label.visible = false
	_final_caption_label.modulate.a = 0.0
	add_child(_final_caption_label)

	_detach_button = Button.new()
	_detach_button.text = _get_ui_text("detach_btn", "特異点を切り離す")
	_detach_button.focus_mode = Control.FOCUS_NONE
	_detach_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_detach_button.offset_left = -130.0
	_detach_button.offset_top = -110.0
	_detach_button.offset_right = 130.0
	_detach_button.offset_bottom = -58.0
	_detach_button.add_theme_font_override("font", BOLD_FONT)
	_detach_button.add_theme_font_size_override("font_size", 20)
	_detach_button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	_detach_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	_detach_button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0, 1.0))
	var detach_sb := StyleBoxFlat.new()
	detach_sb.bg_color = Color(0.055, 0.065, 0.085, 0.98)
	detach_sb.border_width_left = 2
	detach_sb.border_width_top = 2
	detach_sb.border_width_right = 2
	detach_sb.border_width_bottom = 2
	detach_sb.border_color = Color(0.45, 0.52, 0.64, 1.0)
	var detach_sb_hover := detach_sb.duplicate() as StyleBoxFlat
	detach_sb_hover.bg_color = Color(0.11, 0.13, 0.17, 0.98)
	detach_sb_hover.border_color = Color(0.65, 0.72, 0.84, 1.0)
	_detach_button.add_theme_stylebox_override("normal", detach_sb)
	_detach_button.add_theme_stylebox_override("hover", detach_sb_hover)
	_detach_button.add_theme_stylebox_override("pressed", detach_sb_hover)
	_detach_button.z_index = 120
	_detach_button.visible = false
	_detach_button.modulate.a = 0.0
	_detach_button.pressed.connect(_on_detach_button_pressed)
	add_child(_detach_button)

	var time_readout_box := _remaining_value_label.get_parent() as Control
	if time_readout_box != null and time_readout_box.get_parent() != null:
		_time_readout_box = time_readout_box
		_time_readout_box.clip_contents = true
		_remaining_value_label.clip_contents = true
		var timer_footer := time_readout_box.get_parent()
		var idx := time_readout_box.get_index()
		_time_readout_container = Control.new()
		_time_readout_container.clip_contents = true
		_time_readout_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var min_h := maxf(time_readout_box.get_combined_minimum_size().y, 108.0)
		_time_readout_container.custom_minimum_size = Vector2(0.0, min_h)
		timer_footer.add_child(_time_readout_container)
		timer_footer.move_child(_time_readout_container, idx)

		timer_footer.remove_child(time_readout_box)
		_time_readout_container.add_child(time_readout_box)
		time_readout_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		_report_complete_row = HBoxContainer.new()
		_report_complete_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_report_complete_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_report_complete_row.add_theme_constant_override("separation", 0)
		_report_complete_row.visible = false

		var done_label := Label.new()
		done_label.text = _get_ui_text("exp_done_colon", "実験完了：")
		_report_done_label = done_label
		done_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		done_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		done_label.custom_minimum_size = Vector2(0.0, 62.0)
		done_label.add_theme_font_size_override("font_size", 42)
		done_label.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98, 1.0))

		_report_complete_button = Button.new()
		_report_complete_button.text = _get_ui_text("report_complete_btn", "完了を報告する")
		_report_complete_button.focus_mode = Control.FOCUS_NONE
		_report_complete_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_report_complete_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_report_complete_button.custom_minimum_size = Vector2(310.0, 62.0)
		_report_complete_button.add_theme_font_override("font", BOLD_FONT)
		_report_complete_button.add_theme_font_size_override("font_size", 30)
		_report_complete_button.add_theme_color_override("font_color", Color(0.88, 0.96, 0.92, 1.0))
		_report_complete_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		_report_complete_button.add_theme_color_override("font_pressed_color", Color(0.24, 0.96, 0.68, 1.0))
		var rep_sb := StyleBoxFlat.new()
		rep_sb.bg_color = Color(0.055, 0.065, 0.085, 0.95)
		rep_sb.border_width_left = 2
		rep_sb.border_width_top = 2
		rep_sb.border_width_right = 2
		rep_sb.border_width_bottom = 2
		rep_sb.border_color = Color(0.24, 0.96, 0.68, 1.0)
		rep_sb.content_margin_left = 24.0
		rep_sb.content_margin_top = 8.0
		rep_sb.content_margin_right = 24.0
		rep_sb.content_margin_bottom = 8.0
		var rep_sb_hover := rep_sb.duplicate() as StyleBoxFlat
		rep_sb_hover.bg_color = Color(0.09, 0.16, 0.14, 0.98)
		rep_sb_hover.border_color = Color(0.55, 1.0, 0.82, 1.0)
		_report_complete_button.add_theme_stylebox_override("normal", rep_sb)
		_report_complete_button.add_theme_stylebox_override("hover", rep_sb_hover)
		_report_complete_button.add_theme_stylebox_override("pressed", rep_sb_hover)
		_report_complete_button.pressed.connect(_on_report_complete_pressed)

		_report_complete_row.add_child(done_label)
		_report_complete_row.add_child(_report_complete_button)
		_time_readout_container.add_child(_report_complete_row)

		_bottom_completed_label = Label.new()
		_bottom_completed_label.text = _get_ui_text("exp_done", "実験完了")
		_bottom_completed_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bottom_completed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bottom_completed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_bottom_completed_label.add_theme_font_size_override("font_size", 44)
		_bottom_completed_label.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98, 1.0))
		_bottom_completed_label.visible = false
		_time_readout_container.add_child(_bottom_completed_label)

		_bottom_action_row = CenterContainer.new()
		_bottom_action_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bottom_action_row.visible = false

		_bottom_action_button = Button.new()
		_bottom_action_button.focus_mode = Control.FOCUS_NONE
		_bottom_action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_bottom_action_button.custom_minimum_size = Vector2(360.0, 62.0)
		_bottom_action_button.add_theme_font_override("font", BOLD_FONT)
		_bottom_action_button.add_theme_font_size_override("font_size", 28)
		_bottom_action_button.add_theme_color_override("font_color", Color(0.88, 0.96, 0.92, 1.0))
		_bottom_action_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		_bottom_action_button.add_theme_color_override("font_pressed_color", Color(0.24, 0.96, 0.68, 1.0))
		_bottom_action_button.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.50, 1.0))
		_bottom_action_button.add_theme_stylebox_override("normal", rep_sb.duplicate())
		_bottom_action_button.add_theme_stylebox_override("hover", rep_sb_hover.duplicate())
		_bottom_action_button.add_theme_stylebox_override("pressed", rep_sb_hover.duplicate())
		var act_sb_dis := rep_sb.duplicate() as StyleBoxFlat
		act_sb_dis.border_color = Color(0.30, 0.36, 0.34, 0.7)
		_bottom_action_button.add_theme_stylebox_override("disabled", act_sb_dis)
		_bottom_action_button.pressed.connect(func() -> void:
			if _bottom_action_callback.is_valid():
				_bottom_action_callback.call()
		)
		_bottom_action_row.add_child(_bottom_action_button)
		_time_readout_container.add_child(_bottom_action_row)

		_time_wipe_rect = ColorRect.new()
		_time_wipe_rect.color = Color(1.0, 0.52, 0.14, 1.0)
		_time_wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_time_wipe_rect.z_index = 10
		_time_wipe_rect.visible = false
		_time_readout_container.add_child(_time_wipe_rect)

	_top_wipe_rect = ColorRect.new()
	_top_wipe_rect.color = Color(1.0, 0.52, 0.14, 1.0)
	_top_wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_wipe_rect.z_index = 45
	_top_wipe_rect.visible = false
	add_child(_top_wipe_rect)

	_infty_overflow_label = RichTextLabel.new()
	_infty_overflow_label.bbcode_enabled = true
	_infty_overflow_label.fit_content = true
	_infty_overflow_label.scroll_active = false
	_infty_overflow_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_infty_overflow_label.clip_contents = false
	_infty_overflow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_infty_overflow_label.add_theme_font_override("normal_font", BOLD_FONT)
	_infty_overflow_label.add_theme_font_size_override("normal_font_size", 38)
	_infty_overflow_label.z_index = 50
	_infty_overflow_label.visible = false
	var infty_shader := load("res://assets/shaders/infty_glitch.gdshader") as Shader
	if infty_shader != null:
		var infty_mat := ShaderMaterial.new()
		infty_mat.shader = infty_shader
		infty_mat.set_shader_parameter("glitch_amount", 0.0)
		_infty_overflow_label.material = infty_mat
	add_child(_infty_overflow_label)

	for exp_data in EXPERIMENTS:
		_debug_experiment_select.add_item(exp_data["label"])
	_debug_experiment_select.add_item("4. ブラックホール完了直前（終盤）")
	_debug_experiment_select.add_item("5. 最終セリフ（沈み込み完了直後）")
	_debug_experiment_select.item_selected.connect(_on_debug_experiment_selected)
	_debug_experiment_select.select(0)
	_pitch_drop_3d.make_camera_current()


func _on_debug_window_toggled() -> void:
	_debug_window.visible = not _debug_window.visible


func _setup_settings_button_style() -> void:
	if _settings_button == null:
		return
	var sb_empty := StyleBoxEmpty.new()
	sb_empty.content_margin_left = 6.0
	sb_empty.content_margin_top = 4.0
	sb_empty.content_margin_right = 6.0
	sb_empty.content_margin_bottom = 4.0

	_settings_button.add_theme_stylebox_override("normal", sb_empty)
	_settings_button.add_theme_stylebox_override("hover", sb_empty)
	_settings_button.add_theme_stylebox_override("pressed", sb_empty)
	_settings_button.add_theme_stylebox_override("disabled", sb_empty)
	_settings_button.add_theme_stylebox_override("focus", sb_empty)
	_settings_button.add_theme_color_override("icon_normal_color", Color(0.68, 0.74, 0.82, 1.0))
	_settings_button.add_theme_color_override("icon_hover_color", Color(1.0, 0.96, 0.90, 1.0))
	_settings_button.add_theme_color_override("icon_pressed_color", Color(1.0, 0.52, 0.14, 1.0))


func _on_settings_button_pressed() -> void:
	_play_facility_buy_sfx()
	if _settings_overlay != null:
		_settings_overlay.visible = not _settings_overlay.visible


func _setup_settings_overlay() -> void:
	if _pitch_drop_margin == null or _settings_overlay != null:
		return
	_settings_overlay = PanelContainer.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.074, 0.064, 0.070, 0.76)
	panel_sb.border_width_left = 4
	panel_sb.border_width_top = 4
	panel_sb.border_width_right = 4
	panel_sb.border_width_bottom = 4
	panel_sb.border_color = Color(1.0, 0.52, 0.14, 0.95)
	panel_sb.content_margin_left = 4.0
	panel_sb.content_margin_top = 4.0
	panel_sb.content_margin_right = 4.0
	panel_sb.content_margin_bottom = 4.0
	_settings_overlay.add_theme_stylebox_override("panel", panel_sb)
	_pitch_drop_margin.add_child(_settings_overlay)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 0)
	_settings_overlay.add_child(vbox)

	# Header
	var header := PanelContainer.new()
	var header_sb := StyleBoxFlat.new()
	header_sb.bg_color = Color(0.062, 0.052, 0.058, 0.86)
	header_sb.border_width_bottom = 1
	header_sb.border_color = Color(0.28, 0.22, 0.20, 1.0)
	header_sb.content_margin_left = 14.0
	header_sb.content_margin_top = 10.0
	header_sb.content_margin_right = 10.0
	header_sb.content_margin_bottom = 10.0
	header.add_theme_stylebox_override("panel", header_sb)
	vbox.add_child(header)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 0)
	header.add_child(header_row)

	var title := Label.new()
	title.text = _get_ui_text("settings_title", "SETTINGS / 設定")
	_settings_title_label = title
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96, 1.0))
	header_row.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.custom_minimum_size = Vector2(34.0, 32.0)
	close_btn.add_theme_font_size_override("font_size", 20)
	var close_empty := StyleBoxEmpty.new()
	close_btn.add_theme_stylebox_override("normal", close_empty)
	close_btn.add_theme_stylebox_override("hover", close_empty)
	close_btn.add_theme_stylebox_override("pressed", close_empty)
	close_btn.add_theme_color_override("font_color", Color(0.65, 0.70, 0.78, 1.0))
	close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.52, 0.14, 1.0))
	close_btn.pressed.connect(func() -> void:
		_play_facility_buy_sfx()
		if _settings_overlay != null:
			_settings_overlay.visible = false
	)
	header_row.add_child(close_btn)

	_settings_row_labels.clear()
	# Helper to add tight bordered rows
	var add_row := func(label_text: String, ctrl: Control, _is_last: bool = false, ui_key: String = "") -> void:
		var row_panel := PanelContainer.new()
		var row_sb := StyleBoxFlat.new()
		row_sb.bg_color = Color(0.078, 0.068, 0.072, 0.42)
		row_sb.border_width_bottom = 1
		row_sb.border_color = Color(0.24, 0.19, 0.18, 1.0)
		row_sb.content_margin_left = 16.0
		row_sb.content_margin_top = 14.0
		row_sb.content_margin_right = 16.0
		row_sb.content_margin_bottom = 14.0
		row_panel.add_theme_stylebox_override("panel", row_sb)
		vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row_panel.add_child(row)

		var lbl := Label.new()
		lbl.text = label_text
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94, 1.0))
		if not ui_key.is_empty():
			_settings_row_labels.append({"label": lbl, "key": ui_key})
		row.add_child(lbl)
		row.add_child(ctrl)

	var slider_track := StyleBoxFlat.new()
	slider_track.bg_color = Color(0.058, 0.066, 0.086, 1.0)
	slider_track.border_width_left = 1
	slider_track.border_width_top = 1
	slider_track.border_width_right = 1
	slider_track.border_width_bottom = 1
	slider_track.border_color = Color(0.22, 0.25, 0.30, 1.0)
	slider_track.content_margin_top = 7.0
	slider_track.content_margin_bottom = 7.0

	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color(1.0, 0.52, 0.14, 0.88)
	slider_fill.border_width_left = 1
	slider_fill.border_width_top = 1
	slider_fill.border_width_bottom = 1
	slider_fill.border_color = Color(1.0, 0.62, 0.24, 1.0)
	slider_fill.content_margin_top = 7.0
	slider_fill.content_margin_bottom = 7.0

	var slider_fill_hl := slider_fill.duplicate() as StyleBoxFlat
	slider_fill_hl.bg_color = Color(1.0, 0.62, 0.24, 1.0)

	var make_rect_grabber := func(fill_col: Color, border_col: Color) -> ImageTexture:
		var img := Image.create(10, 22, false, Image.FORMAT_RGBA8)
		img.fill(border_col)
		for y in range(1, 21):
			for x in range(1, 9):
				img.set_pixel(x, y, fill_col)
		return ImageTexture.create_from_image(img)

	var grabber_tex: ImageTexture = make_rect_grabber.call(Color(0.88, 0.92, 0.96, 1.0), Color(0.20, 0.24, 0.30, 1.0))
	var grabber_hl_tex: ImageTexture = make_rect_grabber.call(Color(1.0, 0.96, 0.90, 1.0), Color(1.0, 0.52, 0.14, 1.0))

	var num_sb := StyleBoxFlat.new()
	num_sb.bg_color = Color(0.055, 0.062, 0.08, 1.0)
	num_sb.border_width_left = 1
	num_sb.border_width_top = 1
	num_sb.border_width_right = 1
	num_sb.border_width_bottom = 1
	num_sb.border_color = Color(0.22, 0.25, 0.30, 1.0)
	num_sb.content_margin_left = 6.0
	num_sb.content_margin_top = 2.0
	num_sb.content_margin_right = 6.0
	num_sb.content_margin_bottom = 2.0

	var num_sb_focus := num_sb.duplicate() as StyleBoxFlat
	num_sb_focus.border_color = Color(1.0, 0.52, 0.14, 1.0)

	var vol_items := [
		["settings_master", "マスター音量", &"Master"],
		["settings_bgm", "BGM音量", &"BGM"],
		["settings_sfx", "効果音音量", &"SFX"],
		["settings_cinematic", "演出音量", &"Cinematic"],
	]
	for item in vol_items:
		var ui_key: String = item[0]
		var vol_name: String = _get_ui_text(ui_key, item[1])
		var bus_name: StringName = item[2]
		var ctrl_box := HBoxContainer.new()
		ctrl_box.add_theme_constant_override("separation", 8)

		var val_input := LineEdit.new()
		val_input.text = "100"
		val_input.max_length = 3
		val_input.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_input.custom_minimum_size = Vector2(54.0, 28.0)
		val_input.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		val_input.add_theme_font_size_override("font_size", 18)
		val_input.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98, 1.0))
		val_input.add_theme_stylebox_override("normal", num_sb)
		val_input.add_theme_stylebox_override("focus", num_sb_focus)

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = 100.0
		slider.custom_minimum_size = Vector2(180.0, 28.0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slider.focus_mode = Control.FOCUS_NONE
		slider.add_theme_stylebox_override("slider", slider_track)
		slider.add_theme_stylebox_override("grabber_area", slider_fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", slider_fill_hl)
		slider.add_theme_icon_override("grabber", grabber_tex)
		slider.add_theme_icon_override("grabber_highlight", grabber_hl_tex)

		slider.value_changed.connect(func(val: float) -> void:
			val_input.text = "%d" % int(round(val))
			_volume_values[bus_name] = val
			_apply_bus_volume(bus_name, val)
			if not _is_loading_state:
				_save_settings()
		)
		_volume_sliders[bus_name] = slider
		_volume_inputs[bus_name] = val_input

		var commit_input := func(raw_text: String) -> void:
			var cleaned := raw_text.strip_edges()
			if cleaned.is_valid_float() or cleaned.is_valid_int():
				var parsed := clampf(round(cleaned.to_float()), 0.0, 100.0)
				slider.value = parsed
				val_input.text = "%d" % int(parsed)
				_apply_bus_volume(bus_name, parsed)
			else:
				val_input.text = "%d" % int(round(slider.value))

		val_input.text_submitted.connect(func(txt: String) -> void:
			commit_input.call(txt)
			val_input.release_focus()
		)
		val_input.focus_exited.connect(func() -> void:
			commit_input.call(val_input.text)
		)

		ctrl_box.add_child(val_input)
		ctrl_box.add_child(slider)
		add_row.call(vol_name, ctrl_box, false, ui_key)

	var lang_opt := OptionButton.new()
	lang_opt.add_item("日本語")
	lang_opt.add_item("English")
	lang_opt.select(0 if _current_lang == "ja" else 1)
	lang_opt.focus_mode = Control.FOCUS_NONE
	lang_opt.add_theme_font_size_override("font_size", 19)
	lang_opt.custom_minimum_size = Vector2(180.0, 36.0)
	lang_opt.item_selected.connect(func(idx: int) -> void:
		var new_lang := "ja" if idx == 0 else "en"
		if new_lang == _current_lang:
			return
		_play_facility_buy_sfx()
		_restart_with_language(new_lang)
	)
	_settings_lang_option = lang_opt
	add_row.call(_get_ui_text("settings_lang", "言語 / Language"), lang_opt, false, "settings_lang")

	var scale_opt := OptionButton.new()
	scale_opt.add_item(_get_ui_text("scale_opt_linear", "通常"))
	scale_opt.add_item(_get_ui_text("scale_opt_log", "対数"))
	scale_opt.select(1 if _use_log_progress else 0)
	scale_opt.focus_mode = Control.FOCUS_NONE
	scale_opt.add_theme_font_size_override("font_size", 19)
	scale_opt.custom_minimum_size = Vector2(180.0, 36.0)
	scale_opt.item_selected.connect(func(idx: int) -> void:
		_play_facility_buy_sfx()
		_use_log_progress = (idx == 1)
		if _scale_mode_button != null:
			_scale_mode_button.text = _get_ui_text("scale_log", "表示: 対数") if _use_log_progress else _get_ui_text("scale_normal", "表示: 通常")
		_refresh_ui()
		if not _is_loading_state:
			_save_settings()
	)
	_settings_scale_option = scale_opt
	add_row.call(_get_ui_text("settings_progress_scale", "進捗バー表示"), scale_opt, false, "settings_progress_scale")

	var fs_check := CheckBox.new()
	fs_check.text = _get_ui_text("settings_enabled", "有効")
	fs_check.focus_mode = Control.FOCUS_NONE
	fs_check.add_theme_font_size_override("font_size", 19)
	_settings_fs_check = fs_check
	add_row.call(_get_ui_text("settings_fullscreen", "フルスクリーン"), fs_check, true, "settings_fullscreen")


func _on_debug_window_closed() -> void:
	_debug_window.visible = false


func _on_debug_complete_exp_pressed() -> void:
	var phase_idx := _get_current_phase_index()
	if phase_idx < 0 or phase_idx >= EXPERIMENTS.size():
		return
	var saved_exp_id := _current_experiment_id
	_restore_ui_immediately()
	_current_experiment_id = saved_exp_id
	_pitch_drop_3d.set_room_visible(phase_idx == 0)
	_apply_experiment_selection(phase_idx)
	_experiment_assigned = true
	_experiment_reported = false
	_experiment_ready_to_report = true
	_remaining_seconds = 0.0
	_elapsed_seconds = _total_seconds
	_elapsed_sub_accum = 0.0
	if _goal_label != null:
		_goal_label.text = str(EXPERIMENTS[phase_idx]["goal"])
	if _time_readout_box != null:
		_time_readout_box.visible = false
	if _bottom_completed_label != null:
		_bottom_completed_label.visible = false
	if _bottom_action_row != null:
		_bottom_action_row.visible = false
		_bottom_action_row.modulate.a = 1.0
	if _bottom_action_button != null:
		_bottom_action_button.disabled = false
	_bottom_action_callback = Callable()
	if _report_complete_row != null:
		_report_complete_row.visible = true
	if _experiment_progress != null:
		var base_fill := _experiment_progress.get_theme_stylebox("fill")
		var fill_sb := (base_fill.duplicate() as StyleBoxFlat) if base_fill is StyleBoxFlat else StyleBoxFlat.new()
		fill_sb.bg_color = Color(0.24, 0.96, 0.68, 1.0)
		_experiment_progress.add_theme_stylebox_override("fill", fill_sb)
	_update_active_experiment_3d(1.0)
	_refresh_ui()
	_start_report_highlight()


func _on_debug_experiment_selected(index: int) -> void:
	if index == 3:
		_restore_ui_immediately()
		_pitch_drop_3d.set_room_visible(false)
		_simulate_debug_progression(3)
		_apply_experiment_selection(2)
		_experiment_assigned = true
		_goal_label.text = str(EXPERIMENTS[2]["goal"])
		_remaining_seconds = minf(_total_seconds * 0.04, _get_effective_experiment_speed() * 3.0)
		_elapsed_seconds = maxf(0.0, _total_seconds - _remaining_seconds)
		_elapsed_sub_accum = 0.0
		_update_active_experiment_3d(_elapsed_seconds / maxf(_total_seconds, 1.0))
		_refresh_ui()
		_play_phase_bgm("black_hole", 0.8)
		return
	if index == 4:
		_restore_ui_immediately()
		_pitch_drop_3d.set_room_visible(false)
		_simulate_debug_progression(3)
		_apply_experiment_selection(2)
		_remaining_seconds = 0.0
		_elapsed_seconds = _total_seconds
		_elapsed_sub_accum = 0.0
		_black_hole_completed = true
		_negentropy_research_unlocked = true
		_final_freeze_t = 1.0
		_final_freeze_dialogue_queued = true
		_final_phase_active = true
		_final_compressor_purchased = true
		_final_click_started = true
		_final_click_count = 10
		_final_singularity_started = true
		_final_intro_ready = true
		_final_system_dialogue_done = true
		_final_drop_ready_flag = true
		_final_warning_started = false
		for item in _researches:
			if item["id"] == "negentropy_compressor":
				item["purchased"] = true
		_goal_label.text = "目標：新たな特異点を生成する"
		_infty_flicker_seg_count = _get_min_infty_tail_segments()
		_final_infty_assigned = true
		_final_infty_text = _build_default_infty_text(_infty_flicker_seg_count)
		_update_active_experiment_3d(1.0)
		if _black_hole_3d != null:
			_black_hole_3d.set_roar_active(false)
		if _final_singularity_3d != null:
			_final_singularity_3d.visible = true
			_final_singularity_3d.process_mode = Node.PROCESS_MODE_INHERIT
			_final_singularity_3d.make_camera_current()
			_final_singularity_3d.jump_to_drop_ready()
		_refresh_ui()
		_play_phase_bgm("final_singularity", 1.2)
		_try_start_final_warning_dialogue()
		return
	if index < 0 or index >= EXPERIMENTS.size():
		return
	_restore_ui_immediately()
	_pitch_drop_3d.set_room_visible(index == 0)
	_simulate_debug_progression(index)
	_apply_experiment_selection(index)
	_experiment_assigned = true
	_goal_label.text = str(EXPERIMENTS[index]["goal"])
	_refresh_ui()
	_play_phase_bgm(_current_experiment_id, 0.8)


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
	_dialogue_queue.clear()
	_dialogue_active = false
	_dialogue_pending = false
	_dialogue_pending_elapsed = 0.0
	_dialogue_line_elapsed = 0.0
	_intro_click_dialogue_shown = false
	_phase1_click_count = 0
	_triggered_dialogues.clear()
	_dialogue_on_finished = Callable()
	if _flavor_highlight_frame != null and is_instance_valid(_flavor_highlight_frame):
		_flavor_highlight_frame.queue_free()
		_flavor_highlight_frame = null
	_stop_click_intro_highlight()
	_stop_research_highlight()
	_stop_safety_highlight()
	if _safety_release_row != null and is_instance_valid(_safety_release_row):
		_safety_release_row.queue_free()
	_safety_release_row = null
	_safety_release_button = null
	_black_hole_completed = false
	_experiment_assigned = false
	_final_infty_assigned = false
	_final_infty_text = ""
	_experiment_ready_to_report = false
	_experiment_reported = false
	_negentropy_research_unlocked = false
	_final_freeze_t = 0.0
	_final_freeze_dialogue_queued = false
	_final_phase_active = false
	_final_click_started = false
	_final_click_count = 0
	_final_singularity_started = false
	_final_intro_ready = false
	_final_compressor_purchased = false
	_final_system_dialogue_done = false
	_final_drop_ready_flag = false
	_final_warning_started = false
	if _dialogue_timer_bar != null:
		_dialogue_timer_bar.visible = false
		_dialogue_timer_bar.value = 0.0
	_clear_flavor_log()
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

	var total_budget: float = 3.0e9 if target_phase_index == 1 else (2.0e17 if target_phase_index == 2 else 5.0e25)
	var remaining: float = total_budget

	for _step in range(2000):
		var bought_any: bool = false
		var all_p0_owned: bool = _are_phase0_facilities_owned()

		# 1. Utility & acceleration researches unlocked in prior phases
		for item in _researches:
			if int(item.get("min_phase", 0)) >= target_phase_index:
				continue
			var effect: String = str(item["effect"])
			if effect != "accel" and effect != "facility_speed_bonus" and effect != "bulk_buy" and effect != "combo_mult" and effect != "combo_cap" and effect != "click_time" and effect != "click_time_base" and effect != "click_tps":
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
			var unlocked: bool = phase_first or (i == 0) or (int(_facilities[i - 1]["count"]) >= 3)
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
	if bool(item.get("requires_black_hole_complete", false)):
		return _negentropy_research_unlocked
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
	_experiment_assigned = false
	_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds
	_elapsed_seconds = 0.0
	_elapsed_sub_accum = 0.0
	_reset_report_complete_ui()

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
		"supernova":
			_supernova_3d.experiment_progress = linear_progress
			_supernova_3d.speed_multiplier = _experiment_speed
		"black_hole":
			_black_hole_3d.experiment_progress = linear_progress
			_black_hole_3d.speed_multiplier = _experiment_speed
	if (_elapsed_seconds >= _total_seconds or _remaining_seconds <= 0.0) and not _experiment_ready_to_report and not _experiment_reported and not _black_hole_completed and _cutscene_phase == 0:
		_on_experiment_timer_finished()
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
	_scale_mode_button.text = _get_ui_text("scale_log", "表示: 対数") if _use_log_progress else _get_ui_text("scale_normal", "表示: 通常")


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


func _advance_elapsed_seconds(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev_elapsed := _elapsed_seconds
	var next_elapsed := prev_elapsed + amount + _elapsed_sub_accum
	var actual_delta := next_elapsed - prev_elapsed
	if actual_delta > 0.0:
		_elapsed_seconds = minf(_total_seconds, next_elapsed)
		_elapsed_sub_accum = maxf(0.0, (amount + _elapsed_sub_accum) - actual_delta)
	else:
		_elapsed_sub_accum += amount
	_remaining_seconds = maxf(0.0, _total_seconds - _elapsed_seconds)


func _on_click_pressed() -> void:
	if _final_click_started:
		if not _final_singularity_started:
			_final_click_count += 1
			if _final_click_count == 1:
				_stop_click_intro_highlight()
			if _final_click_count >= 10:
				_start_final_singularity_from_clicks()
		elif _final_singularity_3d != null:
			_final_singularity_3d.add_compression_pulse()
		return
	if _opening_active or _black_hole_completed or _final_phase_active or _cutscene_phase > 0:
		return
	if _get_current_phase_index() == 0:
		_phase1_click_count += 1
		if _phase1_click_count == 1:
			_stop_click_intro_highlight()
	if _combo_unlocked:
		_combo_charge = minf(_combo_max_bonus, _combo_charge + 0.14)
		_combo_hold_timer = 0.35
	_tp += _get_click_gain()
	if _click_time_unlocked and _experiment_assigned:
		_advance_elapsed_seconds(_click_time_base * _get_effective_experiment_speed())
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
				item["count"] = int(item["count"]) + qty
				var fac_node: ShopItem = _facility_nodes.get(item_id, null) as ShopItem
				_recompute_experiment_speed()
				_refresh_ui()
				_try_trigger_facility_dialogue(item_id, int(item["count"]))
				if fac_node != null:
					fac_node.play_purchase_feedback(Color(0.18, 0.96, 0.64, 1.0), false)
				_play_facility_buy_sfx()
				if _can_autosave():
					_save_game()
			return


func _get_research_display_name(item: Dictionary) -> String:
	var base_name := _get_research_text(item, "name")
	if item.get("repeatable", false):
		if item["id"] == "pitch_accel_1":
			return "%s Mk.%d" % [base_name, int(item.get("count", 0)) + 1]
		return "%s Lv.%d" % [base_name, int(item.get("count", 0)) + 1]
	return base_name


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
					if max_lv > 0 and int(item["count"]) >= max_lv and _hovered_research_id == item_id:
						_hovered_research_id = ""
				else:
					item["purchased"] = true
					if _hovered_research_id == item_id:
						_hovered_research_id = ""
				var res_node: ShopItem = _research_nodes.get(item_id, null) as ShopItem
				var will_hide: bool = (not is_rep) or (max_lv > 0 and int(item.get("count", 0)) >= max_lv)
				if res_node != null:
					res_node.play_purchase_feedback(Color(0.18, 0.96, 0.64, 1.0), will_hide)
				_play_facility_buy_sfx()
				_apply_research_effect(item)
				_refresh_ui()
				_update_shop_tooltip()
				if _can_autosave():
					_save_game()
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
	elif effect == "final_singularity":
		_stop_research_highlight()
		_begin_final_singularity_sequence()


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
	return _experiment_speed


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
	if _cutscene_phase > 0:
		_hovered_facility_id = ""
		_hovered_research_id = ""
		_shop_tooltip.visible = false
		return
	if hovered:
		_hovered_facility_id = item_id
		_hovered_research_id = ""
	elif _hovered_facility_id == item_id:
		_hovered_facility_id = ""
	_update_shop_tooltip()


func _on_research_hover_changed(item_id: String, hovered: bool) -> void:
	if _cutscene_phase > 0:
		_hovered_facility_id = ""
		_hovered_research_id = ""
		_shop_tooltip.visible = false
		return
	if hovered:
		_hovered_research_id = item_id
		_hovered_facility_id = ""
	elif _hovered_research_id == item_id:
		_hovered_research_id = ""
	_update_shop_tooltip()


func _update_shop_tooltip() -> void:
	if _cutscene_phase > 0:
		_shop_tooltip.visible = false
		return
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
		var display_name: String = _get_facility_text(target_item, "name") if count >= 1 else "???"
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
			_get_ui_text("owned_fmt", "所持数: %s") % _format_int(count),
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
		var price_text := _get_ui_text("purchased_label", "完了") if purchased else "%s TP" % _format_tp(cost)
		_shop_tooltip.set_research_data(
			icon_tex,
			_get_research_display_name(target_res),
			price_text,
			purchased,
			affordable,
			_get_research_text(target_res, "desc")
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
	var time_scale := 0.0 if _final_phase_active else (1.0 - smoothstep(0.0, 1.0, _final_freeze_t))
	var boost_mult := _get_tp_boost_multiplier()
	var combo_mult := _get_combo_multiplier()
	var boosted_base_tps := _get_base_tps() * boost_mult * time_scale
	var total_tps := boosted_base_tps * combo_mult
	_tp_value_label.text = "%s TP" % _format_tp(_tp)
	_tps_label.text = "%s TP/s" % _format_float(boosted_base_tps, 1)
	var show_mult := _combo_unlocked
	_tp_mult_label.visible = show_mult
	_tp_mult_label.text = "x%.1f" % combo_mult
	_tp_final_label.visible = show_mult
	_tp_final_label.text = "= %s TP/s" % _format_float(total_tps, 1)
	_click_button.time_scale = time_scale
	_click_button.reverse_on_click = _final_click_started
	_click_button.show_combo_mult = _combo_unlocked
	_click_button.combo_multiplier = combo_mult
	_click_button.combo_max_multiplier = 1.0 + _combo_max_bonus
	_click_button.show_click_time = _click_time_unlocked
	_click_button.click_time_seconds = _click_time_base * _experiment_speed
	_click_button.click_amount = _get_click_gain()

	_update_remaining_time_labels(_remaining_seconds)
	_speed_label.text = "%s%s" % [_get_ui_text("speed_prefix", "進行速度 x"), _format_double(_experiment_speed)]

	_update_bulk_buy_buttons()
	var fac_scroll := _facility_list.get_parent() as ScrollContainer if _facility_list != null else null
	var was_fac_at_bottom := false
	if fac_scroll != null:
		var fvbar := fac_scroll.get_v_scroll_bar()
		if fvbar != null:
			was_fac_at_bottom = fvbar.value >= maxf(0.0, fvbar.max_value - fvbar.page - 6.0)
	var any_fac_newly_unlocked := false

	var phase_idx := _get_current_phase_index()
	for i in range(_facilities.size()):
		var item: Dictionary = _facilities[i]
		var node: ShopItem = _facility_nodes[item["id"]]
		var buy_info := _get_facility_buy_info(item)
		var count: int = item["count"]
		var min_phase: int = int(item.get("min_phase", 0))
		var phase_first: bool = item.get("phase_first", false)
		var unlocked := (phase_idx >= min_phase) and (phase_first or (i == 0) or (int(_facilities[i - 1]["count"]) >= 3))
		if unlocked and not node.visible:
			any_fac_newly_unlocked = true
		node.visible = unlocked
		node.set_title_text(_get_facility_text(item, "name") if count >= 1 else "???")
		node.update_state(
			str(buy_info["cost_text"]),
			_format_int(count),
			bool(buy_info["affordable"])
		)
		_pitch_drop_3d.set_facility_count(item["id"], count)
		_supernova_3d.set_facility_count(item["id"], count)
		_black_hole_3d.set_facility_count(item["id"], count)

	if any_fac_newly_unlocked and was_fac_at_bottom and not _is_loading_state and fac_scroll != null:
		_scroll_facility_to_bottom_after_frame(fac_scroll)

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
			_get_ui_text("purchased_label", "完了") if purchased else "%s TP" % _format_tp(cost),
			"",
			(not purchased) and (_debug_ignore_cost or (_tp >= cost))
		)


func _on_debug_dialogue_test_pressed() -> void:
	const SAMPLE_LINES: Array[String] = [
		"こんにちは。",
		"我々の使命は、宇宙の死を見届けること。",
		"頑張りましょう。",
		"観測計器の同期を確認しました。時間粒子の揺らぎは規定値内に収まっています。",
		"外宇宙の星々が少しずつ遠ざかり、観測室の計器だけが静かに時を刻み続けています。",
	]
	var line: String = SAMPLE_LINES[_debug_dialogue_idx % SAMPLE_LINES.size()]
	_debug_dialogue_idx += 1
	_append_flavor(line)


func _try_trigger_facility_dialogue(item_id: String, count: int) -> void:
	if count < 3:
		return
	if item_id == "hourglass":
		if not _intro_click_dialogue_shown and _get_current_phase_index() == 0:
			_intro_click_dialogue_shown = true
			_stop_click_intro_highlight()
			_enqueue_dialogue(_get_dialogue_lines("fac_hourglass"), func() -> void:
				_reveal_experiment_assignment(_get_goal_text(str(EXPERIMENTS[0]["id"])))
			)
		return
	const DIALOGUE_FACILITY_IDS := [
		"sundial",
		"orrery",
		"solar_probe",
		"space_telescope",
		"deep_space_probe",
		"penrose_gen",
		"time_machine",
		"vacuum_pump",
	]
	if not DIALOGUE_FACILITY_IDS.has(item_id):
		return
	var key := "fac_%s_3" % item_id
	if _triggered_dialogues.has(key):
		return
	_triggered_dialogues[key] = true
	var lines := _get_dialogue_lines("fac_%s" % item_id)
	_enqueue_dialogue(lines)


func _calc_dialogue_line_duration(text: String) -> float:
	return maxf(2.5, 1.8 + float(text.length()) * 0.15)


func _enqueue_dialogue(lines: Array[String], on_finished: Callable = Callable()) -> void:
	if lines.is_empty():
		return
	if on_finished.is_valid():
		_dialogue_on_finished = on_finished
	for line in lines:
		if not line.is_empty():
			_dialogue_queue.append(line)
	if not _dialogue_active and not _dialogue_pending and not _dialogue_queue.is_empty():
		_dialogue_pending = true
		_dialogue_pending_elapsed = 0.0
		if not _is_flavor_at_bottom() and _flavor_new_log_btn != null:
			_flavor_new_log_btn.visible = true
		_spawn_flavor_attention_highlight()


func _get_attention_target_rect(target: Control) -> Rect2:
	if target is PulseClickButton:
		return (target as PulseClickButton).get_click_global_rect()
	if target == _goal_label and _goal_label != null:
		var gr := _goal_label.get_global_rect()
		var font := _goal_label.get_theme_font("font")
		var font_sz := _goal_label.get_theme_font_size("font_size")
		if font != null:
			var text_sz := font.get_string_size(_goal_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
			var w := minf(gr.size.x, text_sz.x + 28.0)
			var h := maxf(gr.size.y, text_sz.y + 8.0)
			var x := gr.position.x + (gr.size.x - w) * 0.5
			var y := gr.position.y + (gr.size.y - h) * 0.5
			return Rect2(Vector2(x, y), Vector2(w, h))
		return gr
	return target.get_global_rect()


func _spawn_attention_frame(target: Control, parent_clip: Control = null) -> ReferenceRect:
	if target == null:
		return null
	var rect := _get_attention_target_rect(target)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return null
	var frame := ReferenceRect.new()
	frame.editor_only = false
	frame.border_color = Color(0.24, 0.96, 0.68, 1.0)
	frame.border_width = 3.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent_clip != null:
		frame.z_index = 0
		rect.position -= parent_clip.global_position
		parent_clip.add_child(frame)
	else:
		frame.z_index = 40
		add_child(frame)
	frame.position = rect.position - Vector2(14.0, 14.0)
	frame.size = rect.size + Vector2(28.0, 28.0)
	frame.modulate.a = 0.0
	return frame


func _append_converge_passes(tw: Tween, frame: ReferenceRect, target: Control, passes: int, converge_sec: float = 0.44, fade_sec: float = 0.24) -> void:
	for pass_idx in range(passes):
		if pass_idx > 0:
			tw.tween_interval(0.10)
			tw.tween_callback(func() -> void:
				if is_instance_valid(frame) and is_instance_valid(target):
					var r := _get_attention_target_rect(target)
					frame.position = r.position - Vector2(14.0, 14.0)
					frame.size = r.size + Vector2(28.0, 28.0)
					frame.modulate.a = 0.0
			)
		var rect := _get_attention_target_rect(target)
		tw.tween_property(frame, "position", rect.position, converge_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(frame, "size", rect.size, converge_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(frame, "modulate:a", 1.0, converge_sec * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(frame, "modulate:a", 0.0, fade_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _spawn_flavor_attention_highlight() -> void:
	if _flavor_highlight_frame != null and is_instance_valid(_flavor_highlight_frame):
		_flavor_highlight_frame.queue_free()
	var frame := _spawn_attention_frame(_flavor_box)
	if frame == null:
		return
	_flavor_highlight_frame = frame
	var tw := create_tween()
	_append_converge_passes(tw, frame, _flavor_box, 2)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _flavor_highlight_frame == frame:
			_flavor_highlight_frame = null
	)
	var sfx_tw := create_tween()
	sfx_tw.tween_interval(0.08)
	sfx_tw.tween_callback(_play_flavor_alert_sfx)
	sfx_tw.tween_interval(0.78)
	sfx_tw.tween_callback(_play_flavor_alert_sfx)


func _start_click_intro_highlight() -> void:
	if _phase1_click_count > 0 or _get_current_phase_index() != 0:
		return
	_stop_click_intro_highlight()
	if is_inside_tree():
		await get_tree().process_frame
	if _phase1_click_count > 0 or _get_current_phase_index() != 0:
		return
	var frame := _spawn_attention_frame(_click_button)
	if frame == null:
		return
	_click_highlight_frame = frame
	var tw := create_tween()
	_click_highlight_tween = tw
	_append_converge_passes(tw, frame, _click_button, 1, 0.68, 0.36)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _click_highlight_frame == frame:
			_click_highlight_frame = null
		if _phase1_click_count == 0 and _get_current_phase_index() == 0:
			_start_click_intro_highlight()
	)


func _stop_click_intro_highlight() -> void:
	if _click_highlight_tween != null and _click_highlight_tween.is_running():
		_click_highlight_tween.kill()
	_click_highlight_tween = null
	if _click_highlight_frame != null and is_instance_valid(_click_highlight_frame):
		_click_highlight_frame.queue_free()
	_click_highlight_frame = null


func _start_click_final_highlight() -> void:
	if not _final_click_started or _final_click_count > 0 or _final_singularity_started:
		return
	_stop_click_intro_highlight()
	if is_inside_tree():
		await get_tree().process_frame
	if not _final_click_started or _final_click_count > 0 or _final_singularity_started:
		return
	var frame := _spawn_attention_frame(_click_button)
	if frame == null:
		return
	_click_highlight_frame = frame
	var tw := create_tween()
	_click_highlight_tween = tw
	_append_converge_passes(tw, frame, _click_button, 1, 0.68, 0.36)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _click_highlight_frame == frame:
			_click_highlight_frame = null
		if _final_click_started and _final_click_count == 0 and not _final_singularity_started:
			_start_click_final_highlight()
	)


func _start_research_highlight(target: Control) -> void:
	if target == null or not target.visible:
		return
	_stop_research_highlight()
	if is_inside_tree():
		await get_tree().process_frame
	if target == null or not is_instance_valid(target) or not target.visible:
		return
	var frame := _spawn_attention_frame(target)
	if frame == null:
		return
	_research_highlight_frame = frame
	var tw := create_tween()
	_research_highlight_tween = tw
	_append_converge_passes(tw, frame, target, 1, 0.68, 0.36)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _research_highlight_frame == frame:
			_research_highlight_frame = null
		if _black_hole_completed and _cutscene_phase == 0 and is_instance_valid(target) and target.visible:
			_start_research_highlight(target)
	)


func _stop_research_highlight() -> void:
	if _research_highlight_tween != null and _research_highlight_tween.is_running():
		_research_highlight_tween.kill()
	_research_highlight_tween = null
	if _research_highlight_frame != null and is_instance_valid(_research_highlight_frame):
		_research_highlight_frame.queue_free()
	_research_highlight_frame = null


func _start_dialogue_line(text: String) -> void:
	_dialogue_active = true
	_dialogue_line_elapsed = 0.0
	_dialogue_full_text = text
	_dialogue_full_length = text.length()
	_dialogue_last_vis_chars = 0
	_dialogue_char_times.resize(_dialogue_full_length)
	var acc := 0.0
	for i in range(_dialogue_full_length):
		_dialogue_char_times[i] = acc
		var ch := text[i]
		acc += DIALOGUE_CHAR_INTERVAL
		if i < _dialogue_full_length - 1:
			var next_ch := text[i + 1]
			if ch in ["。", ".", "？", "！", "?", "!"] and next_ch != ch:
				acc += 0.38
			elif ch in ["：", ":", "」", "』", "）", ")", "]"]:
				acc += 0.16
			elif ch in ["、", ","]:
				acc += 0.06
			elif ch in ["…", "―", "—"]:
				acc += 0.08
	_dialogue_type_duration = acc
	var buffer_duration := maxf(1.2, 0.75 + float(_dialogue_full_length) * 0.035)
	_dialogue_line_duration = _dialogue_type_duration + buffer_duration
	_dialogue_body_label = _append_flavor(text, true)
	if _dialogue_timer_bar != null:
		_dialogue_timer_bar.visible = true
		_dialogue_timer_bar.value = 0.0
	if text == "[RESEARCH UNLOCKED] ネゲントロピー圧縮炉" or text == "[RESEARCH UNLOCKED] Negentropy Compressor":
		_negentropy_research_unlocked = true
		_refresh_ui()
		var res_scroll := _research_list.get_parent() as ScrollContainer
		if res_scroll != null:
			res_scroll.scroll_vertical = 0
		var comp_node: ShopItem = _research_nodes.get("negentropy_compressor", null) as ShopItem
		if comp_node != null:
			_start_research_highlight(comp_node)


func _update_dialogue_sequence(delta: float) -> void:
	if _dialogue_pending:
		_dialogue_pending_elapsed += delta
		if _dialogue_pending_elapsed >= DIALOGUE_PRE_DELAY:
			_dialogue_pending = false
			if not _dialogue_queue.is_empty():
				var first_line: String = _dialogue_queue.pop_front()
				_start_dialogue_line(first_line)
		return
	if not _dialogue_active:
		return
	_dialogue_line_elapsed += delta
	if _dialogue_body_label != null and is_instance_valid(_dialogue_body_label):
		if _dialogue_type_duration > 0.001 and _dialogue_line_elapsed < _dialogue_type_duration:
			var vis := _dialogue_last_vis_chars
			while vis < _dialogue_full_length and _dialogue_line_elapsed >= _dialogue_char_times[vis]:
				vis += 1
			_dialogue_body_label.visible_characters = vis
			if vis > _dialogue_last_vis_chars:
				_dialogue_last_vis_chars = vis
				_play_dialogue_type_sfx(vis - 1)
		else:
			_dialogue_body_label.visible_characters = -1
			if _dialogue_last_vis_chars < _dialogue_full_length:
				_dialogue_last_vis_chars = _dialogue_full_length
				_play_dialogue_type_sfx(_dialogue_full_length - 1)
	var progress := clampf(_dialogue_line_elapsed / maxf(_dialogue_line_duration, 0.01), 0.0, 1.0)
	if _dialogue_timer_bar != null:
		_dialogue_timer_bar.value = progress
	if _dialogue_line_elapsed >= _dialogue_line_duration:
		if _dialogue_body_label != null and is_instance_valid(_dialogue_body_label):
			_dialogue_body_label.visible_characters = -1
		_dialogue_body_label = null
		if not _dialogue_queue.is_empty():
			var next_line: String = _dialogue_queue.pop_front()
			_start_dialogue_line(next_line)
		else:
			_dialogue_active = false
			var skip_sep := _dialogue_on_finished == Callable(self, "_append_final_safety_button_to_log") or _dialogue_on_finished == Callable(self, "_schedule_pitch_drop_exit_button") or _dialogue_on_finished == Callable(self, "_schedule_supernova_warp_button") or _dialogue_on_finished == Callable(self, "_on_phase2_part1_dialogue_finished")
			if not skip_sep:
				_append_flavor_separator()
			if _dialogue_timer_bar != null:
				_dialogue_timer_bar.visible = false
				_dialogue_timer_bar.value = 0.0
			if _dialogue_on_finished.is_valid():
				var cb := _dialogue_on_finished
				_dialogue_on_finished = Callable()
				cb.call()


func _setup_audio_buses() -> void:
	for bus_name in [&"BGM", &"SFX", &"Cinematic"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _apply_bus_volume(bus_name: StringName, percent: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(percent, 0.0, 100.0)
	if clamped <= 0.01:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped / 100.0))


func _setup_space_bgm() -> void:
	if Engine.has_meta("persistent_bgm_player"):
		var adopted := Engine.get_meta("persistent_bgm_player") as AudioStreamPlayer
		Engine.remove_meta("persistent_bgm_player")
		var adopted_id := str(Engine.get_meta("persistent_bgm_id", ""))
		Engine.remove_meta("persistent_bgm_id")
		if adopted != null and is_instance_valid(adopted):
			var p := adopted.get_parent()
			if p != null:
				p.remove_child(adopted)
			_bgm_player = adopted
			_bgm_stream = adopted.stream
			_current_bgm_id = adopted_id
			add_child(_bgm_player)
	if _bgm_player == null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.bus = &"BGM"
		_bgm_player.volume_db = -80.0
		_bgm_stream = _load_phase_bgm_stream("pitch_drop")
		if _bgm_stream != null:
			_bgm_player.stream = _bgm_stream
		add_child(_bgm_player)
	_warp_sfx_stream = load("res://assets/audio/sfx/warp_sound.mp3") as AudioStream
	if _warp_sfx_stream != null:
		_warp_sfx_player = AudioStreamPlayer.new()
		_warp_sfx_player.bus = &"Cinematic"
		_warp_sfx_player.stream = _warp_sfx_stream
		_warp_sfx_player.volume_db = -80.0
		add_child(_warp_sfx_player)
	_warp_brownnoise_stream = load("res://assets/audio/bgm/brownnoise.mp3") as AudioStream
	if _warp_brownnoise_stream != null:
		if _warp_brownnoise_stream is AudioStreamMP3:
			(_warp_brownnoise_stream as AudioStreamMP3).loop = true
		_warp_brownnoise_player = AudioStreamPlayer.new()
		_warp_brownnoise_player.bus = &"Cinematic"
		_warp_brownnoise_player.stream = _warp_brownnoise_stream
		_warp_brownnoise_player.volume_db = -80.0
		add_child(_warp_brownnoise_player)


func _play_phase_bgm(phase_id: String, fade_time: float = 1.8) -> void:
	if _bgm_player == null:
		return
	if _current_bgm_id == phase_id and _bgm_player.playing:
		if _bgm_player.volume_db < -6.5:
			_set_bgm_muted(false, 0.3)
		return
	var stream := _load_phase_bgm_stream(phase_id)
	if stream == null:
		return
	_current_bgm_id = phase_id
	_bgm_stream = stream
	_bgm_player.stream = stream
	_bgm_player.volume_db = -80.0
	_bgm_player.play()
	_set_bgm_muted(false, fade_time)


func _crossfade_to_phase_bgm(phase_id: String, fade_out_time: float = 4.0, fade_in_time: float = 4.2) -> void:
	var stream := _load_phase_bgm_stream(phase_id)
	if stream == null:
		return
	if _bgm_fade_tween != null and _bgm_fade_tween.is_running():
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null
	if _bgm_player != null and is_instance_valid(_bgm_player):
		var old_player := _bgm_player
		var start_lin := db_to_linear(old_player.volume_db - (-6.0))
		var out_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		out_tw.tween_method(func(g: float) -> void:
			if is_instance_valid(old_player):
				old_player.volume_db = -6.0 + linear_to_db(maxf(g, 0.0001))
		, start_lin, 0.0, fade_out_time)
		out_tw.tween_callback(func() -> void:
			if is_instance_valid(old_player):
				old_player.stop()
				old_player.queue_free()
		)
	_current_bgm_id = phase_id
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"BGM"
	_bgm_player.volume_db = -80.0
	_bgm_stream = stream
	_bgm_player.stream = stream
	add_child(_bgm_player)
	_bgm_player.play()
	_set_bgm_muted(false, fade_in_time)


func _load_phase_bgm_stream(phase_id: String) -> AudioStream:
	const PHASE_BGM_PATHS := {
		"pitch_drop": "res://assets/audio/bgm/phase_1.mp3",
		"supernova": "res://assets/audio/bgm/phase_2.mp3",
		"black_hole": "res://assets/audio/bgm/phase_3.mp3",
		"final_singularity": "res://assets/audio/bgm/phase_4.mp3",
	}
	var path: String = PHASE_BGM_PATHS.get(phase_id, "")
	if path.is_empty():
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	return stream


func _set_bgm_muted(muted: bool, fade_time: float = 2.5) -> void:
	if _bgm_player == null:
		return
	if _bgm_fade_tween != null and _bgm_fade_tween.is_running():
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null
	var target_db := -80.0 if muted else -6.0
	if not muted and not _bgm_player.playing and _bgm_player.stream != null:
		_bgm_player.play()
	if fade_time <= 0.01:
		_bgm_player.volume_db = target_db
		if muted:
			_bgm_player.stop()
		return
	var start_lin := clampf(db_to_linear(_bgm_player.volume_db - (-6.0)), 0.0, 1.0)
	var end_lin := 0.0 if muted else 1.0
	var player_ref := _bgm_player
	_bgm_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bgm_fade_tween.tween_method(func(g: float) -> void:
		if is_instance_valid(player_ref):
			player_ref.volume_db = -6.0 + linear_to_db(maxf(g, 0.0001))
	, start_lin, end_lin, fade_time)
	if muted:
		_bgm_fade_tween.tween_callback(func() -> void:
			if is_instance_valid(player_ref):
				player_ref.stop()
		)


func _generate_space_bgm_loop() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 56.0
	var sample_count := int(sample_rate * duration)
	var fade_samples := int(sample_rate * 4.0)
	var total_samples := sample_count + fade_samples
	var raw := PackedFloat32Array()
	raw.resize(total_samples)

	# Asymmetrical chord durations (15s, 11s, 17s, 13s = 56s) with long organic crossfades
	var chord_starts: Array[float] = [0.0, 15.0, 26.0, 43.0, 56.0]
	var chord_xfade_durs: Array[float] = [5.0, 4.2, 6.0, 4.8]
	var chords: Array[Array] = [
		[73.42, 110.00, 164.81, 185.00, 220.00], # Dmaj9
		[61.74, 92.50, 146.83, 164.81, 220.00],  # Bm11
		[49.00, 73.42, 123.47, 185.00, 220.00],  # Gmaj9
		[55.00, 82.41, 123.47, 146.83, 185.00],  # A6sus4
	]

	# Sparse, long-sustaining harmonic intervals & blooming chordal notes: [time_sec, freq, amp, decay]
	var notes: Array[Array] = [
		[2.2, 293.66, 0.17, 0.38],   # D4
		[3.1, 440.00, 0.19, 0.34],   # A4 (warm fifth)
		[4.4, 369.99, 0.14, 0.42],   # F#4 (completes Dmaj)
		# ~8s drifting space
		[12.4, 329.63, 0.16, 0.36],  # E4 (add9 resonance)
		[16.8, 246.94, 0.16, 0.38],  # B3
		[17.9, 293.66, 0.18, 0.34],  # D4
		[19.1, 440.00, 0.14, 0.40],  # A4 (Bm7 bloom)
		# ~9s deep floating stillness
		[28.5, 196.00, 0.16, 0.36],  # G3
		[29.8, 369.99, 0.18, 0.32],  # F#4 (Gmaj7 shimmer)
		[31.4, 440.00, 0.13, 0.40],  # A4 (9th)
		# ~11s quiet drift
		[42.6, 220.00, 0.15, 0.38],  # A3
		[43.8, 329.63, 0.17, 0.35],  # E4
		[45.4, 293.66, 0.13, 0.44],  # D4 (Asus4 suspension)
	]

	var pad_phases_a := PackedFloat32Array()
	var pad_phases_b := PackedFloat32Array()
	pad_phases_a.resize(5)
	pad_phases_b.resize(5)
	pad_phases_a.fill(0.0)
	pad_phases_b.fill(0.0)
	var dt := 1.0 / float(sample_rate)

	for i in range(total_samples):
		var t := float(i) * dt
		var loop_t := fmod(t, duration)
		var c0 := 0
		for ci in range(4):
			if loop_t >= chord_starts[ci] and loop_t < chord_starts[ci + 1]:
				c0 = ci
				break
		var c1 := (c0 + 1) % 4
		var seg_end := chord_starts[c0 + 1]
		var xf_dur := chord_xfade_durs[c0]
		var xfade := smoothstep(seg_end - xf_dur, seg_end, loop_t)

		var pad_sum := 0.0
		var chord0: Array = chords[c0]
		var chord1: Array = chords[c1]
		for v in range(5):
			var freq: float = lerpf(float(chord0[v]), float(chord1[v]), xfade)
			pad_phases_a[v] = fmod(pad_phases_a[v] + TAU * freq * dt, TAU)
			pad_phases_b[v] = fmod(pad_phases_b[v] + TAU * (freq * 1.0022) * dt, TAU)
			var voice_a := sin(pad_phases_a[v]) + 0.14 * sin(pad_phases_a[v] * 2.0) + 0.03 * sin(pad_phases_a[v] * 3.0)
			var voice_b := sin(pad_phases_b[v]) + 0.14 * sin(pad_phases_b[v] * 2.0)
			var weight := 0.28 if v == 0 else (0.18 if v == 1 else 0.12)
			pad_sum += (voice_a + voice_b) * 0.5 * weight

		# Non-periodic organic ebb & flow (recedes into near-stillness, then blooms warmly)
		var wave1 := sin(TAU * t / duration)
		var wave2 := sin(TAU * 2.0 * t / duration + 1.15) * 0.55
		var wave3 := cos(TAU * 3.0 * t / duration + 0.45) * 0.35
		var swell := clampf(0.62 + 0.24 * (wave1 + wave2 + wave3), 0.28, 1.05)
		raw[i] = pad_sum * swell

	# Layer long-sustaining, overlapping felt/pad bell notes
	for note in notes:
		var start_t: float = float(note[0])
		var freq: float = float(note[1])
		var amp: float = float(note[2])
		var decay: float = float(note[3])
		var start_idx := int(start_t * float(sample_rate))
		var note_len := int(11.0 * float(sample_rate))
		for k in range(note_len):
			var idx := start_idx + k
			if idx >= total_samples:
				break
			var nt := float(k) * dt
			var attack := smoothstep(0.0, 0.14, nt)
			var tail := 1.0 - smoothstep(8.5, 11.0, nt)
			var env := exp(-nt * decay) * attack * tail
			var tone := sin(TAU * freq * nt) + 0.18 * sin(TAU * freq * 2.0 * nt) * exp(-nt * 0.85)
			raw[idx] += tone * env * amp

	# Seamless crossfade tail into head
	for i in range(fade_samples):
		var u := float(i) / float(fade_samples)
		var w := smoothstep(0.0, 1.0, u)
		raw[i] = lerpf(raw[sample_count + i], raw[i], w)

	var peak := 0.001
	for i in range(sample_count):
		peak = maxf(peak, absf(raw[i]))
	var norm := 0.72 / peak

	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var s := clampf(raw[i] * norm, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(s * 32767.0)))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = data
	return wav


func _setup_ambient_brown_noise() -> void:
	_ambient_brown_player = AudioStreamPlayer.new()
	_ambient_brown_player.bus = &"Cinematic"
	_ambient_brown_player.volume_db = -1.0
	_ambient_brown_stream = _generate_brown_noise_loop()
	_ambient_brown_player.stream = _ambient_brown_stream
	add_child(_ambient_brown_player)
	_ambient_brown_player.play()


func _generate_brown_noise_loop() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 12.0
	var sample_count := int(sample_rate * duration)
	var fade_samples := int(sample_rate * 0.8)
	var raw := PackedFloat32Array()
	raw.resize(sample_count + fade_samples)

	var rng := RandomNumberGenerator.new()
	rng.seed = 778899
	var brown := 0.0
	var lp1 := 0.0
	var lp2 := 0.0
	var lp3 := 0.0
	var lp4 := 0.0
	var hp := 0.0
	var lp_alpha := 0.052 # ~190 Hz cutoff per pole (4-pole -24 dB/oct cuts >=250 Hz)
	var hp_alpha := 0.011 # ~38 Hz high-pass removes slow sub-25Hz random-walk lumps ("ボボボボ")

	# Warm up filters so start has no transient
	for _w in range(4000):
		var wn := rng.randf_range(-1.0, 1.0)
		brown = clampf(brown * 0.992 + wn * 0.04, -1.0, 1.0)
		lp1 = lerpf(lp1, brown, lp_alpha)
		lp2 = lerpf(lp2, lp1, lp_alpha)
		lp3 = lerpf(lp3, lp2, lp_alpha)
		lp4 = lerpf(lp4, lp3, lp_alpha)
		hp = lerpf(hp, lp4, hp_alpha)

	for i in range(sample_count + fade_samples):
		var wn := rng.randf_range(-1.0, 1.0)
		brown = clampf(brown * 0.992 + wn * 0.04, -1.0, 1.0)
		lp1 = lerpf(lp1, brown, lp_alpha)
		lp2 = lerpf(lp2, lp1, lp_alpha)
		lp3 = lerpf(lp3, lp2, lp_alpha)
		lp4 = lerpf(lp4, lp3, lp_alpha)
		hp = lerpf(hp, lp4, hp_alpha)

		# Smooth steady cabin hum (58 Hz + 116 Hz octave, exact loop-periodic, no beating)
		var t := float(i) / float(sample_rate)
		var hum := sin(TAU * 58.0 * t) * 0.040 + sin(TAU * 116.0 * t) * 0.018
		raw[i] = (lp4 - hp) * 2.5 + hum

	# Crossfade tail into head for a seamless loop
	for i in range(fade_samples):
		var t := float(i) / float(fade_samples)
		var w := smoothstep(0.0, 1.0, t)
		raw[i] = lerpf(raw[sample_count + i], raw[i], w)

	var sq_sum := 0.0
	var peak := 0.001
	for i in range(sample_count):
		sq_sum += raw[i] * raw[i]
		peak = maxf(peak, absf(raw[i]))
	var rms := maxf(0.0005, sqrt(sq_sum / float(sample_count)))
	var norm := minf(0.32 / rms, 0.88 / peak)

	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var s := clampf(raw[i] * norm, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(s * 32767.0)))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = data
	return wav


func _setup_purchase_audio() -> void:
	_facility_buy_player = AudioStreamPlayer.new()
	_facility_buy_player.bus = &"SFX"
	_facility_buy_player.volume_db = -11.0
	_facility_buy_player.stream = _generate_facility_buy_sfx()
	add_child(_facility_buy_player)

	_flavor_alert_player = AudioStreamPlayer.new()
	_flavor_alert_player.bus = &"SFX"
	_flavor_alert_player.volume_db = -8.0
	_flavor_alert_player.stream = _generate_flavor_alert_sfx()
	add_child(_flavor_alert_player)


func _generate_flavor_alert_sfx() -> AudioStreamWAV:
	var sample_rate := 44100
	var duration := 0.26
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	var phase := 0.0
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var attack := smoothstep(0.0, 0.012, t)
		var tail := 1.0 - smoothstep(0.18, duration, t)
		var env := exp(-t * 11.5) * attack * tail
		var f := lerpf(465.0, 435.0, minf(1.0, t / 0.025))
		phase += TAU * f / float(sample_rate)
		var tone := (sin(phase) * 0.68 + sin(phase * 2.0) * 0.18 + sin(phase * 3.0) * 0.06) * env
		var sample := clampf(tone, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(sample * 32767.0)))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _play_flavor_alert_sfx() -> void:
	if _flavor_alert_player != null:
		_flavor_alert_player.play()


func _generate_facility_buy_sfx() -> AudioStreamWAV:
	var sample_rate := 44100
	var duration := 0.095
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var attack := minf(1.0, t / 0.002)
		var freq := 520.0 if t < 0.028 else 780.0
		var env := exp(-t * 28.0)
		var click := exp(-t * 260.0) * 0.28 * sin(TAU * 1150.0 * t)
		var tone := (sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 2.0 * t) * 0.14) * env
		var sample := clampf((tone + click) * attack, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(sample * 32767.0)))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _play_facility_buy_sfx() -> void:
	if _facility_buy_player != null:
		_facility_buy_player.play()


func _setup_dialogue_type_audio() -> void:
	_dialogue_type_player = AudioStreamPlayer.new()
	_dialogue_type_player.bus = &"SFX"
	_dialogue_type_player.volume_db = -10.0
	_dialogue_type_stream = _generate_dialogue_type_sfx()
	_dialogue_type_player.stream = _dialogue_type_stream
	add_child(_dialogue_type_player)


func _generate_dialogue_type_sfx() -> AudioStreamWAV:
	var sample_rate := 44100
	var duration := 0.024
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var env := exp(-t * 230.0)
		var attack := minf(1.0, t / 0.0012)
		var freq := lerpf(820.0, 620.0, t / duration)
		var tone := sin(TAU * freq * t) * 0.65 + sin(TAU * (freq * 1.5) * t) * 0.22
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 680.0) * 0.22
		var sample := clampf((tone * env + click) * attack, -1.0, 1.0)
		var pcm := int(round(sample * 32767.0))
		data.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _play_dialogue_type_sfx(char_idx: int, db_offset: float = 0.0) -> void:
	if _dialogue_type_player == null:
		return
	if char_idx >= 0 and char_idx < _dialogue_full_text.length():
		var ch := _dialogue_full_text.substr(char_idx, 1)
		if ch == " " or ch == "　" or ch == "\n":
			return
	_dialogue_type_player.volume_db = -10.0 + db_offset
	_dialogue_type_player.pitch_scale = randf_range(0.95, 1.06)
	_dialogue_type_player.play()


func _create_prompt_label() -> Label:
	var prompt := Label.new()
	prompt.text = "> "
	prompt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	prompt.add_theme_font_override("font", BOLD_FONT)
	prompt.add_theme_font_size_override("font_size", 19)
	prompt.add_theme_color_override("font_color", Color(0.56, 0.62, 0.70, 1.0))
	return prompt


func _ensure_flavor_cursor() -> void:
	if _flavor_list == null:
		return
	if _flavor_cursor_row == null or not is_instance_valid(_flavor_cursor_row):
		_flavor_cursor_row = HBoxContainer.new()
		_flavor_cursor_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_flavor_cursor_row.add_theme_constant_override("separation", 0)

		var prompt := _create_prompt_label()

		_flavor_cursor_label = Label.new()
		_flavor_cursor_label.text = "_"
		_flavor_cursor_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_flavor_cursor_label.add_theme_font_override("font", BOLD_FONT)
		_flavor_cursor_label.add_theme_font_size_override("font_size", 19)
		_flavor_cursor_label.add_theme_color_override("font_color", Color(0.756863, 0.788235, 0.831373, 1.0))

		_flavor_cursor_row.add_child(prompt)
		_flavor_cursor_row.add_child(_flavor_cursor_label)
		_flavor_list.add_child(_flavor_cursor_row)
	else:
		_flavor_list.move_child(_flavor_cursor_row, -1)


func _clear_flavor_log() -> void:
	_dialogue_body_label = null
	_saved_log_entries.clear()
	_pending_action_button = ""
	if _flavor_list == null:
		return
	for child in _flavor_list.get_children():
		if child != _flavor_cursor_row:
			child.queue_free()
	_ensure_flavor_cursor()
	if _flavor_cursor_row != null:
		_flavor_cursor_row.visible = true
	if _flavor_new_log_btn != null:
		_flavor_new_log_btn.visible = false


func _on_flavor_new_log_pressed() -> void:
	_scroll_flavor_to_bottom()
	_update_flavor_new_log_btn_visibility.call_deferred()


func _on_flavor_scroll_changed(_val: float) -> void:
	_update_flavor_new_log_btn_visibility()


func _on_flavor_vbar_changed() -> void:
	if _pending_auto_scroll:
		_scroll_flavor_to_bottom()
	_update_flavor_new_log_btn_visibility.call_deferred()


func _get_active_log_action_button() -> Button:
	for btn in [_exit_door_button, _warp_prepare_button, _safety_release_button]:
		if btn != null and is_instance_valid(btn) and btn.visible and not btn.disabled:
			return btn
	return null


func _is_log_action_button_visible_in_scroll() -> bool:
	var btn := _get_active_log_action_button()
	if btn == null or _flavor_scroll == null:
		return true
	var scroll_rect := _flavor_scroll.get_global_rect()
	var btn_rect := btn.get_global_rect()
	return btn_rect.position.y >= scroll_rect.position.y - 2.0 and btn_rect.end.y <= scroll_rect.end.y + 2.0


func _update_flavor_new_log_btn_visibility() -> void:
	if _flavor_new_log_btn == null:
		return
	if _get_active_log_action_button() != null and not _is_log_action_button_visible_in_scroll():
		_flavor_new_log_btn.visible = true
	elif _is_flavor_at_bottom():
		_flavor_new_log_btn.visible = false


func _is_flavor_at_bottom() -> bool:
	if _pending_auto_scroll:
		return true
	if _flavor_scroll == null:
		return true
	var vbar := _flavor_scroll.get_v_scroll_bar()
	if vbar == null:
		return true
	return (vbar.value + vbar.page) >= (vbar.max_value - 16.0)


func _scroll_flavor_to_bottom() -> void:
	if _flavor_scroll != null:
		var vbar := _flavor_scroll.get_v_scroll_bar()
		if vbar != null:
			_flavor_scroll.scroll_vertical = int(vbar.max_value)


func _scroll_facility_to_bottom_after_frame(fac_scroll: ScrollContainer) -> void:
	if fac_scroll == null or not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(fac_scroll):
		var fvbar := fac_scroll.get_v_scroll_bar()
		if fvbar != null:
			fac_scroll.scroll_vertical = int(fvbar.max_value)


func _scroll_flavor_to_bottom_after_frame(token: int = -1) -> void:
	_scroll_flavor_to_bottom()
	if is_inside_tree():
		for _f in range(4):
			await get_tree().process_frame
			_scroll_flavor_to_bottom()
	if token == -1 or _auto_scroll_token == token:
		_pending_auto_scroll = false
	_update_flavor_new_log_btn_visibility()


func _append_flavor_separator(record_log: bool = true) -> void:
	if _flavor_list == null:
		return
	if record_log and not _is_loading_state:
		_saved_log_entries.append({"type": "sep"})
	var should_scroll := _is_flavor_at_bottom()
	var wrapper := Control.new()
	wrapper.clip_contents = true
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.custom_minimum_size = Vector2(0.0, 0.0)
	wrapper.modulate.a = 0.0

	var sep := Label.new()
	sep.text = "----------------------------------------------------------------"
	sep.clip_text = true
	sep.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sep.add_theme_font_override("font", BOLD_FONT)
	sep.add_theme_font_size_override("font_size", 19)
	sep.add_theme_color_override("font_color", Color(0.38, 0.43, 0.50, 1.0))
	wrapper.add_child(sep)

	_flavor_list.add_child(wrapper)
	_ensure_flavor_cursor()

	var target_h: float = maxf(20.0, sep.get_combined_minimum_size().y)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(wrapper, "custom_minimum_size:y", target_h, 0.22)
	tw.tween_property(wrapper, "modulate:a", 1.0, 0.22)
	if should_scroll:
		tw.tween_method(func(_v: float) -> void: _scroll_flavor_to_bottom(), 0.0, 1.0, 0.22)
		tw.chain().tween_callback(_scroll_flavor_to_bottom)


func _format_flavor_bbcode(raw_text: String) -> String:
	var escaped := raw_text.replace("[", "[lb]")
	return escaped.replace("i", "[font=res://resources/wide_i_font.tres]i[/font]")


func _append_flavor(text: String, typewriter: bool = false, record_log: bool = true) -> RichTextLabel:
	if _flavor_list == null or text.is_empty():
		return null
	if record_log and not _is_loading_state:
		_saved_log_entries.append({"type": "text", "text": text})
	var should_scroll := _is_flavor_at_bottom()
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)

	var prompt := _create_prompt_label()

	var formatted_bbcode := _format_flavor_bbcode(text)
	var make_flavor_rtl := func(fit_h: bool) -> RichTextLabel:
		var rtl := RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = fit_h
		rtl.scroll_active = false
		rtl.selection_enabled = false
		rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rtl.text = formatted_bbcode
		rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtl.size_flags_vertical = Control.SIZE_FILL
		rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rtl.add_theme_font_override("normal_font", BOLD_FONT)
		rtl.add_theme_font_size_override("normal_font_size", 19)
		rtl.add_theme_constant_override("line_separation", -2)
		rtl.add_theme_color_override("default_color", Color(0.756863, 0.788235, 0.831373, 1.0))
		return rtl

	var body: RichTextLabel
	if typewriter:
		var sizer: RichTextLabel = make_flavor_rtl.call(true)
		sizer.modulate.a = 0.0
		body = make_flavor_rtl.call(false)
		body.visible_characters = 0

		var body_stack := PanelContainer.new()
		body_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body_stack.add_theme_stylebox_override("panel", _empty_style if _empty_style != null else StyleBoxEmpty.new())
		body_stack.add_child(sizer)
		body_stack.add_child(body)
		row.add_child(prompt)
		row.add_child(body_stack)
	else:
		body = make_flavor_rtl.call(true)
		row.add_child(prompt)
		row.add_child(body)
	var scroll_token := -1
	if should_scroll:
		_pending_auto_scroll = true
		_auto_scroll_token += 1
		scroll_token = _auto_scroll_token
	_flavor_list.add_child(row)
	_ensure_flavor_cursor()
	if should_scroll:
		_scroll_flavor_to_bottom_after_frame(scroll_token)
	elif _flavor_new_log_btn != null:
		_flavor_new_log_btn.visible = true
	return body


func _get_min_infty_tail_segments() -> int:
	var start_x := _remaining_value_label.global_position.x if _remaining_value_label != null else 0.0
	var vp_w := get_viewport_rect().size.x if is_inside_tree() else 1920.0
	var screen_rem_w := maxf(vp_w - start_x, 960.0)
	var seg_count := 12
	while seg_count < 32:
		var tail_preview := "NaN"
		for _s in range(seg_count - 1):
			tail_preview += ":NaN"
		var full_preview := "NaN Years NaN days " + tail_preview
		if BOLD_FONT.get_string_size(full_preview, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x >= screen_rem_w + 420.0:
			break
		seg_count += 1
	return maxi(seg_count, 16)


func _build_default_infty_text(seg_count: int) -> String:
	var tail := PackedStringArray()
	for _i in range(maxi(seg_count, 16)):
		tail.append("Infty")
	return "Infty [font_size=31][color=#7d8590]Years[/color][/font_size] Infty [font_size=31][color=#7d8590]days[/color][/font_size] %s" % ":".join(tail)


func _update_infty_flicker(delta: float) -> void:
	if _infty_overflow_label == null or not _infty_overflow_label.visible or _remaining_value_label == null:
		return
	_infty_flicker_timer += delta
	if _infty_flicker_timer < _infty_flicker_next:
		return
	_infty_flicker_timer = 0.0
	_infty_flicker_next = randf_range(0.07, 0.18)

	var pick_tok := func() -> String:
		if randf() < 0.84:
			return "Infty"
		var w := INFTY_GLITCH_WORDS[randi() % INFTY_GLITCH_WORDS.size()]
		var roll := randf()
		if roll < 0.35:
			return "[color=#ff7b4a]%s[/color]" % w
		elif roll < 0.65:
			return "[color=#4de8a8]%s[/color]" % w
		return "[color=#8b949e]%s[/color]" % w

	var y_tok: String = pick_tok.call()
	var d_tok: String = pick_tok.call()
	var tail_toks: PackedStringArray = PackedStringArray()
	var count := maxi(_infty_flicker_seg_count, _get_min_infty_tail_segments())
	for _i in range(count):
		tail_toks.append(pick_tok.call())
	_infty_overflow_label.text = "%s [font_size=31][color=#7d8590]Years[/color][/font_size] %s [font_size=31][color=#7d8590]days[/color][/font_size] %s" % [
		y_tok,
		d_tok,
		":".join(tail_toks),
	]
	var base_pos := _remaining_value_label.global_position
	if randf() < 0.18:
		_infty_overflow_label.global_position = base_pos + Vector2(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5))
	else:
		_infty_overflow_label.global_position = base_pos


func _update_remaining_time_labels(seconds: float) -> void:
	if _assignment_typing:
		if _infty_overflow_label != null and _infty_overflow_label.visible and _remaining_value_label != null:
			_infty_overflow_label.global_position = _remaining_value_label.global_position
		return
	if _final_infty_assigned:
		if _infty_overflow_label != null:
			if not _infty_overflow_label.visible or _infty_overflow_label.text.is_empty():
				_infty_overflow_label.global_position = _remaining_value_label.global_position
				_infty_overflow_label.text = _final_infty_text
				_infty_overflow_label.visible = true
			if _infty_overflow_label.material is ShaderMaterial:
				(_infty_overflow_label.material as ShaderMaterial).set_shader_parameter("glitch_amount", 1.0)
			_remaining_value_label.text = ""
		else:
			_remaining_value_label.text = _final_infty_text
		return
	if _infty_overflow_label != null:
		_infty_overflow_label.visible = false
		if _infty_overflow_label.material is ShaderMaterial:
			(_infty_overflow_label.material as ShaderMaterial).set_shader_parameter("glitch_amount", 0.0)
	if not _experiment_assigned:
		_remaining_value_label.text = "-- [font_size=31][color=#7d8590]Years[/color][/font_size] -- [font_size=31][color=#7d8590]days[/color][/font_size] --:--:--"
		return
	var parts := _get_remaining_time_parts(seconds)
	_remaining_value_label.text = "%s [font_size=31][color=#7d8590]Years[/color][/font_size] %s [font_size=31][color=#7d8590]days[/color][/font_size] %s" % [
		parts[0],
		parts[1],
		parts[2],
	]


func _get_remaining_time_parts(seconds: float) -> Array[String]:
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
		return [
			"%.5fe%d" % [mantissa, exponent],
			"%03d" % rand_days,
			"%02d:%02d:%02d" % [rand_hours, rand_mins, rand_secs],
		]

	var total_sec := int(sec_ceiled)
	@warning_ignore("integer_division")
	var years := total_sec / 31536000
	var rem := total_sec % 31536000
	@warning_ignore("integer_division")
	var days := rem / 86400
	rem = rem % 86400
	@warning_ignore("integer_division")
	var hours := rem / 3600
	rem = rem % 3600
	@warning_ignore("integer_division")
	var mins := rem / 60
	var secs := rem % 60
	return [_format_double(float(years)), "%03d" % days, "%02d:%02d:%02d" % [hours, mins, secs]]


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
	return [_left_panel, _right_panel, _top_chrome_panel, _h_sep_top, _bottom_chrome_panel]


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
	if _flavor_box != null:
		_fade_bg_nodes.append(_flavor_box)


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
		if _dialogue_timer_bar != null:
			if should_clear_btn:
				_dialogue_timer_bar.add_theme_stylebox_override("background", _empty_style)
			else:
				_dialogue_timer_bar.remove_theme_stylebox_override("background")

	_sync_lcd_vignette_param()


func _run_orange_wipe(wipe_rect: ColorRect, area_pos: Vector2, area_size: Vector2, is_top: bool, on_swap: Callable, on_done: Callable = Callable(), pre_delay: float = 0.0) -> void:
	if wipe_rect == null:
		if on_swap.is_valid():
			on_swap.call()
		if on_done.is_valid():
			on_done.call()
		return
	var w := maxf(area_size.x, 1.0)
	var h := maxf(area_size.y, 1.0)
	if is_top:
		if _top_wipe_tween != null and _top_wipe_tween.is_running():
			_top_wipe_tween.kill()
	else:
		if _time_wipe_tween != null and _time_wipe_tween.is_running():
			_time_wipe_tween.kill()
	wipe_rect.visible = pre_delay <= 0.0
	wipe_rect.position = area_pos
	wipe_rect.size = Vector2(0.0, h)
	var tw := create_tween()
	if is_top:
		_top_wipe_tween = tw
	else:
		_time_wipe_tween = tw
	if pre_delay > 0.0:
		tw.tween_interval(pre_delay)
		tw.tween_callback(func() -> void:
			wipe_rect.visible = true
		)
	tw.tween_property(wipe_rect, "size:x", w, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if on_swap.is_valid():
			on_swap.call()
	)
	tw.tween_interval(0.32)
	tw.tween_property(wipe_rect, "position:x", area_pos.x + w, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(wipe_rect, "size:x", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		wipe_rect.visible = false
		if on_done.is_valid():
			on_done.call()
	)


func _reveal_top_goal_only(goal_text: String, on_done: Callable = Callable()) -> void:
	_reveal_experiment_assignment(goal_text, false, true, on_done)


func _reveal_experiment_assignment(goal_text: String, final_infty_mode: bool = false, top_only: bool = false, on_done: Callable = Callable()) -> void:
	if _assign_type_tween != null and _assign_type_tween.is_running():
		_assign_type_tween.kill()
	_assign_type_tween = null
	_stop_top_highlight()
	_assignment_typing = true

	if _goal_label != null and is_inside_tree():
		var frame := _spawn_attention_frame(_goal_label)
		if frame != null:
			_top_highlight_frame = frame
			var h_tw := create_tween()
			_top_highlight_tween = h_tw
			_append_converge_passes(h_tw, frame, _goal_label, 1, 0.68, 0.36)
			h_tw.tween_callback(func() -> void:
				if is_instance_valid(frame):
					frame.queue_free()
				if _top_highlight_frame == frame:
					_top_highlight_frame = null
			)
			h_tw.tween_interval(0.25)
			h_tw.tween_callback(func() -> void:
				_start_assignment_typing(goal_text, final_infty_mode, top_only, on_done)
			)
			return
	_start_assignment_typing(goal_text, final_infty_mode, top_only, on_done)


func _stop_top_highlight() -> void:
	if _top_highlight_tween != null and _top_highlight_tween.is_running():
		_top_highlight_tween.kill()
	_top_highlight_tween = null
	if _top_highlight_frame != null and is_instance_valid(_top_highlight_frame):
		_top_highlight_frame.queue_free()
	_top_highlight_frame = null


func _start_assignment_typing(goal_text: String, final_infty_mode: bool = false, top_only: bool = false, on_done: Callable = Callable()) -> void:
	if _assign_type_tween != null and _assign_type_tween.is_running():
		_assign_type_tween.kill()
	_assign_type_tween = null
	_assignment_typing = true

	var goal_prefix := _get_ui_text("goal_prefix", "目標：")
	var goal_body := goal_text.trim_prefix(goal_prefix)
	if goal_body == goal_text:
		goal_body = goal_text.trim_prefix("目標：").trim_prefix("GOAL: ").trim_prefix("TASK: ")
	var current_body := _goal_label.text.trim_prefix(goal_prefix) if _goal_label != null else "ーー"
	if _goal_label != null and current_body == _goal_label.text:
		current_body = _goal_label.text.trim_prefix("目標：").trim_prefix("GOAL: ").trim_prefix("TASK: ")
	if current_body.is_empty():
		current_body = "ーー"
		if _goal_label != null:
			_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	_assign_type_tween = create_tween()
	var erase_step_sec := 0.095 if current_body.length() <= 2 else 0.045
	for rem_len in range(current_body.length() - 1, -1, -1):
		var target_sub := current_body.substr(0, rem_len)
		_assign_type_tween.tween_interval(erase_step_sec)
		_assign_type_tween.tween_callback(func() -> void:
			if _goal_label != null:
				_goal_label.text = goal_prefix + target_sub
			_play_dialogue_type_sfx(-1)
		)
	_assign_type_tween.tween_interval(0.28)
	for i in range(1, goal_body.length() + 1):
		var step_i := i
		_assign_type_tween.tween_interval(0.095)
		_assign_type_tween.tween_callback(func() -> void:
			if _goal_label != null:
				_goal_label.text = goal_prefix + goal_body.substr(0, step_i)
			_play_dialogue_type_sfx(-1)
		)
	if top_only:
		_assign_type_tween.tween_callback(func() -> void:
			_assignment_typing = false
			if on_done.is_valid():
				on_done.call()
		)
		return
	_assign_type_tween.tween_interval(0.55)

	if final_infty_mode:
		var seg_word := "Infty"
		var seg_count := _get_min_infty_tail_segments()

		_assign_type_tween.tween_callback(func() -> void:
			if _infty_overflow_label != null and _remaining_value_label != null:
				_infty_overflow_label.global_position = _remaining_value_label.global_position
				_infty_overflow_label.modulate.a = 1.0
				_infty_overflow_label.text = _remaining_value_label.text
				_infty_overflow_label.visible = true
				_remaining_value_label.text = ""
		)

		var set_infty_text := func(txt: String) -> void:
			if _infty_overflow_label != null:
				_infty_overflow_label.global_position = _remaining_value_label.global_position
				_infty_overflow_label.text = txt
			elif _remaining_value_label != null:
				_remaining_value_label.text = txt

		# Years: "--" -> "Infty" (5 chars)
		for k in range(1, 6):
			var yk := k
			_assign_type_tween.tween_interval(0.085)
			_assign_type_tween.tween_callback(func() -> void:
				var y_disp := seg_word.substr(0, yk) + ("--".substr(yk) if yk < 2 else "")
				set_infty_text.call("%s [font_size=31][color=#7d8590]Years[/color][/font_size] -- [font_size=31][color=#7d8590]days[/color][/font_size] --:--:--" % y_disp)
				_play_dialogue_type_sfx(-1)
			)
		_assign_type_tween.tween_interval(0.22)

		# Days: "--" -> "Infty" (5 chars)
		for k in range(1, 6):
			var dk := k
			_assign_type_tween.tween_interval(0.085)
			_assign_type_tween.tween_callback(func() -> void:
				var d_disp := seg_word.substr(0, dk) + ("--".substr(dk) if dk < 2 else "")
				set_infty_text.call("Infty [font_size=31][color=#7d8590]Years[/color][/font_size] %s [font_size=31][color=#7d8590]days[/color][/font_size] --:--:--" % d_disp)
				_play_dialogue_type_sfx(-1)
			)
		_assign_type_tween.tween_interval(0.22)

		# Base 3 pairs ("--:--:--" -> "Infty:Infty:Infty") + overflow ":Infty..."
		var edge_seg_count := seg_count
		var extra_fade_segs := 6
		var total_seg_count := edge_seg_count + extra_fade_segs
		var edge_sk := 15 + (edge_seg_count - 3) * 6
		var total_tail_chars := 15 + (total_seg_count - 3) * 6
		var offscreen_chars := maxi(1, total_tail_chars - edge_sk)
		var final_tail_str := "Infty"
		for _s in range(edge_seg_count - 1):
			final_tail_str += ":Infty"
		var full_extra := ""
		for _e in range(edge_seg_count - 3):
			full_extra += ":Infty"
		for step in range(1, total_tail_chars + 1):
			var sk := step
			_assign_type_tween.tween_interval(0.048 if sk > 15 else 0.085)
			_assign_type_tween.tween_callback(func() -> void:
				if sk <= edge_sk:
					var tail_disp := ""
					if sk <= 15:
						@warning_ignore("integer_division")
						var done_pairs := (sk - 1) / 5
						var cur_chars := ((sk - 1) % 5) + 1
						var pair_strs: Array[String] = []
						for p in range(3):
							if p < done_pairs:
								pair_strs.append("Infty")
							elif p == done_pairs:
								pair_strs.append(seg_word.substr(0, cur_chars) + ("--".substr(cur_chars) if cur_chars < 2 else ""))
							else:
								pair_strs.append("--")
						tail_disp = ":".join(pair_strs)
					else:
						var extra_len := sk - 15
						tail_disp = "Infty:Infty:Infty" + full_extra.substr(0, extra_len)
					set_infty_text.call("Infty [font_size=31][color=#7d8590]Years[/color][/font_size] Infty [font_size=31][color=#7d8590]days[/color][/font_size] %s" % tail_disp)
					_play_dialogue_type_sfx(-1, 0.0)
				else:
					var fade_t := clampf(float(sk - edge_sk) / float(offscreen_chars), 0.0, 1.0)
					var db_off := linear_to_db(maxf(1.0 - fade_t, 0.008))
					_play_dialogue_type_sfx(-1, db_off)
			)
		var built_final := "Infty [font_size=31][color=#7d8590]Years[/color][/font_size] Infty [font_size=31][color=#7d8590]days[/color][/font_size] %s" % final_tail_str
		var final_seg_count := seg_count
		_assign_type_tween.tween_callback(func() -> void:
			_assignment_typing = false
			_infty_flicker_seg_count = final_seg_count
			_final_infty_text = built_final
			_final_infty_assigned = true
			_refresh_ui()
		)
		return

	var parts := _get_remaining_time_parts(_remaining_seconds)
	var years_str: String = parts[0]
	var days_str: String = parts[1]
	var hms_str: String = parts[2]
	var y_len := years_str.length()
	var d_len := days_str.length()
	var total_bottom := y_len + d_len + 6
	for step in range(1, total_bottom + 1):
		var step_b := step
		if step_b == y_len + 1 or step_b == y_len + d_len + 1:
			_assign_type_tween.tween_interval(0.22)
		_assign_type_tween.tween_interval(0.085)
		_assign_type_tween.tween_callback(func() -> void:
			var y_k := mini(step_b, y_len)
			var d_k := clampi(step_b - y_len, 0, d_len)
			var h_k := clampi(step_b - y_len - d_len, 0, 6)
			var y_disp := years_str.substr(0, y_k) + ("--".substr(y_k) if y_k < 2 else "")
			var d_disp := days_str.substr(0, d_k) + ("--".substr(d_k) if d_k < 2 else "")
			var h_disp := ""
			var digit_idx := 0
			for j in range(hms_str.length()):
				var ch := hms_str.substr(j, 1)
				if ch == ":":
					h_disp += ":"
				else:
					h_disp += ch if digit_idx < h_k else "-"
					digit_idx += 1
			if _remaining_value_label != null:
				_remaining_value_label.text = "%s [font_size=31][color=#7d8590]Years[/color][/font_size] %s [font_size=31][color=#7d8590]days[/color][/font_size] %s" % [
					y_disp, d_disp, h_disp
				]
			_play_dialogue_type_sfx(-1)
		)
	_assign_type_tween.tween_callback(func() -> void:
		_assignment_typing = false
		_experiment_assigned = true
		_refresh_ui()
	)


func _reset_report_complete_ui() -> void:
	_experiment_ready_to_report = false
	_experiment_reported = false
	_assignment_typing = false
	if _assign_type_tween != null and _assign_type_tween.is_running():
		_assign_type_tween.kill()
	_assign_type_tween = null
	if _time_wipe_tween != null and _time_wipe_tween.is_running():
		_time_wipe_tween.kill()
	_time_wipe_tween = null
	if _time_wipe_rect != null:
		_time_wipe_rect.visible = false
	if _top_wipe_tween != null and _top_wipe_tween.is_running():
		_top_wipe_tween.kill()
	_top_wipe_tween = null
	if _top_wipe_rect != null:
		_top_wipe_rect.visible = false
	_stop_report_highlight()
	_stop_top_highlight()
	if _time_readout_box != null:
		_time_readout_box.visible = true
	if _report_complete_row != null:
		_report_complete_row.visible = false
	if _bottom_completed_label != null:
		_bottom_completed_label.visible = false
	if _bottom_action_row != null:
		_bottom_action_row.visible = false
		_bottom_action_row.modulate.a = 1.0
	if _bottom_action_button != null:
		_bottom_action_button.disabled = false
	_bottom_action_callback = Callable()
	if _goal_label != null:
		_goal_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _experiment_progress != null:
		_experiment_progress.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_experiment_progress.remove_theme_stylebox_override("fill")
	if _remaining_value_label != null:
		_remaining_value_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if _infty_overflow_label != null:
		_infty_overflow_label.visible = false
		_infty_overflow_label.modulate.a = 1.0


func _on_experiment_timer_finished() -> void:
	_experiment_ready_to_report = true
	if _experiment_progress != null:
		var base_fill := _experiment_progress.get_theme_stylebox("fill")
		var fill_sb := (base_fill.duplicate() as StyleBoxFlat) if base_fill is StyleBoxFlat else StyleBoxFlat.new()
		var start_col := fill_sb.bg_color
		_experiment_progress.add_theme_stylebox_override("fill", fill_sb)
		var bar_tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		bar_tw.tween_property(fill_sb, "bg_color", Color(0.24, 0.96, 0.68, 1.0), 0.65).from(start_col)
	if _remaining_value_label != null:
		_remaining_value_label.modulate = Color(1.50, 1.25, 0.85, 1.0)
		var val_tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		val_tw.tween_property(_remaining_value_label, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.90)
	if _time_readout_container == null or _time_wipe_rect == null:
		if _time_readout_box != null:
			_time_readout_box.visible = false
		if _report_complete_row != null:
			_report_complete_row.visible = true
		_start_report_highlight()
		return
	var area_size := _time_readout_container.size
	var h := maxf(area_size.y, _time_readout_container.custom_minimum_size.y)
	_time_readout_container.custom_minimum_size.y = h
	_run_orange_wipe(_time_wipe_rect, Vector2.ZERO, Vector2(area_size.x, h), false, func() -> void:
		if _time_readout_box != null:
			_time_readout_box.visible = false
		if _report_complete_row != null:
			_report_complete_row.visible = true
	, _start_report_highlight, 1.15)


func _start_report_highlight() -> void:
	if not _experiment_ready_to_report or _experiment_reported:
		return
	if _report_complete_button == null or not is_instance_valid(_report_complete_button) or not _report_complete_button.is_visible_in_tree():
		return
	_stop_report_highlight()
	_stop_top_highlight()
	if is_inside_tree():
		await get_tree().process_frame
	if not _experiment_ready_to_report or _experiment_reported:
		return
	if _report_complete_button == null or not is_instance_valid(_report_complete_button) or not _report_complete_button.is_visible_in_tree():
		return
	var frame := _spawn_attention_frame(_report_complete_button)
	if frame == null:
		return
	_report_highlight_frame = frame
	var tw := create_tween()
	_report_highlight_tween = tw
	_append_converge_passes(tw, frame, _report_complete_button, 1, 0.68, 0.36)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _report_highlight_frame == frame:
			_report_highlight_frame = null
		if _experiment_ready_to_report and not _experiment_reported and is_instance_valid(_report_complete_button) and _report_complete_button.is_visible_in_tree():
			_start_report_highlight()
	)


func _stop_report_highlight() -> void:
	if _report_highlight_tween != null and _report_highlight_tween.is_running():
		_report_highlight_tween.kill()
	_report_highlight_tween = null
	if _report_highlight_frame != null and is_instance_valid(_report_highlight_frame):
		_report_highlight_frame.queue_free()
	_report_highlight_frame = null


func _on_report_complete_pressed() -> void:
	if not _experiment_ready_to_report or _experiment_reported:
		return
	_experiment_ready_to_report = false
	_experiment_reported = true
	_experiment_assigned = false
	_stop_report_highlight()
	_stop_top_highlight()
	if _time_wipe_tween != null and _time_wipe_tween.is_running():
		_time_wipe_tween.kill()
	if _time_wipe_rect != null:
		_time_wipe_rect.visible = false
	if _time_readout_box != null:
		_time_readout_box.visible = (_current_experiment_id == "black_hole")
	if _report_complete_row != null:
		_report_complete_row.visible = false
	if _bottom_completed_label != null:
		_bottom_completed_label.visible = (_current_experiment_id != "black_hole")
	if _current_experiment_id == "black_hole" and _goal_label != null:
		_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	_refresh_ui()
	match _current_experiment_id:
		"pitch_drop":
			_begin_pitch_drop_pre_exit_dialogue()
		"supernova":
			_begin_supernova_pre_warp_dialogue()
		"black_hole":
			_on_black_hole_completed()


func _begin_pitch_drop_pre_exit_dialogue() -> void:
	_cutscene_phase = -1
	_shop_tooltip.visible = false
	_enqueue_dialogue(_get_dialogue_lines("phase1_complete"), _schedule_pitch_drop_exit_button)


func _schedule_pitch_drop_exit_button() -> void:
	_cutscene_phase = 0
	_append_processing_dots_row()
	if _exit_door_delay_tween != null and _exit_door_delay_tween.is_running():
		_exit_door_delay_tween.kill()
	# Ergonomic pause (12s): long enough for the warning to linger before the player wonders what to do next
	_exit_door_delay_tween = create_tween()
	_exit_door_delay_tween.tween_interval(12.0)
	_exit_door_delay_tween.tween_callback(_append_exit_door_button_to_log)


func _append_processing_dots_row() -> void:
	_stop_processing_dots()
	if _flavor_list == null:
		return
	var should_scroll := _is_flavor_at_bottom()
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	var prompt := _create_prompt_label()
	var lbl := Label.new()
	lbl.text = _get_ui_text("processing", "処理中")
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color(0.545, 0.72, 0.62, 1.0))
	row.add_child(prompt)
	row.add_child(lbl)
	_processing_row = row
	_processing_label = lbl

	var scroll_token := -1
	if should_scroll:
		_pending_auto_scroll = true
		_auto_scroll_token += 1
		scroll_token = _auto_scroll_token
	_flavor_list.add_child(row)
	_ensure_flavor_cursor()
	if should_scroll:
		_scroll_flavor_to_bottom_after_frame(scroll_token)
	elif _flavor_new_log_btn != null:
		_flavor_new_log_btn.visible = true

	_processing_tween = create_tween().set_loops()
	for dots in [".", "..", "...", ""]:
		var suffix: String = dots
		_processing_tween.tween_interval(0.45)
		_processing_tween.tween_callback(func() -> void:
			if _processing_label != null and is_instance_valid(_processing_label):
				_processing_label.text = _get_ui_text("processing", "処理中") + suffix
		)


func _stop_processing_dots() -> void:
	if _processing_tween != null and _processing_tween.is_running():
		_processing_tween.kill()
	_processing_tween = null
	if _processing_row != null and is_instance_valid(_processing_row):
		_processing_row.queue_free()
	_processing_row = null
	_processing_label = null


func _show_bottom_action_button(button_text: String, on_pressed: Callable, fade_in_sec: float = 0.85, y_offset: float = 0.0) -> void:
	if _bottom_action_row == null or _bottom_action_button == null:
		if on_pressed.is_valid():
			on_pressed.call()
		return
	_stop_safety_highlight()
	if _time_readout_box != null:
		_time_readout_box.visible = false
	if _report_complete_row != null:
		_report_complete_row.visible = false
	if _bottom_completed_label != null:
		_bottom_completed_label.visible = false
	if _infty_overflow_label != null and y_offset == 0.0:
		_infty_overflow_label.visible = false
	if _time_readout_container != null:
		_time_readout_container.clip_contents = (y_offset == 0.0)
	_bottom_action_row.offset_top = y_offset
	_bottom_action_row.offset_bottom = y_offset

	_bottom_action_button.text = button_text
	_bottom_action_button.disabled = false
	_bottom_action_callback = on_pressed
	_bottom_action_row.visible = true
	if fade_in_sec > 0.0:
		_bottom_action_row.modulate.a = 0.0
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_bottom_action_row, "modulate:a", 1.0, fade_in_sec)
		tw.tween_callback(func() -> void:
			if _bottom_action_button != null and is_instance_valid(_bottom_action_button) and not _bottom_action_button.disabled and _bottom_action_row.visible:
				_start_button_attention_loop(_bottom_action_button)
		)
	else:
		_bottom_action_row.modulate.a = 1.0
		_start_button_attention_loop(_bottom_action_button)


func _append_exit_door_button_to_log() -> void:
	_pending_action_button = "exit_door"
	if _exit_door_row != null and is_instance_valid(_exit_door_row):
		_exit_door_row.queue_free()
	var fade := 0.0 if _is_loading_state else 1.0
	var res := _append_log_action_button(_get_ui_text("exit_door_btn", "外に出る"), _on_exit_door_pressed, fade)
	_exit_door_row = res["row"] as HBoxContainer
	_exit_door_button = res["button"] as Button
	_start_button_attention_loop(_exit_door_button)
	_update_flavor_new_log_btn_visibility.call_deferred()
	if _can_autosave():
		_save_game()


func _on_exit_door_pressed() -> void:
	_stop_safety_highlight()
	_stop_processing_dots()
	_pending_action_button = ""
	if _exit_door_button != null and is_instance_valid(_exit_door_button):
		if _exit_door_button.disabled:
			return
		_exit_door_button.disabled = true
	_update_flavor_new_log_btn_visibility()
	_play_facility_buy_sfx()
	_begin_pitch_drop_exit_sequence()


func _set_cutscene_input_blocked(blocked: bool) -> void:
	if blocked:
		if _settings_overlay != null:
			_settings_overlay.visible = false
		_hovered_facility_id = ""
		_hovered_research_id = ""
		_shop_tooltip.visible = false
		if _cutscene_input_blocker == null:
			_cutscene_input_blocker = Control.new()
			_cutscene_input_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_cutscene_input_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
			_cutscene_input_blocker.z_index = 90
			add_child(_cutscene_input_blocker)
		_cutscene_input_blocker.visible = true
	else:
		if _cutscene_input_blocker != null:
			_cutscene_input_blocker.visible = false


func _begin_pitch_drop_exit_sequence() -> void:
	_cutscene_phase = 1
	_set_cutscene_input_blocked(true)
	_set_bgm_muted(true, 2.5)
	if _pitch_drop_3d != null:
		_pitch_drop_3d.start_exit_brownnoise_fade_in(1.6)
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
	_experiment_assigned = false
	_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds
	_elapsed_seconds = 0.0
	_elapsed_sub_accum = 0.0
	_reset_report_complete_ui()
	_debug_experiment_select.select(1)
	_update_active_experiment_3d(0.0)
	_refresh_ui()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if _pitch_drop_3d != null:
		_pitch_drop_3d.fade_out_exit_brownnoise(0.95)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0
		_cutscene_tween.tween_property(node, "modulate:a", 1.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 1.0, 0.0, 0.90)
	_cutscene_tween.chain().tween_callback(func() -> void:
		_cutscene_phase = 0
		_set_cutscene_input_blocked(false)
		_play_phase_bgm("supernova", 1.8)
		_enqueue_dialogue(_get_dialogue_lines("phase2_intro_part1"), _on_phase2_part1_dialogue_finished)
		_save_game()
	)


func _on_phase2_part1_dialogue_finished() -> void:
	_reveal_top_goal_only(_get_dialogue_text("phase2_temp_goal", "目標：宇宙の終わりを見届ける…？"), func() -> void:
		var tw := create_tween()
		tw.tween_interval(1.8)
		tw.tween_callback(func() -> void:
			_enqueue_dialogue(_get_dialogue_lines("phase2_intro_part2"), func() -> void:
				_reveal_experiment_assignment(_get_goal_text(str(EXPERIMENTS[1]["id"])))
			)
		)
	)


func _on_black_hole_completed() -> void:
	_black_hole_completed = true
	_crossfade_to_phase_bgm("final_singularity", 4.0, 4.2)
	_refresh_ui()


func _queue_black_hole_complete_dialogue() -> void:
	if _final_freeze_dialogue_queued:
		return
	_final_freeze_dialogue_queued = true
	if _bottom_completed_label != null:
		_bottom_completed_label.visible = false
	if _bottom_action_row != null:
		_bottom_action_row.visible = false
		_bottom_action_row.modulate.a = 1.0
	if _bottom_action_button != null:
		_bottom_action_button.disabled = false
	_bottom_action_callback = Callable()
	if _time_readout_box != null:
		_time_readout_box.visible = true
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		if not _black_hole_completed:
			return
		_enqueue_dialogue(_get_dialogue_lines("phase3_complete"), _on_black_hole_intro_dialogue_finished)
	)


func _on_black_hole_intro_dialogue_finished() -> void:
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void:
		if not _black_hole_completed:
			return
		_final_intro_ready = true
		if _final_singularity_started:
			_enqueue_final_system_dialogue()
	)


func _begin_final_singularity_sequence() -> void:
	_stop_research_highlight()
	_final_compressor_purchased = true
	_final_click_started = true
	_final_click_count = 0
	_final_singularity_started = false
	_start_click_final_highlight()
	_reveal_experiment_assignment(_get_ui_text("goal_final", "目標：新たな特異点を生成する"), true)


func _start_final_singularity_from_clicks() -> void:
	if _final_singularity_started:
		return
	_final_singularity_started = true
	_final_system_dialogue_done = false
	_final_drop_ready_flag = false
	_final_warning_started = false
	_stop_click_intro_highlight()
	_enter_final_singularity_cutscene()
	if _final_intro_ready:
		_enqueue_final_system_dialogue()


func _enqueue_final_system_dialogue() -> void:
	_enqueue_dialogue(_get_dialogue_lines("final_system_start"), _on_final_system_dialogue_finished)


func _enter_final_singularity_cutscene() -> void:
	_final_phase_active = true
	_refresh_ui()
	var bh_cam_xform := Transform3D.IDENTITY
	var bh_cam_fov := -1.0
	if _black_hole_3d != null:
		_black_hole_3d.set_roar_active(false)
		bh_cam_xform = _black_hole_3d.get_camera_global_transform()
		bh_cam_fov = _black_hole_3d.get_camera_fov()
	if _final_singularity_3d != null:
		_final_singularity_3d.visible = true
		_final_singularity_3d.process_mode = Node.PROCESS_MODE_INHERIT
		_final_singularity_3d.make_camera_current()
		_final_singularity_3d.start_sequence(bh_cam_xform, bh_cam_fov)


func _on_final_system_dialogue_finished() -> void:
	_final_system_dialogue_done = true
	_try_start_final_warning_dialogue()


func _on_final_drop_ready() -> void:
	_final_drop_ready_flag = true
	_try_start_final_warning_dialogue()


func _try_start_final_warning_dialogue() -> void:
	if _final_warning_started:
		return
	if not _final_system_dialogue_done or not _final_drop_ready_flag:
		return
	_final_warning_started = true
	_enqueue_dialogue(_get_dialogue_lines("final_warning"), _append_final_safety_button_to_log)


func _append_log_action_button(button_text: String, on_pressed: Callable, fade_in_sec: float = 0.0) -> Dictionary:
	var should_scroll := _is_flavor_at_bottom()
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)

	var prompt := _create_prompt_label()

	var btn := Button.new()
	btn.text = button_text
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", BOLD_FONT)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(0.88, 0.96, 0.92, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.24, 0.96, 0.68, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.50, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.065, 0.085, 0.92)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.24, 0.96, 0.68, 1.0)
	sb.content_margin_left = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 10.0
	sb.content_margin_bottom = 4.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color(0.09, 0.16, 0.14, 0.98)
	sb_hover.border_color = Color(0.55, 1.0, 0.82, 1.0)
	var sb_disabled := sb.duplicate() as StyleBoxFlat
	sb_disabled.border_color = Color(0.30, 0.36, 0.34, 0.7)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_disabled)
	btn.pressed.connect(on_pressed)

	row.add_child(prompt)
	row.add_child(btn)

	var scroll_token := -1
	if should_scroll:
		_pending_auto_scroll = true
		_auto_scroll_token += 1
		scroll_token = _auto_scroll_token
	if fade_in_sec > 0.0:
		row.modulate.a = 0.0
	_flavor_list.add_child(row)
	_ensure_flavor_cursor()
	if fade_in_sec > 0.0:
		var fade_tw := create_tween()
		fade_tw.tween_property(row, "modulate:a", 1.0, fade_in_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if should_scroll:
		_scroll_flavor_to_bottom_after_frame(scroll_token)
	elif _flavor_new_log_btn != null:
		_flavor_new_log_btn.visible = true
	return {"row": row, "button": btn}


func _append_final_safety_button_to_log() -> void:
	_pending_action_button = "safety_release"
	if _safety_release_row != null and is_instance_valid(_safety_release_row):
		_safety_release_row.queue_free()
	var fade := 0.0 if _is_loading_state else 0.85
	var res := _append_log_action_button(_get_ui_text("safety_release_btn", "最終セーフティを解除する"), _on_safety_release_pressed, fade)
	_safety_release_row = res["row"] as HBoxContainer
	_safety_release_button = res["button"] as Button
	_start_button_attention_loop(_safety_release_button)
	_update_flavor_new_log_btn_visibility.call_deferred()


func _start_safety_highlight() -> void:
	_start_button_attention_loop(_safety_release_button)


func _start_button_attention_loop(target_btn: Button) -> void:
	if target_btn == null or not is_instance_valid(target_btn) or target_btn.disabled:
		return
	_stop_safety_highlight()
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	if target_btn == null or not is_instance_valid(target_btn) or target_btn.disabled or not target_btn.is_visible_in_tree():
		return
	var frame := _spawn_attention_frame(target_btn, _flavor_highlight_clip)
	if frame == null:
		return
	_safety_highlight_frame = frame
	var update_frame_rect := func(pad: float) -> void:
		if not is_instance_valid(frame) or not is_instance_valid(target_btn):
			return
		var r := _get_attention_target_rect(target_btn)
		var base_pos := r.position - (_flavor_highlight_clip.global_position if _flavor_highlight_clip != null else Vector2.ZERO)
		frame.position = base_pos - Vector2(pad, pad)
		frame.size = r.size + Vector2(pad * 2.0, pad * 2.0)

	var converge_sec := 0.68
	var fade_sec := 0.36
	var tw := create_tween()
	_safety_highlight_tween = tw
	tw.tween_method(func(t: float) -> void:
		var eased := 1.0 - pow(1.0 - t, 3.0)
		update_frame_rect.call(lerpf(14.0, 0.0, eased))
	, 0.0, 1.0, converge_sec)
	tw.parallel().tween_property(frame, "modulate:a", 1.0, converge_sec * 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(_t: float) -> void:
		update_frame_rect.call(0.0)
	, 0.0, 1.0, fade_sec)
	tw.parallel().tween_property(frame, "modulate:a", 0.0, fade_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(frame):
			frame.queue_free()
		if _safety_highlight_frame == frame:
			_safety_highlight_frame = null
		if target_btn != null and is_instance_valid(target_btn) and not target_btn.disabled and target_btn.is_visible_in_tree():
			_start_button_attention_loop(target_btn)
	)


func _stop_safety_highlight() -> void:
	if _safety_highlight_tween != null and _safety_highlight_tween.is_running():
		_safety_highlight_tween.kill()
	_safety_highlight_tween = null
	if _safety_highlight_frame != null and is_instance_valid(_safety_highlight_frame):
		_safety_highlight_frame.queue_free()
	_safety_highlight_frame = null


func _on_safety_release_pressed() -> void:
	_stop_safety_highlight()
	_pending_action_button = ""
	if _safety_release_button != null and is_instance_valid(_safety_release_button):
		if _safety_release_button.disabled:
			return
		_safety_release_button.disabled = true
	_update_flavor_new_log_btn_visibility()
	_show_detach_singularity_ui()


func _show_detach_singularity_ui() -> void:
	_hovered_facility_id = ""
	_hovered_research_id = ""
	_shop_tooltip.visible = false
	_set_cutscene_input_blocked(true)
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()
	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		_cutscene_tween.tween_property(node, "modulate:a", 0.0, 0.85)
	if _infty_overflow_label != null and _infty_overflow_label.visible:
		_cutscene_tween.tween_property(_infty_overflow_label, "modulate:a", 0.0, 0.85)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 0.0, 1.0, 0.85)
	_cutscene_tween.chain().tween_callback(func() -> void:
		for node in _get_chrome_nodes():
			node.visible = false
		if _detach_button != null:
			if _detach_tween != null and _detach_tween.is_running():
				_detach_tween.kill()
			move_child(_detach_button, -1)
			_detach_button.disabled = false
			_detach_button.visible = true
			_detach_button.modulate.a = 0.0
			_detach_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_detach_tween.tween_property(_detach_button, "modulate:a", 1.0, 0.6)
	)


func _on_detach_button_pressed() -> void:
	if _detach_button != null:
		_detach_button.disabled = true
		if _detach_tween != null and _detach_tween.is_running():
			_detach_tween.kill()
		_detach_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_detach_tween.tween_property(_detach_button, "modulate:a", 0.0, 0.35)
		_detach_tween.tween_callback(func() -> void:
			_detach_button.visible = false
		)
	_show_final_caption(_get_ui_text("final_detach_caption", "[SYSTEM] 特異点の分離・滴下を確認。"), Color(0.95, 0.98, 1.0, 1.0), 0.45, 0.55)
	if _final_singularity_3d != null:
		_final_singularity_3d.release_droplet()


func _show_final_caption(text: String, color: Color, fade_in: float = 0.5, delay: float = 0.0) -> void:
	if _final_caption_label == null:
		return
	if _final_caption_tween != null and _final_caption_tween.is_running():
		_final_caption_tween.kill()
	_final_caption_label.text = text
	_final_caption_label.add_theme_color_override("font_color", color)
	_final_caption_label.visible = delay <= 0.0
	_final_caption_label.modulate.a = 0.0
	_final_caption_tween = create_tween()
	if delay > 0.0:
		_final_caption_tween.tween_interval(delay)
		_final_caption_tween.tween_callback(func() -> void:
			_final_caption_label.visible = true
		)
	_final_caption_tween.tween_property(_final_caption_label, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_final_singularity_sequence_finished() -> void:
	if _final_caption_tween != null and _final_caption_tween.is_running():
		_final_caption_tween.kill()
	if _final_title_tween != null and _final_title_tween.is_running():
		_final_title_tween.kill()
	var post_text := _get_dialogue_text("ending_caption", "終わりの果てに雫が落ちる――新たな宇宙の始まりだ。")
	var hold_duration := _calc_dialogue_line_duration(post_text)
	if _final_caption_label != null:
		_final_caption_label.visible = false
		_final_caption_label.modulate.a = 0.0
		_final_caption_label.text = post_text
		_final_caption_label.add_theme_color_override("font_color", Color(0.26, 0.29, 0.34, 1.0))
		_final_caption_tween = create_tween()
		_final_caption_tween.tween_interval(0.9)
		_final_caption_tween.tween_callback(func() -> void:
			_final_caption_label.visible = true
		)
		_final_caption_tween.tween_property(_final_caption_label, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_final_caption_tween.tween_interval(hold_duration)
		_final_caption_tween.tween_property(_final_caption_label, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_final_caption_tween.tween_callback(func() -> void:
			_final_caption_label.visible = false
			_fade_in_final_title(0.9)
		)
	else:
		_fade_in_final_title(0.9)


func _fade_in_final_title(delay: float = 0.0) -> void:
	if _final_title_label == null:
		return
	if _final_title_tween != null and _final_title_tween.is_running():
		_final_title_tween.kill()
	_final_title_label.visible = true
	_final_title_label.modulate.a = 0.0
	_final_title_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if delay > 0.0:
		_final_title_tween.tween_interval(delay)
	_final_title_tween.tween_property(_final_title_label, "modulate:a", 1.0, 2.2)


func _restore_ui_immediately() -> void:
	if _cutscene_tween != null and _cutscene_tween.is_running():
		_cutscene_tween.kill()
	if _final_title_tween != null and _final_title_tween.is_running():
		_final_title_tween.kill()
	if _final_caption_tween != null and _final_caption_tween.is_running():
		_final_caption_tween.kill()
	if _detach_tween != null and _detach_tween.is_running():
		_detach_tween.kill()
	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	if _exit_door_delay_tween != null and _exit_door_delay_tween.is_running():
		_exit_door_delay_tween.kill()
	_stop_processing_dots()
	if _warp_prepare_delay_tween != null and _warp_prepare_delay_tween.is_running():
		_warp_prepare_delay_tween.kill()
	if _warp_prepare_row != null and is_instance_valid(_warp_prepare_row):
		_warp_prepare_row.queue_free()
	_warp_prepare_row = null
	_warp_prepare_button = null
	if _warp_sfx_tween != null and _warp_sfx_tween.is_running():
		_warp_sfx_tween.kill()
	if _warp_sfx_player != null:
		_warp_sfx_player.stop()
	if _warp_brownnoise_tween != null and _warp_brownnoise_tween.is_running():
		_warp_brownnoise_tween.kill()
	if _warp_brownnoise_player != null:
		_warp_brownnoise_player.stop()
	if _exit_door_row != null and is_instance_valid(_exit_door_row):
		_exit_door_row.queue_free()
	_exit_door_row = null
	_exit_door_button = null
	_opening_active = false
	if _opening_black_overlay != null:
		_opening_black_overlay.visible = false
	if _opening_top_lid != null:
		_opening_top_lid.visible = false
	if _opening_bottom_lid != null:
		_opening_bottom_lid.visible = false
	if _lang_overlay != null:
		_lang_overlay.visible = false
	if _pitch_drop_3d != null:
		_pitch_drop_3d.skip_intro_to_ready_pose()
	_cutscene_phase = 0
	_final_freeze_t = 0.0
	_final_phase_active = false
	_final_infty_assigned = false
	_final_infty_text = ""
	_reset_report_complete_ui()
	_negentropy_research_unlocked = false
	_final_freeze_dialogue_queued = false
	_final_click_started = false
	_final_click_count = 0
	_final_singularity_started = false
	_final_intro_ready = false
	_final_compressor_purchased = false
	_final_system_dialogue_done = false
	_final_drop_ready_flag = false
	_final_warning_started = false
	_set_cutscene_input_blocked(false)
	_set_bgm_muted(false, 0.0)
	_dialogue_on_finished = Callable()
	_stop_click_intro_highlight()
	_stop_research_highlight()
	_stop_safety_highlight()
	if _safety_release_row != null and is_instance_valid(_safety_release_row):
		_safety_release_row.queue_free()
	_safety_release_row = null
	_safety_release_button = null
	if _detach_button != null:
		_detach_button.visible = false
		_detach_button.modulate.a = 0.0
	if _final_caption_label != null:
		_final_caption_label.visible = false
		_final_caption_label.modulate.a = 0.0
	if _final_singularity_3d != null:
		_final_singularity_3d.reset()
		_final_singularity_3d.visible = false
		_final_singularity_3d.process_mode = Node.PROCESS_MODE_DISABLED
	if _final_whiteout_rect != null:
		_final_whiteout_rect.color.a = 0.0
	if _final_title_label != null:
		_final_title_label.visible = false
		_final_title_label.modulate.a = 0.0
	if _lcd_dot_overlay != null and _lcd_dot_overlay.material is ShaderMaterial:
		(_lcd_dot_overlay.material as ShaderMaterial).set_shader_parameter("motion_blur", 0.0)
	_set_ui_hidden_vignette(0.0)
	for node in _get_chrome_nodes():
		node.visible = true
		node.modulate.a = 1.0


func _begin_supernova_pre_warp_dialogue() -> void:
	_cutscene_phase = -2
	_shop_tooltip.visible = false
	_enqueue_dialogue(_get_dialogue_lines("phase2_complete"), _schedule_supernova_warp_button)


func _schedule_supernova_warp_button() -> void:
	_cutscene_phase = 0
	if _warp_prepare_delay_tween != null and _warp_prepare_delay_tween.is_running():
		_warp_prepare_delay_tween.kill()
	_warp_prepare_delay_tween = create_tween()
	_warp_prepare_delay_tween.tween_interval(1.6)
	_warp_prepare_delay_tween.tween_callback(_append_warp_prepare_button_to_log)


func _append_warp_prepare_button_to_log() -> void:
	_pending_action_button = "warp_prepare"
	if _warp_prepare_row != null and is_instance_valid(_warp_prepare_row):
		_warp_prepare_row.queue_free()
	var fade := 0.0 if _is_loading_state else 0.85
	var res := _append_log_action_button(_get_ui_text("warp_prepare_btn", "ワープに備える"), _on_warp_prepare_pressed, fade)
	_warp_prepare_row = res["row"] as HBoxContainer
	_warp_prepare_button = res["button"] as Button
	_start_button_attention_loop(_warp_prepare_button)
	_update_flavor_new_log_btn_visibility.call_deferred()
	if _can_autosave():
		_save_game()


func _on_warp_prepare_pressed() -> void:
	_stop_safety_highlight()
	_pending_action_button = ""
	if _warp_prepare_button != null and is_instance_valid(_warp_prepare_button):
		if _warp_prepare_button.disabled:
			return
		_warp_prepare_button.disabled = true
	_update_flavor_new_log_btn_visibility()
	_play_facility_buy_sfx()
	_begin_supernova_warp_sequence()


func _begin_supernova_warp_sequence() -> void:
	_cutscene_phase = 11
	_set_cutscene_input_blocked(true)
	_set_bgm_muted(true, 2.5)
	_start_warp_brownnoise()
	_start_warp_sfx()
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
	_experiment_assigned = false
	_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	_total_seconds = float(exp_data["duration"])
	_remaining_seconds = _total_seconds
	_elapsed_seconds = 0.0
	_elapsed_sub_accum = 0.0
	_reset_report_complete_ui()
	_debug_experiment_select.select(2)
	_update_active_experiment_3d(0.0)
	_refresh_ui()

	_cutscene_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_fade_out_warp_brownnoise(0.95)
	_fade_out_warp_sfx(1.2)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0
		_cutscene_tween.tween_property(node, "modulate:a", 1.0, 0.90)
	_cutscene_tween.tween_method(_set_ui_hidden_vignette, 1.0, 0.0, 0.90)
	_cutscene_tween.chain().tween_callback(func() -> void:
		_cutscene_phase = 0
		_set_cutscene_input_blocked(false)
		_play_phase_bgm("black_hole", 1.8)
		_enqueue_dialogue(_get_dialogue_lines("phase3_intro"), func() -> void:
			_reveal_experiment_assignment(_get_goal_text(str(EXPERIMENTS[2]["id"])))
		)
		_save_game()
	)


func _start_warp_brownnoise() -> void:
	if _warp_brownnoise_player == null or _warp_brownnoise_stream == null:
		return
	if _warp_brownnoise_tween != null and _warp_brownnoise_tween.is_running():
		_warp_brownnoise_tween.kill()
	_warp_brownnoise_player.volume_db = -80.0
	_warp_brownnoise_player.play()
	_warp_brownnoise_tween = create_tween().set_trans(Tween.TRANS_SINE)
	# Fade in on movie start (0.0s -> 1.6s)
	_warp_brownnoise_tween.tween_property(_warp_brownnoise_player, "volume_db", -8.0, 1.6).set_ease(Tween.EASE_OUT)
	# Swell during warp acceleration (1.6s -> 8.1s)
	_warp_brownnoise_tween.tween_interval(1.4)
	_warp_brownnoise_tween.tween_property(_warp_brownnoise_player, "volume_db", 1.5, 4.8).set_ease(Tween.EASE_IN_OUT)
	# Gently lower toward whiteout while keeping space ambience continuous (7.8s -> 10.1s)
	_warp_brownnoise_tween.tween_property(_warp_brownnoise_player, "volume_db", -16.0, 2.3).set_ease(Tween.EASE_IN_OUT)


func _fade_out_warp_brownnoise(duration: float = 0.95) -> void:
	if _warp_brownnoise_player == null or not _warp_brownnoise_player.playing:
		return
	if _warp_brownnoise_tween != null and _warp_brownnoise_tween.is_running():
		_warp_brownnoise_tween.kill()
	_warp_brownnoise_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_warp_brownnoise_tween.tween_property(_warp_brownnoise_player, "volume_db", -80.0, duration)
	_warp_brownnoise_tween.tween_callback(func() -> void:
		if _warp_brownnoise_player != null:
			_warp_brownnoise_player.stop()
	)


func _start_warp_sfx() -> void:
	if _warp_sfx_player == null or _warp_sfx_stream == null:
		return
	if _warp_sfx_tween != null and _warp_sfx_tween.is_running():
		_warp_sfx_tween.kill()
	# Delay 2.0s so the warp sound rises as acceleration begins; 85.4s + 8.1s = 93.5s (exact onset of silence at u=1.00 full whiteout)
	_warp_sfx_tween = create_tween()
	_warp_sfx_tween.tween_interval(2.0)
	_warp_sfx_tween.tween_callback(func() -> void:
		if _warp_sfx_player == null or _warp_sfx_stream == null:
			return
		_warp_sfx_player.pitch_scale = 1.0
		_warp_sfx_player.volume_db = -45.0
		_warp_sfx_player.play(85.4)
		var fade_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		fade_tw.tween_property(_warp_sfx_player, "volume_db", -6.5, 2.4)
	)


func _fade_out_warp_sfx(duration: float = 1.2) -> void:
	if _warp_sfx_player == null or not _warp_sfx_player.playing:
		return
	if _warp_sfx_tween != null and _warp_sfx_tween.is_running():
		_warp_sfx_tween.kill()
	_warp_sfx_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_warp_sfx_tween.tween_property(_warp_sfx_player, "volume_db", -80.0, duration)
	_warp_sfx_tween.tween_callback(func() -> void:
		if _warp_sfx_player != null:
			_warp_sfx_player.stop()
	)


func _setup_opening_sequence() -> void:
	_opening_active = true
	_set_cutscene_input_blocked(true)
	_set_ui_hidden_vignette(1.0)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0

	# Upper and lower eyelid black shutters
	_opening_top_lid = ColorRect.new()
	_opening_top_lid.color = Color(0.0, 0.0, 0.0, 1.0)
	_opening_top_lid.anchor_left = 0.0
	_opening_top_lid.anchor_top = 0.0
	_opening_top_lid.anchor_right = 1.0
	_opening_top_lid.anchor_bottom = 0.5
	_opening_top_lid.offset_left = 0.0
	_opening_top_lid.offset_top = 0.0
	_opening_top_lid.offset_right = 0.0
	_opening_top_lid.offset_bottom = 0.0
	_opening_top_lid.z_index = 82
	_opening_top_lid.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_opening_top_lid)

	_opening_bottom_lid = ColorRect.new()
	_opening_bottom_lid.color = Color(0.0, 0.0, 0.0, 1.0)
	_opening_bottom_lid.anchor_left = 0.0
	_opening_bottom_lid.anchor_top = 0.5
	_opening_bottom_lid.anchor_right = 1.0
	_opening_bottom_lid.anchor_bottom = 1.0
	_opening_bottom_lid.offset_left = 0.0
	_opening_bottom_lid.offset_top = 0.0
	_opening_bottom_lid.offset_right = 0.0
	_opening_bottom_lid.offset_bottom = 0.0
	_opening_bottom_lid.z_index = 82
	_opening_bottom_lid.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_opening_bottom_lid)

	# Fullscreen blackout veil that clears as the eyes adjust
	_opening_black_overlay = ColorRect.new()
	_opening_black_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_opening_black_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opening_black_overlay.z_index = 85
	_opening_black_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_opening_black_overlay)

	# Centered language selection overlay (dummy buttons for now)
	_lang_overlay = CenterContainer.new()
	_lang_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lang_overlay.z_index = 90
	_lang_overlay.modulate.a = 0.0
	add_child(_lang_overlay)

	var panel := PanelContainer.new()
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.055, 0.065, 0.085, 1.0)
	panel_sb.border_width_left = 1
	panel_sb.border_width_top = 1
	panel_sb.border_width_right = 1
	panel_sb.border_width_bottom = 1
	panel_sb.border_color = Color(0.22, 0.25, 0.31, 1.0)
	panel_sb.content_margin_left = 0.0
	panel_sb.content_margin_top = 0.0
	panel_sb.content_margin_right = 0.0
	panel_sb.content_margin_bottom = 0.0
	panel.add_theme_stylebox_override("panel", panel_sb)
	panel.custom_minimum_size = Vector2(320.0, 0.0)
	_lang_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	panel.add_child(vbox)

	var header_panel := PanelContainer.new()
	var header_sb := StyleBoxFlat.new()
	header_sb.bg_color = Color(0.04, 0.048, 0.065, 1.0)
	header_sb.border_width_bottom = 1
	header_sb.border_color = Color(0.22, 0.25, 0.31, 1.0)
	header_sb.content_margin_left = 20.0
	header_sb.content_margin_top = 14.0
	header_sb.content_margin_right = 20.0
	header_sb.content_margin_bottom = 14.0
	header_panel.add_theme_stylebox_override("panel", header_sb)
	vbox.add_child(header_panel)

	var title_lbl := Label.new()
	title_lbl.text = "LANGUAGE / 言語選択"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95, 1.0))
	header_panel.add_child(title_lbl)

	var lang_options := [
		["日本語", "ja"],
		["English", "en"],
	]
	for i in range(lang_options.size()):
		var opt: Array = lang_options[i]
		var btn := Button.new()
		btn.text = str(opt[0])
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(320.0, 52.0)
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

		var btn_normal := StyleBoxFlat.new()
		btn_normal.bg_color = Color(0.07, 0.082, 0.105, 1.0)
		btn_normal.border_width_top = 1 if i > 0 else 0
		btn_normal.border_color = Color(0.18, 0.21, 0.26, 1.0)

		var btn_hover := StyleBoxFlat.new()
		btn_hover.bg_color = Color(0.11, 0.145, 0.19, 1.0)
		btn_hover.border_width_top = 1 if i > 0 else 0
		btn_hover.border_color = Color(1.0, 0.52, 0.14, 1.0)

		btn.add_theme_stylebox_override("normal", btn_normal)
		btn.add_theme_stylebox_override("hover", btn_hover)
		btn.add_theme_stylebox_override("pressed", btn_hover)
		btn.pressed.connect(_on_opening_language_selected.bind(str(opt[1])))
		vbox.add_child(btn)

	var skip_btn := Button.new()
	skip_btn.text = "導入ムービーをスキップ"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_btn.custom_minimum_size = Vector2(320.0, 42.0)
	skip_btn.add_theme_font_size_override("font_size", 15)
	skip_btn.add_theme_color_override("font_color", Color(0.62, 0.67, 0.74, 1.0))
	skip_btn.add_theme_color_override("font_hover_color", Color(0.95, 0.98, 1.0, 1.0))

	var skip_normal := StyleBoxFlat.new()
	skip_normal.bg_color = Color(0.045, 0.054, 0.072, 1.0)
	skip_normal.border_width_top = 1
	skip_normal.border_color = Color(0.18, 0.21, 0.26, 1.0)

	var skip_hover := StyleBoxFlat.new()
	skip_hover.bg_color = Color(0.09, 0.11, 0.15, 1.0)
	skip_hover.border_width_top = 1
	skip_hover.border_color = Color(1.0, 0.52, 0.14, 1.0)

	skip_btn.add_theme_stylebox_override("normal", skip_normal)
	skip_btn.add_theme_stylebox_override("hover", skip_hover)
	skip_btn.add_theme_stylebox_override("pressed", skip_hover)
	skip_btn.pressed.connect(_on_opening_skip_pressed)
	vbox.add_child(skip_btn)

	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	_opening_tween = create_tween()
	_opening_tween.tween_interval(0.25)
	_opening_tween.tween_property(_lang_overlay, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_opening_skip_pressed() -> void:
	if not _opening_active:
		return
	_play_facility_buy_sfx()
	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	if _lang_overlay != null:
		_lang_overlay.visible = false
	if _opening_top_lid != null:
		_opening_top_lid.visible = false
	if _opening_bottom_lid != null:
		_opening_bottom_lid.visible = false
	if _opening_black_overlay != null:
		_opening_black_overlay.visible = false
	if _pitch_drop_3d != null:
		_pitch_drop_3d.skip_intro_to_ready_pose()
	_opening_active = false
	_set_cutscene_input_blocked(false)
	_set_ui_hidden_vignette(0.0)
	for node in _get_chrome_nodes():
		node.modulate.a = 1.0
	if _bgm_player != null and _bgm_stream != null and not _bgm_player.playing:
		_bgm_player.volume_db = -80.0
		_bgm_player.play()
		_set_bgm_muted(false, 1.5)
	_start_click_intro_highlight()
	_save_game()


func _load_dialogue_table() -> void:
	const PATH := "res://resources/dialogues.json"
	if not FileAccess.file_exists(PATH):
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_dialogue_table = parsed


func _load_ui_text_table() -> void:
	const PATH := "res://resources/ui_texts.json"
	if not FileAccess.file_exists(PATH):
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_ui_text_table = parsed


func _get_ui_text(key: String, fallback: String = "") -> String:
	var lang_dict: Dictionary = _ui_text_table.get(_current_lang, _ui_text_table.get("ja", {}))
	var ui_dict: Dictionary = lang_dict.get("ui", {})
	if ui_dict.has(key):
		return str(ui_dict[key])
	var ja_ui: Dictionary = _ui_text_table.get("ja", {}).get("ui", {})
	if ja_ui.has(key):
		return str(ja_ui[key])
	return fallback


func _get_goal_text(exp_id: String) -> String:
	var lang_dict: Dictionary = _ui_text_table.get(_current_lang, _ui_text_table.get("ja", {}))
	var goals: Dictionary = lang_dict.get("goals", {})
	if goals.has(exp_id):
		return str(goals[exp_id])
	var ja_goals: Dictionary = _ui_text_table.get("ja", {}).get("goals", {})
	if ja_goals.has(exp_id):
		return str(ja_goals[exp_id])
	return _get_ui_text("goal_default", "目標：ーー")


func _get_facility_text(item: Dictionary, field: String) -> String:
	var item_id := str(item.get("id", ""))
	var lang_dict: Dictionary = _ui_text_table.get(_current_lang, {})
	var facs: Dictionary = lang_dict.get("facilities", {})
	if facs.has(item_id) and (facs[item_id] is Dictionary) and facs[item_id].has(field):
		return str(facs[item_id][field])
	return str(item.get(field, ""))


func _get_research_text(item: Dictionary, field: String) -> String:
	var item_id := str(item.get("id", ""))
	var lang_dict: Dictionary = _ui_text_table.get(_current_lang, {})
	var ress: Dictionary = lang_dict.get("researches", {})
	if ress.has(item_id) and (ress[item_id] is Dictionary) and ress[item_id].has(field):
		return str(ress[item_id][field])
	return str(item.get(field, ""))


func _restart_with_language(new_lang: String) -> void:
	_current_lang = "en" if new_lang == "en" else "ja"
	_save_settings()
	if _can_autosave():
		_save_game()
	_set_cutscene_input_blocked(true)
	if _bgm_player != null and is_instance_valid(_bgm_player) and _bgm_player.playing:
		var old_parent := _bgm_player.get_parent()
		if old_parent != null:
			old_parent.remove_child(_bgm_player)
		get_tree().root.add_child(_bgm_player)
		Engine.set_meta("persistent_bgm_player", _bgm_player)
		Engine.set_meta("persistent_bgm_id", _current_bgm_id)
		_bgm_player = null
	var overlay := CanvasLayer.new()
	overlay.layer = 128
	var fade_rect := ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(fade_rect)
	get_tree().root.add_child(overlay)
	Engine.set_meta("lang_reload_overlay", overlay)
	var tw := overlay.create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void:
		get_tree().reload_current_scene()
	)


func _set_language(lang_code: String) -> void:
	_current_lang = "en" if lang_code == "en" else "ja"
	if _settings_lang_option != null and is_instance_valid(_settings_lang_option):
		var target_idx := 0 if _current_lang == "ja" else 1
		if _settings_lang_option.selected != target_idx:
			_settings_lang_option.select(target_idx)
	_apply_language_to_ui()
	if not _is_loading_state:
		_save_settings()


func _apply_language_to_ui() -> void:
	if _left_panel != null:
		var cap := _left_panel.get_node_or_null("LeftVBox/CurrencySection/CurrencyCaption") as Label
		if cap != null:
			cap.text = _get_ui_text("tp_caption", "時間粒子 (TP)")
		var fac_hdr := _left_panel.get_node_or_null("LeftVBox/FacilityHeaderRow/FacilityHeader") as Label
		if fac_hdr != null:
			fac_hdr.text = _get_ui_text("facility_header", "施設")
	if _buy_max_btn != null:
		_buy_max_btn.text = _get_ui_text("buy_max", "最大")
	if _right_panel != null:
		var flv_hdr := _right_panel.get_node_or_null("RightVBox/FlavorHeaderRow/FlavorHeader") as Label
		if flv_hdr != null:
			flv_hdr.text = _get_ui_text("flavor_header", "観測記録")
		var res_hdr := _right_panel.get_node_or_null("RightVBox/ResearchHeader") as Label
		if res_hdr != null:
			res_hdr.text = _get_ui_text("research_header", "研究")
	if _flavor_new_log_btn != null:
		_flavor_new_log_btn.text = _get_ui_text("new_log_btn", "▼ 新しい記録")
	if _remaining_caption_label != null:
		_remaining_caption_label.text = _get_ui_text("remaining_caption", "実験完了まで：")
	if _shop_tooltip != null:
		_shop_tooltip.set_stat_captions(
			_get_ui_text("tooltip_per_unit", "1つ当たり"),
			_get_ui_text("tooltip_unit_speed", "進行速度"),
			_get_ui_text("tooltip_total_tps", "総TP生産量"),
			_get_ui_text("tooltip_total_speed", "進行速度合計")
		)
	if _report_done_label != null and is_instance_valid(_report_done_label):
		_report_done_label.text = _get_ui_text("exp_done_colon", "実験完了：")
	if _report_complete_button != null and is_instance_valid(_report_complete_button):
		_report_complete_button.text = _get_ui_text("report_complete_btn", "完了を報告する")
	if _bottom_completed_label != null and is_instance_valid(_bottom_completed_label):
		_bottom_completed_label.text = _get_ui_text("exp_done", "実験完了")
	if _detach_button != null and is_instance_valid(_detach_button):
		_detach_button.text = _get_ui_text("detach_btn", "特異点を切り離す")
	if _exit_door_button != null and is_instance_valid(_exit_door_button):
		_exit_door_button.text = _get_ui_text("exit_door_btn", "外に出る")
	if _warp_prepare_button != null and is_instance_valid(_warp_prepare_button):
		_warp_prepare_button.text = _get_ui_text("warp_prepare_btn", "ワープに備える")
	if _safety_release_button != null and is_instance_valid(_safety_release_button):
		_safety_release_button.text = _get_ui_text("safety_release_btn", "最終セーフティを解除する")
	if _settings_title_label != null and is_instance_valid(_settings_title_label):
		_settings_title_label.text = _get_ui_text("settings_title", "SETTINGS / 設定")
	if _settings_fs_check != null and is_instance_valid(_settings_fs_check):
		_settings_fs_check.text = _get_ui_text("settings_enabled", "有効")
	if _settings_scale_option != null and is_instance_valid(_settings_scale_option):
		_settings_scale_option.set_item_text(0, _get_ui_text("scale_opt_linear", "通常"))
		_settings_scale_option.set_item_text(1, _get_ui_text("scale_opt_log", "対数"))
		_settings_scale_option.select(1 if _use_log_progress else 0)
	for row_info in _settings_row_labels:
		var lbl: Label = row_info.get("label") as Label
		var u_key: String = str(row_info.get("key", ""))
		if lbl != null and is_instance_valid(lbl) and not u_key.is_empty():
			lbl.text = _get_ui_text(u_key, lbl.text)
	if _click_button != null:
		_click_button.tp_mult_prefix = _get_ui_text("tp_mult_prefix", "TP生産倍率 ")
		_click_button.queue_redraw()
	if _goal_label != null and not _assignment_typing:
		if _final_infty_assigned:
			_goal_label.text = _get_ui_text("goal_final", "目標：新たな特異点を生成する")
		elif _experiment_assigned:
			_goal_label.text = _get_goal_text(_current_experiment_id)
		else:
			_goal_label.text = _get_ui_text("goal_default", "目標：ーー")
	if _scale_mode_button != null:
		_scale_mode_button.text = _get_ui_text("scale_log", "表示: 対数") if _use_log_progress else _get_ui_text("scale_normal", "表示: 通常")
	_refresh_ui()


func _get_dialogue_lines(key: String) -> Array[String]:
	var lang_dict: Dictionary = _dialogue_table.get(_current_lang, _dialogue_table.get("ja", {}))
	var raw: Variant = lang_dict.get(key, _dialogue_table.get("ja", {}).get(key, []))
	var lines: Array[String] = []
	if raw is Array:
		for item in raw:
			lines.append(str(item))
	return lines


func _get_dialogue_text(key: String, fallback: String = "") -> String:
	var lang_dict: Dictionary = _dialogue_table.get(_current_lang, _dialogue_table.get("ja", {}))
	var val: Variant = lang_dict.get(key, _dialogue_table.get("ja", {}).get(key, fallback))
	return str(val) if val != null else fallback


func _on_opening_language_selected(lang_code: String) -> void:
	if not _opening_active or _lang_overlay == null or not _lang_overlay.visible:
		return
	_set_language(lang_code)
	_play_facility_buy_sfx()
	_lang_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _opening_top_lid != null:
		_opening_top_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _opening_bottom_lid != null:
		_opening_bottom_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _opening_black_overlay != null:
		_opening_black_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	_opening_tween = create_tween()

	# Fade out language selection UI
	_opening_tween.tween_property(_lang_overlay, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_opening_tween.tween_callback(func() -> void:
		if _lang_overlay != null:
			_lang_overlay.visible = false
	)
	_opening_tween.tween_interval(0.35)

	# Eyelid opening stage 1: crack open slightly into dim ceiling view
	_opening_tween.tween_property(_opening_top_lid, "anchor_bottom", 0.42, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening_tween.parallel().tween_property(_opening_bottom_lid, "anchor_top", 0.58, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening_tween.parallel().tween_property(_opening_black_overlay, "color:a", 0.42, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Eyelid blink: slightly close then open wide
	_opening_tween.tween_property(_opening_top_lid, "anchor_bottom", 0.47, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_opening_tween.parallel().tween_property(_opening_bottom_lid, "anchor_top", 0.53, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_opening_tween.parallel().tween_property(_opening_black_overlay, "color:a", 0.62, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_opening_tween.tween_property(_opening_top_lid, "anchor_bottom", 0.0, 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening_tween.parallel().tween_property(_opening_bottom_lid, "anchor_top", 1.0, 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_opening_tween.parallel().tween_property(_opening_black_overlay, "color:a", 0.0, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Gaze at the ceiling briefly before standing up
	_opening_tween.tween_interval(1.05)
	_opening_tween.tween_callback(func() -> void:
		if _opening_black_overlay != null:
			_opening_black_overlay.visible = false
		if _opening_top_lid != null:
			_opening_top_lid.visible = false
		if _opening_bottom_lid != null:
			_opening_bottom_lid.visible = false
		if _pitch_drop_3d != null:
			_pitch_drop_3d.start_intro_stand_up()
	)


func _on_intro_cutscene_finished() -> void:
	if not _opening_active:
		return
	if _opening_tween != null and _opening_tween.is_running():
		_opening_tween.kill()
	if _bgm_player != null and _bgm_stream != null and not _bgm_player.playing:
		_bgm_player.volume_db = -80.0
		_bgm_player.play()
		_set_bgm_muted(false, 2.2)
	_opening_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for node in _get_chrome_nodes():
		node.modulate.a = 0.0
		_opening_tween.tween_property(node, "modulate:a", 1.0, 1.15)
	_opening_tween.tween_method(_set_ui_hidden_vignette, 1.0, 0.0, 1.15)
	_opening_tween.chain().tween_callback(func() -> void:
		_opening_active = false
		_set_cutscene_input_blocked(false)
		_start_click_intro_highlight()
		_save_game()
	)


const SAVE_PATH := "user://save_data.json"
const SETTINGS_PATH := "user://settings.json"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_settings()
		if _can_autosave():
			_save_game()


func _can_autosave() -> bool:
	return not _is_loading_state and not _opening_active and _cutscene_phase <= 0 and not _final_phase_active


func _save_settings() -> void:
	var data := {
		"lang": _current_lang,
		"use_log_progress": _use_log_progress,
		"vol_master": float(_volume_values.get(&"Master", 100.0)),
		"vol_bgm": float(_volume_values.get(&"BGM", 100.0)),
		"vol_sfx": float(_volume_values.get(&"SFX", 100.0)),
		"vol_cinematic": float(_volume_values.get(&"Cinematic", 100.0)),
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	_is_loading_state = true
	if data.has("use_log_progress"):
		_use_log_progress = bool(data["use_log_progress"])
		if _settings_scale_option != null and is_instance_valid(_settings_scale_option):
			_settings_scale_option.select(1 if _use_log_progress else 0)
	var bus_map := {
		"vol_master": &"Master",
		"vol_bgm": &"BGM",
		"vol_sfx": &"SFX",
		"vol_cinematic": &"Cinematic",
	}
	for k in bus_map.keys():
		if data.has(k):
			var bname: StringName = bus_map[k]
			var v := clampf(float(data[k]), 0.0, 100.0)
			_volume_values[bname] = v
			_apply_bus_volume(bname, v)
			var s := _volume_sliders.get(bname, null) as HSlider
			if s != null:
				s.value = v
			var inp := _volume_inputs.get(bname, null) as LineEdit
			if inp != null:
				inp.text = "%d" % int(round(v))
	if data.has("lang"):
		_set_language(str(data["lang"]))
	_is_loading_state = false


func _build_save_dict() -> Dictionary:
	var fac_counts := {}
	for item in _facilities:
		fac_counts[str(item["id"])] = int(item.get("count", 0))
	var res_states := {}
	for item in _researches:
		res_states[str(item["id"])] = {
			"count": int(item.get("count", 0)),
			"purchased": bool(item.get("purchased", false)),
		}

	# Snapshot log entries: if a dialogue sequence is mid-flight, flush its remaining lines
	# and finalize its outcome so a single dialogue group never spans across save/load.
	var log_snapshot: Array = _saved_log_entries.duplicate(true)
	var exp_assigned := _experiment_assigned
	var pending_btn := _pending_action_button
	var neg_unlocked := _negentropy_research_unlocked

	if _dialogue_active or _dialogue_pending:
		for q_line in _dialogue_queue:
			log_snapshot.append({"type": "text", "text": str(q_line)})
		if _dialogue_on_finished == Callable(self, "_on_phase2_part1_dialogue_finished"):
			for p2_line in _get_dialogue_lines("phase2_intro_part2"):
				log_snapshot.append({"type": "text", "text": p2_line})
			exp_assigned = true
		elif _dialogue_on_finished == Callable(self, "_schedule_pitch_drop_exit_button"):
			pending_btn = "exit_door"
		elif _dialogue_on_finished == Callable(self, "_schedule_supernova_warp_button"):
			pending_btn = "warp_prepare"
		elif _dialogue_on_finished == Callable(self, "_append_final_safety_button_to_log"):
			pending_btn = "safety_release"
		else:
			exp_assigned = true
		if _black_hole_completed:
			neg_unlocked = true
		var skip_sep := pending_btn != ""
		if not skip_sep:
			log_snapshot.append({"type": "sep"})

	return {
		"version": 1,
		"current_experiment_id": _current_experiment_id,
		"tp": _tp,
		"remaining_seconds": _remaining_seconds,
		"elapsed_seconds": _elapsed_seconds,
		"total_seconds": _total_seconds,
		"experiment_assigned": exp_assigned,
		"experiment_ready_to_report": _experiment_ready_to_report,
		"experiment_reported": _experiment_reported,
		"black_hole_completed": _black_hole_completed,
		"negentropy_research_unlocked": neg_unlocked,
		"final_compressor_purchased": _final_compressor_purchased,
		"final_click_started": _final_click_started,
		"final_click_count": _final_click_count,
		"final_infty_assigned": _final_infty_assigned,
		"final_infty_text": _final_infty_text,
		"intro_click_dialogue_shown": _intro_click_dialogue_shown,
		"phase1_click_count": _phase1_click_count,
		"buy_mode": _buy_mode,
		"triggered_dialogues": _triggered_dialogues.duplicate(true),
		"pending_action_button": pending_btn,
		"facilities": fac_counts,
		"researches": res_states,
		"log_entries": log_snapshot,
	}


func _save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_build_save_dict(), "\t"))


func _load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed

	_is_loading_state = true
	_opening_active = false
	_cutscene_phase = 0
	_set_cutscene_input_blocked(false)
	_set_ui_hidden_vignette(0.0)
	for node in _get_chrome_nodes():
		node.visible = true
		node.modulate.a = 1.0

	_current_experiment_id = str(data.get("current_experiment_id", "pitch_drop"))
	var phase_idx := _get_current_phase_index()

	# Setup 3D scene & camera for current phase FIRST (since _apply_experiment_selection resets progress fields)
	_pitch_drop_3d.set_room_visible(phase_idx == 0)
	_apply_experiment_selection(phase_idx)
	_pitch_drop_3d.skip_intro_to_ready_pose()
	if _debug_experiment_select != null:
		_debug_experiment_select.select(phase_idx)

	_tp = float(data.get("tp", 0.0))
	_total_seconds = float(data.get("total_seconds", EXPERIMENTS[phase_idx]["duration"]))
	if data.has("elapsed_seconds"):
		_elapsed_seconds = clampf(float(data.get("elapsed_seconds", 0.0)), 0.0, _total_seconds)
		_remaining_seconds = maxf(0.0, _total_seconds - _elapsed_seconds)
	else:
		_remaining_seconds = float(data.get("remaining_seconds", _total_seconds))
		_elapsed_seconds = maxf(0.0, _total_seconds - _remaining_seconds)
	_elapsed_sub_accum = 0.0
	_experiment_assigned = bool(data.get("experiment_assigned", false))
	_experiment_ready_to_report = bool(data.get("experiment_ready_to_report", false))
	_experiment_reported = bool(data.get("experiment_reported", false))
	_black_hole_completed = bool(data.get("black_hole_completed", false))
	_negentropy_research_unlocked = bool(data.get("negentropy_research_unlocked", false))
	_intro_click_dialogue_shown = bool(data.get("intro_click_dialogue_shown", false))
	_phase1_click_count = int(data.get("phase1_click_count", 0))
	_buy_mode = int(data.get("buy_mode", 1))
	_pending_action_button = str(data.get("pending_action_button", ""))

	var trig: Variant = data.get("triggered_dialogues", {})
	if trig is Dictionary:
		_triggered_dialogues = trig.duplicate(true)

	# Reset then restore facilities & researches
	for item in _facilities:
		var fid := str(item["id"])
		if _initial_facility_tps.has(fid):
			item["tps"] = float(_initial_facility_tps[fid])
		var fac_map: Dictionary = data.get("facilities", {})
		item["count"] = int(fac_map.get(fid, 0))

	_base_experiment_speed = 1.0
	_click_power = 1
	_tp_boost_level = 0
	_tp_boost_phase2_level = 0
	_tp_boost_phase3_level = 0
	_accel_level = 0
	_click_tps_ratio = 0.0
	_combo_unlocked = false
	_combo_max_bonus = 1.0
	_click_time_unlocked = false
	_click_time_base = 0.1
	_facility_speed_bonus_level = 0
	_bulk_buy_unlocked = false

	var final_singularity_purchased := bool(data.get("final_compressor_purchased", false))
	var res_map: Dictionary = data.get("researches", {})
	for item in _researches:
		var rid := str(item["id"])
		var rstate: Variant = res_map.get(rid, {})
		var cnt := 0
		var pur := false
		if rstate is Dictionary:
			cnt = int(rstate.get("count", 0))
			pur = bool(rstate.get("purchased", false))
		item["count"] = cnt
		item["purchased"] = pur
		if item.get("repeatable", false):
			for _k in range(cnt):
				_apply_research_effect(item)
		elif pur:
			if str(item.get("effect", "")) == "final_singularity":
				final_singularity_purchased = true
			else:
				_apply_research_effect(item)

	_recompute_experiment_speed()

	if _black_hole_completed:
		_final_freeze_t = 1.0
		_final_freeze_dialogue_queued = true

	if final_singularity_purchased:
		_black_hole_completed = true
		_negentropy_research_unlocked = true
		_final_compressor_purchased = true
		_final_click_started = true
		_final_click_count = int(data.get("final_click_count", 0))
		_final_singularity_started = false
		_final_phase_active = false
		_final_intro_ready = true
		_infty_flicker_seg_count = _get_min_infty_tail_segments()
		_final_infty_assigned = true
		_final_infty_text = _build_default_infty_text(_infty_flicker_seg_count)

	var lin_prog := 1.0 if (_experiment_ready_to_report or _experiment_reported or _black_hole_completed) else (clampf(_elapsed_seconds / maxf(_total_seconds, 1.0), 0.0, 1.0) if _experiment_assigned else 0.0)
	_update_active_experiment_3d(lin_prog)

	# Restore goal & bottom UI state
	if _final_compressor_purchased:
		_goal_label.text = _get_ui_text("goal_final", "目標：新たな特異点を生成する")
	elif _experiment_assigned:
		_goal_label.text = _get_goal_text(_current_experiment_id)
	else:
		_goal_label.text = _get_ui_text("goal_default", "目標：ーー")

	if _experiment_ready_to_report:
		if _time_readout_box != null:
			_time_readout_box.visible = false
		if _bottom_completed_label != null:
			_bottom_completed_label.visible = false
		if _report_complete_row != null:
			_report_complete_row.visible = true
		if _experiment_progress != null:
			var base_fill := _experiment_progress.get_theme_stylebox("fill")
			var fill_sb := (base_fill.duplicate() as StyleBoxFlat) if base_fill is StyleBoxFlat else StyleBoxFlat.new()
			fill_sb.bg_color = Color(0.24, 0.96, 0.68, 1.0)
			_experiment_progress.add_theme_stylebox_override("fill", fill_sb)
		_start_report_highlight.call_deferred()
	elif _experiment_reported and _current_experiment_id != "black_hole":
		if _time_readout_box != null:
			_time_readout_box.visible = false
		if _report_complete_row != null:
			_report_complete_row.visible = false
		if _bottom_completed_label != null:
			_bottom_completed_label.visible = true

	# Restore log entries
	_clear_flavor_log()
	_saved_log_entries.clear()
	_pending_action_button = str(data.get("pending_action_button", ""))
	var entries: Variant = data.get("log_entries", [])
	if entries is Array:
		for entry in entries:
			if entry is Dictionary:
				var etype := str(entry.get("type", "text"))
				if etype == "sep":
					_append_flavor_separator(false)
					_saved_log_entries.append({"type": "sep"})
				else:
					var txt := _translate_log_text(str(entry.get("text", "")))
					if not txt.is_empty():
						_append_flavor(txt, false, false)
						_saved_log_entries.append({"type": "text", "text": txt})

	# Restore pending action button if applicable
	if _pending_action_button == "exit_door":
		_append_exit_door_button_to_log()
	elif _pending_action_button == "warp_prepare":
		_append_warp_prepare_button_to_log()
	elif _pending_action_button == "safety_release":
		_append_final_safety_button_to_log()

	# Start appropriate phase BGM
	var bgm_id := "final_singularity" if _black_hole_completed else _current_experiment_id
	_play_phase_bgm(bgm_id, 1.2)

	if phase_idx == 0 and _phase1_click_count == 0 and not _intro_click_dialogue_shown:
		_start_click_intro_highlight.call_deferred()
	elif _final_compressor_purchased and _final_click_count == 0:
		_start_click_final_highlight.call_deferred()

	_is_loading_state = false
	_refresh_ui.call_deferred()
	_pending_auto_scroll = true
	_auto_scroll_token += 1
	_scroll_flavor_to_bottom_after_frame(_auto_scroll_token)
	return true


func _translate_log_text(raw_text: String) -> String:
	if raw_text.is_empty():
		return raw_text
	var target_dict: Dictionary = _dialogue_table.get(_current_lang, {})
	for lang_key in _dialogue_table.keys():
		var d: Variant = _dialogue_table[lang_key]
		if not (d is Dictionary):
			continue
		var lang_d: Dictionary = d
		for k in lang_d.keys():
			var val: Variant = lang_d[k]
			if val is Array:
				var arr: Array = val
				for idx in range(arr.size()):
					if str(arr[idx]) == raw_text:
						var t_val: Variant = target_dict.get(k, [])
						if t_val is Array and idx < (t_val as Array).size():
							return str((t_val as Array)[idx])
						return raw_text
			elif val is String and str(val) == raw_text:
				var t_str: Variant = target_dict.get(k, "")
				if t_str is String and not str(t_str).is_empty():
					return str(t_str)
				return raw_text
	return raw_text


func _on_debug_restart_pressed() -> void:
	_save_settings()
	if _can_autosave():
		_save_game()
	get_tree().reload_current_scene()


func _on_debug_reset_save_pressed() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().reload_current_scene()
