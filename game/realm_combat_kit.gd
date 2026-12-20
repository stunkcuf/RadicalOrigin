extends RefCounted
## Realm combat profiles: one source for actual server damage and compatible
## client estimates. No client-calculated damage is ever sent to the realm.
const BUILD=3045
const BASIC=[28.,26.,25.,20.]
const BASIC_CD=[.75,.78,.55,.81]
const SIGNATURE=[42.,52.,46.,26.]
const SIGNATURE_CD=[5.5,5.5,5.5,7.]
const EXECUTE=62.
const EXECUTE_FRACTION=.4
const AREA_RADIUS=5.
const SANCTUARY_HEAL=38.
const SANCTUARY_RADIUS=7.5

static func base_damage(style:int,ability:int,execute:=false)->float:
	if style<0 or style>=BASIC.size() or ability not in [1,2]: return 0.
	if ability==1: return BASIC[style]
	return EXECUTE if style==2 and execute else SIGNATURE[style]

static func damage_multiplier(bonus:int)->float:
	return 1.+float(bonus)*.01

static func estimate(style:int,ability:int,flat_bonus:int,basic_mastery:float,execute:=false)->float:
	return base_damage(style,ability,execute)*damage_multiplier(flat_bonus)*(basic_mastery if ability==1 else 1.)

static func cd(style:int,ability:int)->float:
	return BASIC_CD[style] if ability==1 else SIGNATURE_CD[style]

static func amount(value:float)->String:
	return str(roundi(value)) if is_equal_approx(value,roundf(value)) else "%.1f"%value
