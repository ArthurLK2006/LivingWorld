extends GutTest
## LW-176b: a PREMISSA do ator único (`docs/modules/bridge.md` e `docs/modules/character.md`): o único ator do `character` é o jogador, porque os NPCs vivem no `npc` e o único criador de ator é `CharacterModule.request_spawn`,
## que só a ponte (`SimBridge.request_spawn_character`) chama, acionada só pelo `PlayerBody`. O `peek_saved_player` acha o jogador salvo por essa premissa, SEM campo no save.
## Este teste VARRE o código (`src/` e `tools/`, só arquivos `.gd`; linha de comentário não conta) atrás de `request_spawn(`: só a definição (`character_module.gd`) e a ponte (`sim_bridge.gd`) podem citá-lo. Um terceiro arquivo
## reprova: ele criaria atores por fora da ponte e quebraria a premissa, o que exige um campo explícito no save (qual ator é o jogador), decisão de formato de save de Arthur.

const SCANNED_ROOTS: Array[String] = ["res://src", "res://tools"]
const NEEDLE: String = "request_spawn("
const DEFINITION_FILE: String = "res://src/sim/character/character_module.gd"
const BRIDGE_FILE: String = "res://src/bridge/sim_bridge.gd"
const SCRIPT_SUFFIX: String = ".gd"
const COMMENT_MARK: String = "#"
const SECOND_CREATOR_MESSAGE: String = "um segundo criador de ator exige um campo explícito no save (decisão de Arthur)"


## Os arquivos `.gd` sob `directory`, em ordem crescente (a varredura nunca depende da ordem do disco).
func _script_files(directory: String) -> Array[String]:
	var found: Array[String] = []
	var access: DirAccess = DirAccess.open(directory)
	assert_not_null(access, "A pasta %s abre." % directory)
	if access == null:
		return found
	for file_name: String in access.get_files():
		if file_name.ends_with(SCRIPT_SUFFIX):
			found.append("%s/%s" % [directory, file_name])
	for sub_directory: String in access.get_directories():
		found.append_array(_script_files("%s/%s" % [directory, sub_directory]))
	found.sort()
	return found


## Os arquivos que citam `request_spawn(` em CÓDIGO (uma linha que não começa com `#`).
func _files_citing_the_creator() -> Array[String]:
	var citing: Array[String] = []
	for root: String in SCANNED_ROOTS:
		for path: String in _script_files(root):
			for line: String in FileAccess.get_file_as_string(path).split("\n"):
				if line.contains(NEEDLE) and not line.strip_edges().begins_with(COMMENT_MARK):
					citing.append(path)
					break
	return citing


func test_only_the_definition_and_the_bridge_create_actors() -> void:
	var citing: Array[String] = _files_citing_the_creator()
	assert_true(citing.has(DEFINITION_FILE), "A varredura achou a definição (senão ela não varre nada): %s." % str(citing))
	assert_true(citing.has(BRIDGE_FILE), "E achou a ponte, o único chamador: %s." % str(citing))
	var intruders: Array[String] = []
	for path: String in citing:
		if path != DEFINITION_FILE and path != BRIDGE_FILE:
			intruders.append(path)
	assert_true(intruders.is_empty(), "%s. Arquivos: %s." % [SECOND_CREATOR_MESSAGE, ", ".join(intruders)])
