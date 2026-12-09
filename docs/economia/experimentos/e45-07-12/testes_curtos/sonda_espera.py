"""Acrescenta, numa CÓPIA descartável do jogador roteirizado, a anotação do motivo de cada espera. Só lê o jogo.

Uso: python3 -I -B sonda_espera.py CAMINHO/medir_jogador.gd
"""
import sys

CHAMADA_ANTES = '\t_add("esperas")\n\t_pass(WAIT_MINUTES, "esperar")\n\n\nfunc _step_coletor() -> void:'
CHAMADA_DEPOIS = '\t_add("esperas")\n\t_add("espera_por_" + _motivo_da_espera())\n\t_pass(WAIT_MINUTES, "esperar")\n\n\nfunc _step_coletor() -> void:'

FUNCAO = '''

## Sonda (só lê): por que o coletor vai esperar. Ordem: ferramenta, comprador (teto de estoque ou dinheiro), nó,
## mochila; o que sobra é decisão do roteiro (havia comprador, recurso e espaço).
func _motivo_da_espera() -> String:
	if _held("tool") == 0:
		return "sem_ferramenta"
	var stocks: Dictionary[String, int] = {}
	for node: BridgePlayerGatheringReplies.GatherNodeEntry in _game.bridge().peek_gather_nodes().nodes:
		stocks[node.good_id] = node.stock
	var com_teto: bool = false
	var com_caixa: bool = false
	var com_no: bool = false
	var com_mochila: bool = false
	for good: String in NODE_SPOTS:
		var lote: int = int(_nodes_data[good]["yield_units"])
		var folga_teto: int = 0
		var folga: int = 0
		for settlement: String in SETTLEMENTS:
			var row: Dictionary = _row(settlement, good)
			if row.is_empty():
				continue
			var cap: int = floori(float(int(row["target_stock"]) * _cap_bp.get("%s:%s" % [settlement, good], 10000)) / 10000.0)
			folga_teto = maxi(folga_teto, cap - int(row["stock"]))
			folga = maxi(folga, _room(settlement, good))
		if folga_teto - _held(good) < lote:
			continue
		com_teto = true
		if folga - _held(good) < lote:
			continue
		com_caixa = true
		if int(stocks.get(good, 0)) < lote:
			continue
		com_no = true
		if floori(float(_free_weight()) / _weights[good]) < lote:
			continue
		com_mochila = true
	if not com_teto:
		return "sem_comprador_estoque_no_teto"
	if not com_caixa:
		return "sem_comprador_sem_dinheiro"
	if not com_no:
		return "recurso_esgotado"
	if not com_mochila:
		return "mochila_cheia"
	return "roteiro_nao_escolheu"
'''

caminho = sys.argv[1]
texto = open(caminho, encoding="utf-8").read()
assert texto.count(CHAMADA_ANTES) == 1, "ponto de inserção não encontrado"
texto = texto.replace(CHAMADA_ANTES, CHAMADA_DEPOIS) + FUNCAO
open(caminho, "w", encoding="utf-8").write(texto)
print("sonda aplicada em", caminho)
