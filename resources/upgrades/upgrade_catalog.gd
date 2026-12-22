class_name UpgradeCatalog
extends RefCounted

const Rules := preload("res://resources/upgrades/incremental_rules.gd")
const CATEGORIES: Array[StringName] = [&"collection", &"vacuum", &"broom"]

const CATEGORY_TITLES := {
	"collection": "LIMPIEZA",
	"vacuum": "ASPIRADORA",
	"broom": "ESCOBA",
}

const ACTIVE_ABILITIES: Array[Dictionary] = [
	{"upgrade_id": "sealed_bags", "action": "ability_1", "key": "1", "status": "sacks"},
	{"upgrade_id": "all_seeing_eye", "action": "ability_2", "key": "2", "status": "cooldown"},
]

const TOOL_DEFINITIONS := {
	"vacuum": {"title": "ASPIRADORA DE MANO", "description": "Aspira la basura. Sí, nada más: aspira. Ah, bueno, las pilas son una mierda, a no ser que compres mejores...", "description_with_broom": "Esto sí que es una compra de verdad. La escoba que recogiste antes te salió gratis... Sí, hace lo que crees que hace: aspira la basura. ¿En serio sigues leyendo? No hay que ser ningún genio, la verdad.", "cost": 900, "icon": "vacuum", "model": "res://assets/models/source/tools/aspiradora.glb"},
	"broom": {"title": "ESCOBA", "description": "Es una escoba, no sé qué descripción esperabas que pusiera. ¿De verdad sigues leyendo esperando una descripción? Bueno, ahí va: la escoba barre. De nada.", "cost": 0, "icon": "broom", "model": "res://assets/pipeline/props/cinema_broom.glb"},
}

