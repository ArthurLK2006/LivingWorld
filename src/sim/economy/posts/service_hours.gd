class_name ServiceHours
extends RefCounted
## As horas de serviço dos postos (economia, seção 6; APROVADO por Arthur em 09/12/2026 (incremental); ligada nos dados oficiais e desligada onde o arquivo não existe): em que horas do dia o posto de cada ofício está ABERTO e, portanto, tem folha. A janela é [`from_hour`, `to_hour`) em hora do dia (de 0 a 24, o fim não conta, como os blocos da rotina) e um ofício
## pode ter várias. O ofício SEM janela está sempre aberto (folha toda hora, como antes). SÓ LEITURA depois de montada: sem estado, sem relógio e sem sorteio, quem pergunta traz a hora do dia. O `ServiceHoursLoader` a monta a partir de `data/economy/service_hours.json` (arquivo OPCIONAL).

## ofício -> suas janelas (`Array` de `ServiceWindow`; coleção aninhada tipada não existe no GDScript).
var _windows: Dictionary[String, Array] = {}


func _init(window_defs: Array[ServiceWindow] = []) -> void:
	for window: ServiceWindow in window_defs:
		if not _windows.has(window.occupation_id):
			_windows[window.occupation_id] = []
		(_windows[window.occupation_id] as Array).append(window)


## Sem nenhuma janela: todo ofício está sempre aberto.
func is_empty() -> bool:
	return _windows.is_empty()


## O posto do ofício está aberto nesta hora do dia (de 0 a 23)? Ofício sem janela: sempre aberto. Com janelas, só dentro de alguma delas.
func is_open(occupation_id: String, hour_of_day: int) -> bool:
	if not _windows.has(occupation_id):
		return true
	for window: ServiceWindow in _windows[occupation_id]:
		if hour_of_day >= window.from_hour and hour_of_day < window.to_hour:
			return true
	return false


## Uma janela de serviço de um ofício: de `from_hour` (inclusive) até `to_hour` (exclusive), em hora do dia.
class ServiceWindow:
	extends RefCounted

	var occupation_id: String
	var from_hour: int
	var to_hour: int

	func _init(window_occupation_id: String, window_from_hour: int, window_to_hour: int) -> void:
		occupation_id = window_occupation_id
		from_hour = window_from_hour
		to_hour = window_to_hour
