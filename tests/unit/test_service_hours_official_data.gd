extends GutTest
## As horas de serviço OFICIAIS (`data/economy/service_hours.json`) batem com a jornada do mesmo ofício (`data/routine_blocks.json`): condição de Arthur de 09/12/2026 para ativar o pacote (horas pagas x jornadas x serviço). Para cada ofício que tem posto (`data/economy/service_posts.json`), as horas do dia em que o posto paga (as janelas; sem janela, as 24 horas) são IGUAIS às horas dos blocos `work` da rotina do ofício. Quem muda um lado sem o outro derruba o teste: sem ele, o posto pagaria hora não trabalhada ou deixaria hora trabalhada sem folha.
## Lê os arquivos como estão no disco (sem montar o jogo). O que o jogo faz com as janelas (paga só nas horas abertas, conserva o dinheiro) é do `test_service_hours.gd`. No v0.1 o posto de serviço só PAGA a folha (`ServicePostBook`): não há outro horário de serviço a conferir; a presença dos funcionários no posto durante as horas pagas foi MEDIDA em 09/12/2026 (96% e 90%, com o amostrador do PR), não é regra de teste.

const ECONOMY_DIR: String = "res://data/economy"
const ROUTINE_FILE: String = "res://data/routine_blocks.json"
const WORK_ACTION: String = "work"


func _rows(path: String) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(parsed is Array, "%s tem de ser uma lista." % path)
	return parsed if parsed is Array else []


## Os ofícios que têm posto de serviço, sem repetir, em ordem.
func _post_occupations() -> Array[String]:
	var occupations: Array[String] = []
	for row: Dictionary in _rows(ECONOMY_DIR.path_join("service_posts.json")):
		var occupation: String = str(row["occupation_id"])
		if not occupations.has(occupation):
			occupations.append(occupation)
	occupations.sort()
	return occupations


## As horas do dia (0 a 23) em que o posto do ofício paga: a união das janelas; sem nenhuma janela, as 24 horas (a regra de antes).
func _paid_hours(occupation_id: String) -> Array[int]:
	var hours: Array[int] = []
	var has_window: bool = false
	for row: Dictionary in _rows(ECONOMY_DIR.path_join("service_hours.json")):
		if str(row["occupation_id"]) != occupation_id:
			continue
		has_window = true
		for hour: int in range(int(row["from_hour"]), int(row["to_hour"])):
			if not hours.has(hour):
				hours.append(hour)
	if not has_window:
		for hour: int in SimClock.HOURS_PER_DAY:
			hours.append(hour)
	hours.sort()
	return hours


## As horas do dia (0 a 23) em que a rotina do ofício trabalha (blocos `work`).
func _work_hours(occupation_id: String) -> Array[int]:
	var hours: Array[int] = []
	for row: Dictionary in _rows(ROUTINE_FILE):
		if str(row["occupation_id"]) != occupation_id or str(row["action_id"]) != WORK_ACTION:
			continue
		for hour: int in range(int(row["from_hour"]), int(row["to_hour"])):
			if not hours.has(hour):
				hours.append(hour)
	hours.sort()
	return hours


func test_every_job_with_a_post_is_paid_exactly_during_its_routine_work_blocks() -> void:
	var occupations: Array[String] = _post_occupations()
	assert_true(occupations.has("guard") and occupations.has("innkeeper"), "Os dois ofícios com posto hoje (guarda e estalajadeiro) estão nos dados: %s." % [occupations])
	for occupation: String in occupations:
		var work: Array[int] = _work_hours(occupation)
		assert_false(work.is_empty(), "O ofício `%s` tem posto e precisa de blocos `work` na rotina." % occupation)
		assert_eq(_paid_hours(occupation), work, "O ofício `%s`: as horas pagas têm de ser as horas dos blocos `work` da rotina." % occupation)


func test_the_official_windows_close_the_post_part_of_the_day_and_do_not_pay_all_24_hours() -> void:
	for occupation: String in _post_occupations():
		var paid: Array[int] = _paid_hours(occupation)
		assert_lt(paid.size(), SimClock.HOURS_PER_DAY, "O ofício `%s` pagaria as 24 horas: faltam as janelas oficiais." % occupation)
		assert_gt(paid.size(), 0, "O ofício `%s` não pagaria hora nenhuma." % occupation)


func test_no_official_window_belongs_to_a_job_without_a_post() -> void:
	var with_post: Array[String] = _post_occupations()
	for row: Dictionary in _rows(ECONOMY_DIR.path_join("service_hours.json")):
		assert_true(with_post.has(str(row["occupation_id"])), "A janela `%s` é de um ofício sem posto (dado morto ou erro de digitação)." % str(row["id"]))