# Prices and replacement values are deliberately centralized here for balancing.
# Historical prices are retained only to migrate and refund retired purchases.
const LEGACY_BRANCHES: Array[Dictionary] = [
	{"id": "quick_hands", "category": "collection", "title": "Manos ágiles", "description": "Reduce la espera entre recogidas manuales.", "icon": "quick_hands", "effect": "pickup_cooldown", "initial": 0.75, "costs": [15, 40, 90, 180, 350], "values": [0.60, 0.50, 0.40, 0.32, 0.25], "unit": "s"},
	{"id": "reinforced_bag", "category": "collection", "title": "Bolsa reforzada", "description": "Aumenta la capacidad de la bolsa y de cada saco cerrado.", "icon": "reinforced_bag", "effect": "bag_capacity", "initial": 10.0, "costs": [20, 55, 130, 280, 550], "values": [15.0, 20.0, 30.0, 45.0, 60.0], "unit": "uds."},
	{"id": "sealed_bags", "category": "collection", "title": "Sacos cerrados", "description": "Permite cerrar una bolsa llena y dejarla en el mundo.", "icon": "sealed_bags", "effect": "sealed_bags", "initial": 0.0, "costs": [60, 170, 380, 800, 1600], "values": [1.0, 3.0, 5.0, 10.0, 20.0], "unit": "sacos"},
	{"id": "sprint", "category": "collection", "title": "Sprint", "description": "Desbloquea y mejora el sprint y su recuperación.", "icon": "sprint", "effect": "sprint", "initial": 4.5, "secondary_initial": 0.0, "recharge_initial": 0.0, "costs": [40, 100, 220, 450, 900], "values": [5.2, 5.8, 6.4, 7.0, 7.5], "secondary": [3.0, 4.0, 5.0, 6.5, 8.0], "recharge": [7.0, 6.0, 5.0, 4.0, 3.0], "unit": "m/s"},
	{"id": "multi_pickup", "category": "collection", "title": "Recogida múltiple", "description": "Recoge varios objetos válidos visibles alrededor del puntero.", "icon": "multi_pickup", "effect": "manual_multi", "initial": 1.0, "costs": [80, 190, 420, 850], "values": [2.0, 3.0, 4.0, 5.0], "unit": "objetos"},
	{"id": "manual_reach", "category": "collection", "title": "Alcance manual", "description": "Aumenta la distancia de interacción manual.", "icon": "manual_reach", "effect": "manual_reach", "initial": 1.5, "costs": [25, 70, 160, 350], "values": [1.75, 2.0, 2.3, 2.6], "unit": "m"},
	{"id": "recycle_value", "category": "collection", "title": "Valor de reciclaje", "description": "Multiplica el valor base entero de cada entrega.", "icon": "recycle_value", "effect": "recycle_multiplier", "initial": 1.0, "costs": [200, 600, 1400, 3000], "values": [2.0, 3.0, 4.0, 5.0], "unit": "×"},
{"id": "all_seeing_eye", "category": "collection", "title": "El ojo que todo lo ve", "description": "Resalta la basura de la sala donde lo activas, incluso a través de las paredes y después de salir.", "icon": "all_seeing_eye", "effect": "all_seeing_eye", "initial": 0.0, "costs": [120, 300, 700], "values": [5.0, 8.0, 12.0], "cooldowns": [180.0, 120.0, 60.0], "unit": "s"},

	{"id": "vacuum_reach", "category": "vacuum", "tool": "vacuum", "title": "Alcance de aspiración", "description": "Aumenta el radio de aspiración compatible.", "icon": "vacuum", "effect": "vacuum_reach", "initial": 1.5, "costs": [220, 500, 1050, 2000], "values": [2.0, 2.5, 3.25, 4.0], "unit": "m"},
	{"id": "vacuum_battery", "category": "vacuum", "tool": "vacuum", "title": "Batería", "description": "Aumenta el uso continuo de la aspiradora.", "icon": "battery", "effect": "vacuum_battery", "initial": 8.0, "costs": [180, 420, 900, 1800], "values": [12.0, 18.0, 26.0, 40.0], "unit": "s"},
	{"id": "vacuum_recharge", "category": "vacuum", "tool": "vacuum", "title": "Velocidad de recarga", "description": "Aumenta la recarga automática en reposo.", "icon": "vacuum", "effect": "vacuum_recharge", "initial": 1.0, "costs": [160, 380, 800, 1600], "values": [1.5, 2.0, 3.0, 4.0], "unit": "×"},

	{"id": "boti_capacity", "category": "boti", "tool": "boti", "title": "Capacidad máxima", "description": "Aumenta las unidades que puede transportar Boti.", "icon": "boti_capacity", "effect": "boti_capacity", "initial": 50.0, "costs": [300, 650, 1300, 2600], "values": [75.0, 100.0, 150.0, 250.0], "unit": "uds."},
	{"id": "boti_rest", "category": "boti", "tool": "boti", "title": "Tiempo de descanso", "description": "Reduce la pausa de Boti después de descargar.", "icon": "boti_rest", "effect": "boti_rest", "initial": 10.0, "costs": [260, 600, 1250, 2500], "values": [8.0, 6.0, 4.0, 2.0], "unit": "s"},
	{"id": "boti_speed", "category": "boti", "tool": "boti", "title": "Velocidad de viaje", "description": "Aumenta la velocidad de Boti por los pasillos.", "icon": "boti_speed", "effect": "boti_speed", "initial": 2.0, "costs": [220, 520, 1100, 2200], "values": [2.75, 3.5, 4.5, 6.0], "unit": "m/s"},
]

static var BRANCHES: Array[Dictionary] = _make_incremental_branches()

