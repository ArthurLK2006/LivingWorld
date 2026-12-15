class_name DevQuickSave
extends RefCounted
## Salvar e carregar RÁPIDO de desenvolvimento (LW-176a; autorizado por Arthur em 01/12/2026, P11): uma tecla salva o mundo vivo e outra o carrega de volta, num slot de
## TESTE separado dos salvamentos normais (pasta própria `user://dev_saves` e número de slot próprio), até a interface definitiva da LW-176. Só em build de desenvolvimento
## (`request_for`). Usa o `SaveStore` e o `JsonSaveCodec` como estão: o FORMATO do save não muda. Nada grava sozinho: cada F5 é uma ação de Arthur, e o `SaveStore` mantém até 3
## backups (`.bak1` a `.bak3`): o save anterior vira `.bak1`, mas com os 3 já cheios o mais antigo cai (o 5º F5 descarta o 1º save). Não conhece UI nem cenas: o mundo vivo só é
## trocado por quem chama (`adopt`), depois de validar tudo num runner NOVO.

## O que a entrada pede: nada, salvar ou carregar.
enum Request { NONE, SAVE, LOAD }

const DEFAULT_DIRECTORY: String = "user://dev_saves"
## Número do slot de teste: longe dos slots normais (0, 1, 2...), além de a pasta ser própria.
const DEV_SLOT: int = 9000
## Origem que o `SaveStore.load_slot` informa quando o arquivo principal do slot é o válido.
const SOURCE_FINAL: String = "final"
const CODE_NOT_READY: String = "DEV_SAVE_NOT_READY"
const CODE_DIRECTORY_FAILED: String = "DEV_SAVE_DIRECTORY_FAILED"
const CODE_NOT_FINAL: String = "DEV_SAVE_NOT_FINAL"
const CODE_NO_ADOPTER: String = "DEV_SAVE_NO_ADOPTER"
## O salvar foi recusado porque o `validate()` do mundo acusou uma falha de integridade (trava de salvar, emenda 2 do contrato 4).
const CODE_BLOCKED_INTEGRITY: String = "DEV_SAVE_BLOCKED_INTEGRITY"
## Chaves dos avisos na tela (as frases moram em data/text/pt_br.json).
## `KEY_BLOCKED_INTEGRITY`: a FRASE FIXA que o jogador vê quando o salvar é recusado por falha de integridade (sem detalhe técnico, que vai só para o log).
const KEY_BLOCKED_INTEGRITY: String = "ui.save.blocked_integrity"
## `KEY_SAVE_GOODS_CHANGED`: a FRASE FIXA que o jogador vê quando o save é de uma versão com menos bens negociados do que os dados atuais (`EconomyCodes.SAVE_GOODS_CHANGED`); o detalhe técnico vai só para o log.
const KEY_SAVE_GOODS_CHANGED: String = "ui.save.goods_changed"
const KEY_SAVED: String = "ui.dev.quick_saved"
const KEY_LOADED: String = "ui.dev.quick_loaded"
const KEY_SAVE_FAILED: String = "ui.dev.quick_save_failed"
const KEY_LOAD_FAILED: String = "ui.dev.quick_load_failed"

var _directory: String
var _game_version: String
var _store: SaveStore


func _init(directory: String = DEFAULT_DIRECTORY, game_version: String = "") -> void:
	_directory = directory
	_game_version = game_version
	_store = SaveStore.new(directory, JsonSaveCodec.new())


## Decide o que um evento pede, sem ler `OS` nem o estado do jogo (quem chama entrega `is_development_build`, como o `GameApp` faz com `OS.is_debug_build()`): fora do
## build de desenvolvimento NADA é pedido. Só as AÇÕES contam (sem tecla fixa); repetição de tecla não conta.
static func request_for(event: InputEvent, is_development_build: bool) -> Request:
	if not is_development_build:
		return Request.NONE
	if event.is_action_pressed(InputActions.QUICK_SAVE):
		return Request.SAVE
	if event.is_action_pressed(InputActions.QUICK_LOAD):
		return Request.LOAD
	return Request.NONE


