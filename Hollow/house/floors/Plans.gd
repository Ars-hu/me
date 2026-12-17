extends RefCounted
const Y := {-2:-5.6,-1:-2.8,1:0.,2:3.4,3:6.8,4:10.2}
const LEVELS := [-2,-1,1,2,3,4]
const NAMES := {
	"attic":"Центральный чердак","scrap":"Кладовая хлама","toys":"Кукольник","eaves":"Под скатом",
	"hall3":"Угловой коридор","master":"Хозяйская спальня","child":"Детская","bath":"Старая ванная","robes":"Гардеробная",
	"gallery":"Верхняя галерея","office":"Кабинет хозяина","books":"Библиотека","guest":"Гостевая спальня","archive":"Архив",
	"foyer":"Парадный холл","fire":"Каминная","dining":"Столовая","kitchen":"Кухня","pantry":"Кладовая","service":"Чёрный ход",
	"garage":"Гараж","shop":"Мастерская","boiler":"Котельная","cellar":"Винный погреб",
	"maze":"Старый водовод","dock":"Подземный причал","well":"Шахта колодца",
	"vault1":"Склад I","vault2":"Склад II","vault3":"Склад III"
}
# Rectangles are x0,z0,x1,z1. Each shared edge becomes a load-bearing wall.
# An opening specifies both rooms, the coordinate along the edge and optional seal.
const PLAN := {
4:{
	"rooms":{"attic":[-12,-4.45,12,9.2],"scrap":[-12,-8.25,1,-4.45],"toys":[1,-8.25,12,-4.45],"eaves":[-12,-9.6,12,-8.25]},
	"gaps":[["attic","scrap",-5],["attic","toys",4.4],["scrap","toys",-6.22,"hammer"],["scrap","eaves",-7,"low"],["toys","eaves",5,"low"]]},
3:{
	"rooms":{"hall3":[-12,-4.3,5.6,9.55],"master":[-12,-9.7,-2,-4.3],"child":[-2,-9.7,5.6,-4.3],"bath":[5.6,-9.7,12,-4.3],"robes":[5.6,-4.3,12,9.55]},
	"gaps":[["master","hall3",-6],["master","child",-6.2],["child","hall3",2.5],["bath","robes",9.6],["child","bath",-5.7],["child","bath",-8.2,"low"],["robes","hall3",-2.65],["robes","hall3",6.55]]},
2:{
	"rooms":{"office":[-12,-10,-5,-4.6],"books":[-5,-10,5.4,-4.6],"archive":[5.4,-10,12,9.8],"gallery":[-12,-4.6,5.4,2.4],"west":[-12,2.4,-5,9.8],"guest":[-5,2.4,5.4,9.8]},
	"gaps":[["office","gallery",-7.35],["office","books",-6.5],["books","gallery",0],["archive","books",-5.45,"low"],["archive","gallery",-1.92],["guest","gallery",1.3],["guest","archive",7.85],["west","guest",5.5],["west","gallery",-8.55,"join"]]},
1:{
	"rooms":{"fire":[-12,-10,-4,-4.5],"dining":[-4,-10,4,-4.5],"pantry":[4,-10,12,-4.5],"foyer":[-12,-4.5,0,10],"kitchen":[0,-4.5,6.6,10],"service":[6.6,-4.5,12,10]},
	"gaps":[["fire","foyer",-6.0],["fire","dining",-6.55],["foyer","dining",-1.85],["dining","pantry",-6.4],["dining","kitchen",2.1],["kitchen","pantry",5.24],["pantry","service",9.98],["foyer","kitchen",5.6],["kitchen","service",-1.8],["kitchen","service",7.35]]},
-1:{
	"rooms":{"cellar":[-12,-9.75,-5,9.9],"garage":[-5,-9.75,4,1.9],"shop":[-5,1.9,4,9.9],"boiler":[4,-9.75,12,9.9]},
	"gaps":[["cellar","garage",-5.8],["cellar","shop",6.9],["garage","shop",1.9],["boiler","shop",5.55],["boiler","garage",-4.3],["boiler","garage",.3,"low"]]},
-2:{
	"rooms":{"dock":[-12,-10,-1.7,-4.65],"vault1":[-1.7,-10,2.1,-4.65],"well":[2.1,-10,12,-4.65],"maze":[-12,-4.65,12,4.65],"vault2":[-12,4.65,-4.5,10],"south":[-4.5,4.65,4.4,10],"vault3":[4.4,4.65,12,10]},
	"gaps":[["dock","maze",-7.05],["dock","maze",-3.3],["dock","vault1",-6.2,"locker"],["maze","vault1",0,"locker"],["well","vault1",-6.25,"locker"],["maze","well",3.55],["maze","well",7.2],["maze","vault2",-7.1],["maze","vault3",7.1],["maze","south",0,"join"],["south","vault3",7.65],["south","vault2",6.7]]}
}
static func room_name(id: String) -> String:
	return NAMES.get(id,"Галерея" if id=="west" else "Южный водовод")

static func level_at(y: float) -> int:
	var nearest := -2
	for l in LEVELS:
		if abs(y-Y[l])<abs(y-Y[nearest]):
			nearest = l
	return nearest

static func rect(a: Array) -> Rect2:
	return Rect2(a[0],a[1],a[2]-a[0],a[3]-a[1])