static func _make_incremental_branches() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for original in LEGACY_BRANCHES:
		if String(original.id).begins_with("boti_"):
			continue
		var branch := original.duplicate(true)
		branch.costs = Rules.COSTS[String(branch.id)].duplicate()
		match branch.id:
			"quick_hands":
				branch.description = "Acelera la recogida con la mano, la entrada de residuos en la aspiradora y la entrega. Desde el nivel I puedes recoger manteniendo pulsado."
				branch.values = [0.60, 0.50, 0.40, 0.30, 0.22]
				branch.animation_scale = [0.90, 0.80, 0.70, 0.60, 0.50]
			"reinforced_bag":
				branch.initial = 25.0
				branch.values = [40.0, 65.0, 100.0, 150.0, 240.0]
			"sealed_bags":
				branch.description = "Cierra bolsas de basura y entrega el saco entero de una vez."
				branch.values = [1.0, 2.0, 3.0, 4.0, 5.0]
				branch.level_details = ["Cierra una bolsa llena y entrégala de una vez.", "Cierra también bolsas parcialmente llenas.", "Vacía toda la bolsa directamente con una pulsación al mirar una papelera.", "Aumenta el radio de absorción de los sacos de 1 a 1,8 m.", "Cierre automático opcional al llenar la bolsa. Actívalo aquí."]
			"sprint":
				branch.values = [5.4, 6.0, 6.6, 7.1, 7.5]
				branch.secondary = [3.5, 5.0, 7.0, 9.0, 12.0]
			"multi_pickup":
				branch.description = "Recoge varios residuos visibles y ensancha el cono de succión de la aspiradora."
				branch.neighbor_radius = [1.15, 1.30, 1.45, 1.60]
				branch.cone_angle = [58.0, 60.0, 63.0, 65.0]
			"manual_reach":
				branch.values = [1.80, 2.20, 2.65, 3.10]
			"recycle_value":
				branch.description = "Cada sala de cine que limpias al 100 % aumenta el multiplicador de reciclaje. Completa las cuatro salas para alcanzar ×5."
				branch.automatic = true
			"all_seeing_eye":
				branch.description = "Resalta la basura de la sala donde lo activas, incluso a través de paredes y tras salir de la sala."
				branch.values = [8.0, 15.0, 20.0]
				branch.cooldowns = [90.0, 60.0, 45.0]
				branch.charges = [1, 2, 2]
				branch.level_details = ["Una carga de visión.", "Dos cargas que se recuperan de forma independiente.", "En una sala limpia al 95 %, activa la visión hasta recoger el último residuo."]
			"vacuum_reach":
				branch.initial = 2.0
				branch.values = [2.60, 3.20, 3.80, 4.50]
			"vacuum_battery":
				branch.initial = 12.0
				branch.values = [18.0, 26.0, 38.0, 55.0]
			"vacuum_recharge":
				branch.values = [1.60, 2.30, 3.20, 4.50]
		result.append(branch)
	result.append({"id":"broom_speed","category":"broom","tool":"broom","title":"Velocidad de barrido","description":"Reduce la pausa entre barridos.","icon":"broom","initial":1.20,"costs":Rules.COSTS.broom_speed.duplicate(),"values":[0.72,0.45],"unit":"s"})
	result.append({"id":"broom_width","category":"broom","tool":"broom","title":"Ancho de barrido","description":"Mueve más basura con cada barrido. Con ambas ramas completas, reúne los residuos delante de ti.","icon":"broom","initial":0.75,"costs":Rules.COSTS.broom_width.duplicate(),"values":[1.35,1.90],"unit":"m"})
	return result


static func get_branch(branch_id: StringName) -> Dictionary:
	for branch in BRANCHES:
		if StringName(branch.id) == branch_id:
			return branch
	return {}


static func get_category_branches(category: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for branch in BRANCHES:
		if StringName(branch.category) == category:
			result.append(branch)
	return result


static func get_value(branch: Dictionary, level: int) -> float:
	if level <= 0:
		return float(branch.get("initial", 0.0))
	var values: Array = branch.get("values", [])
	return float(values[clampi(level - 1, 0, values.size() - 1)])


static func get_level_modifier(branch: Dictionary, key: String, level: int, fallback: float) -> float:
	var values: Array = branch.get(key, [])
	if level <= 0 or values.is_empty():
		return fallback
	return float(values[clampi(level - 1, 0, values.size() - 1)])


static func get_secondary_value(branch: Dictionary, level: int) -> float:
	if level <= 0:
		return float(branch.get("secondary_initial", 0.0))
	var values: Array = branch.get("secondary", [])
	if values.is_empty():
		return 0.0
	return float(values[clampi(level - 1, 0, values.size() - 1)])


static func get_sprint_recharge_time(branch: Dictionary, level: int) -> float:
	if level <= 0:
		return float(branch.get("recharge_initial", 0.0))
	var values: Array = branch.get("recharge", [])
	if values.is_empty():
		return 0.0
	return float(values[clampi(level - 1, 0, values.size() - 1)])


static func get_ability_cooldown(branch: Dictionary, level: int) -> float:
	if level <= 0:
		return 0.0
	var cooldowns: Array = branch.get("cooldowns", [])
	if cooldowns.is_empty():
		return 0.0
	return float(cooldowns[clampi(level - 1, 0, cooldowns.size() - 1)])