## Grava o mundo vivo no slot de teste. Só com o jogo iniciado, a fila de eventos vazia e o mundo íntegro (`peek_capture_block` vazio: a TRAVA DE SALVAR, emenda 2 do contrato 4); senão falha e NADA é
## gravado (nem `.tmp`, nem backup girado). Jogo não iniciado ou fila pendente: a explicação de sempre (`CODE_NOT_READY`). Falha de integridade do mundo (o `validate()` acusou): `CODE_BLOCKED_INTEGRITY`, com
## o detalhe técnico SÓ no `push_error`; quem mostra o aviso usa a frase fixa `KEY_BLOCKED_INTEGRITY` (o `GameApp`). O arquivo anterior do slot vira `.bak1` (o `SaveStore` gira os backups): só o mais
## antigo cai, quando os 3 backups já existem (o 5º salvamento descarta o 1º).
func save(runner: SimulationRunner) -> Result:
	if runner == null:
		return _not_ready()
	var block: String = runner.peek_capture_block()
	if block == SimulationRunner.BLOCK_NOT_STARTED or block == SimulationRunner.BLOCK_EVENTS_PENDING:
		return _not_ready()
	if not block.is_empty():
		push_error("DevQuickSave.save: salvar recusado por falha de integridade do mundo (%s). Nada foi gravado; o último save íntegro continua valendo (reabra o jogo e carregue-o)." % block)
		return Result.failure(CODE_BLOCKED_INTEGRITY, "DevQuickSave.save: o jogo não pode ser salvo por uma falha de integridade (o detalhe técnico está no log); nada foi gravado.")
	if not DirAccess.dir_exists_absolute(_directory):
		var made: Error = DirAccess.make_dir_recursive_absolute(_directory)
		if made != OK:
			return Result.failure(CODE_DIRECTORY_FAILED, "DevQuickSave.save: não foi possível criar a pasta '%s' (erro %d); nada foi gravado." % [_directory, made])
	var saved: Result = _store.save(DEV_SLOT, runner.capture_game(), _game_version)
	if not saved.ok:
		return Result.failure(saved.code, "DevQuickSave.save: %s (pasta '%s', slot %d)." % [saved.message, _directory, DEV_SLOT])
	return saved


func _not_ready() -> Result:
	return Result.failure(CODE_NOT_READY, "DevQuickSave.save: o jogo não pode ser salvo agora (sem jogo iniciado ou com eventos pendentes na fila); nada foi gravado. Esperado: jogo iniciado e fila de eventos vazia, entre passos.")


## Lê o slot de teste e entrega o conteúdo a `adopt` (`Callable(payload: Dictionary) -> Result`), que o carrega num runner NOVO e só troca o mundo vivo se tudo der certo
## (`SimulationHostNode.load_game`). Falha sem mexer no jogo em andamento se: não há arquivo, ele está corrompido, truncado, é de versão mais nova, tem checksum errado,
## só o arquivo de recuperação (`.tmp`, `.bakK`) é válido (isso não se usa sozinho) ou o estado dentro dele é inválido. A mensagem diz o que falhou, onde e o esperado.
func load(adopt: Callable) -> Result:
	var decoded: DecodedSave = _store.load_slot(DEV_SLOT)
	if not decoded.result.ok:
		return Result.failure(decoded.result.code, "DevQuickSave.load: %s (pasta '%s', slot %d). Esperado: um save do formato %d gravado antes pelo salvamento rápido." % [decoded.result.message, _directory, DEV_SLOT, JsonSaveCodec.CURRENT_SAVE_VERSION])
	if decoded.source != SOURCE_FINAL:
		var detail: String = "" if decoded.warnings.is_empty() else " (%s)" % "; ".join(decoded.warnings)
		return Result.failure(CODE_NOT_FINAL, "DevQuickSave.load: o arquivo principal do slot %d em '%s' não existe ou não é válido%s; só o arquivo de recuperação '%s' é. O carregamento rápido não usa arquivo de recuperação sozinho: esperado o arquivo principal." % [DEV_SLOT, _directory, detail, decoded.source])
	if not adopt.is_valid():
		return Result.failure(CODE_NO_ADOPTER, "DevQuickSave.load: nenhum destino para o save lido; esperado um Callable que carregue o conteúdo no jogo.")
	var adopted: Result = adopt.call(decoded.payload)
	if not adopted.ok:
		return Result.failure(adopted.code, "DevQuickSave.load: o estado do save não carregou (%s: pasta '%s', slot %d); o jogo em andamento foi mantido." % [adopted.message, _directory, DEV_SLOT])
	return Result.success()
