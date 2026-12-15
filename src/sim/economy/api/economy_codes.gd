class_name EconomyCodes
extends RefCounted
## Códigos de erro da economia (`Result.code`): todos com prefixo `ECON_` (docs/modules/economy.md, seção 10). Cada tarefa acrescenta os seus; aqui só os do cadastro de
## donos, do `Ledger`, dos bens e do save (LW-088 e LW-089). O `npc` e a ponte comparam o código com estas constantes, nunca com texto solto.

const UNKNOWN_OWNER: String = "ECON_UNKNOWN_OWNER"
const OWNER_CLOSED: String = "ECON_OWNER_CLOSED"
const BAD_AMOUNT: String = "ECON_BAD_AMOUNT"
const INSUFFICIENT_FUNDS: String = "ECON_INSUFFICIENT_FUNDS"
const UNKNOWN_GOOD: String = "ECON_UNKNOWN_GOOD"
const BAD_QUANTITY: String = "ECON_BAD_QUANTITY"
const INSUFFICIENT_GOODS: String = "ECON_INSUFFICIENT_GOODS"
const CAPACITY_EXCEEDED: String = "ECON_CAPACITY_EXCEEDED"
const UNKNOWN_MARKET: String = "ECON_UNKNOWN_MARKET"
const INSUFFICIENT_STOCK: String = "ECON_INSUFFICIENT_STOCK"
const MARKET_NO_FUNDS: String = "ECON_MARKET_NO_FUNDS"
const MARKET_FULL: String = "ECON_MARKET_FULL"
const TRADE_BANNED: String = "ECON_TRADE_BANNED"
const DATA_INVALID: String = "ECON_DATA_INVALID"
## O bem existe, mas não é de consumo do NPC (não tem `need_id`): `request_consume` o recusa. E `request_use_household_good` o usa para o que não é bem de casa (DEC-248).
const NOT_CONSUMABLE: String = "ECON_NOT_CONSUMABLE"
## Comando de depuração chamado fora do build de desenvolvimento (mesmo padrão do `NPC_DEV_ONLY`).
const DEV_ONLY: String = "ECON_DEV_ONLY"
const INVALID_SAVE: String = "ECON_INVALID_SAVE"
## Save de uma versão com menos bens negociados do que os dados atuais (os dados ganharam bens depois dele): recusado sem alterar nada, nem o jogo em andamento nem o arquivo. O `app` mostra uma frase fixa ao jogador (`ui.save.goods_changed`).
const SAVE_GOODS_CHANGED: String = "ECON_SAVE_GOODS_CHANGED"
## Contrato (LW-096): objetivo impossível (local ou destino que não existe, quantidade ou minutos fora da faixa, prazo que já passou, tipo que o comando não posta), contrato que não existe e contrato que não está aberto.
const CONTRACT_IMPOSSIBLE: String = "ECON_CONTRACT_IMPOSSIBLE"
const UNKNOWN_CONTRACT: String = "ECON_UNKNOWN_CONTRACT"
const CONTRACT_NOT_OPEN: String = "ECON_CONTRACT_NOT_OPEN"
## "Um trabalho, um pagamento" (DEC-151): o trabalhador já está atribuído ao local de trabalho do turno, que o paga pela folha.
const WORKER_ALREADY_ASSIGNED: String = "ECON_WORKER_ALREADY_ASSIGNED"
## Caravana (LW-098d1; 9.8): o comerciante já tem uma; não há caminho aberto (origem igual ao destino, sem a porta de rotas do `world` ou sem os parâmetros da caravana: o MESMO código nos três casos); o dono não é do tipo `merchant` (Q2).
const CARAVAN_BUSY: String = "ECON_CARAVAN_BUSY"
const NO_ROUTE: String = "ECON_NO_ROUTE"
const TRADER_NOT_ALLOWED: String = "ECON_TRADER_NOT_ALLOWED"
## Coleta (LW-160b2; 18.10): o nó de recurso não consta de `resource_nodes.json` (`ResourceNodes.open_if_needed` e `materialize`, `peek_resource_node`).
const UNKNOWN_NODE: String = "ECON_UNKNOWN_NODE"
## Os comandos da coleta do jogador (LW-160c2; 18.10): não é o jogador, ele já tem atividade, falta a ferramenta, o nó está vazio, patamar desconhecido, não há atividade para terminar e ainda não deu o tempo.
const NOT_GATHERER: String = "ECON_NOT_GATHERER"
const ACTIVITY_BUSY: String = "ECON_ACTIVITY_BUSY"
const TOOL_MISSING: String = "ECON_TOOL_MISSING"
## A ferramenta por tipo e nível (contrato 18.14, R8): o dono tem bem do tipo que o nó pede, mas o de MAIOR nível está abaixo do nível mínimo do nó. Fica na mesma etapa de `ECON_TOOL_MISSING` (a 4ª recusa da partida).
const TOOL_LEVEL_TOO_LOW: String = "ECON_TOOL_LEVEL_TOO_LOW"
const NODE_EMPTY: String = "ECON_NODE_EMPTY"
const BAD_TIER: String = "ECON_BAD_TIER"
const NO_ACTIVITY: String = "ECON_NO_ACTIVITY"
const ACTIVITY_NOT_DONE: String = "ECON_ACTIVITY_NOT_DONE"
## A forja (LW-148 T2a; 18.3): o bem não consta de `forgeable_goods.json` para o tipo do dono, ou o tipo do dono não forja nada (`request_forge_goods`; o `ECON_BAD_QUANTITY` e as falhas de bens já existem).
const NOT_FORGEABLE: String = "ECON_NOT_FORGEABLE"
## A duração da sessão de produção (LW-148 T2b; 18.11; o nome vem da 18.4): `duration_minutes` menor que 1.
const BAD_DURATION: String = "ECON_BAD_DURATION"
## A sessão de produção do jogador (LW-148 T2b; 18.11): a porta de entrega do item não está ligada (ou não deu resposta válida ao `can_deliver`: nada muda e a sessão fica); a conclusão falhou na destruição do material e FOI DESFEITA (a sessão fica); e a FALHA DE INTEGRIDADE (a destruição e o desfazer falharam, ou o `deliver` não devolveu resultado utilizável: a sessão é encerrada e a fabricação fica bloqueada até o jogo ser reaberto).
const NO_DELIVERY: String = "ECON_NO_DELIVERY"
const FORGE_FAILED: String = "ECON_FORGE_FAILED"
const INTEGRITY_FAULT: String = "ECON_INTEGRITY_FAULT"
## A venda de equipamento (LW-148c C5-T3; 18.12): a porta de venda não está ligada (`set_item_sale_port`); a venda falhou e NADA ficou pela metade (o `can_take` sem resposta válida, o pagamento que não se fez, ou o `take` que falhou e o pagamento foi DESFEITO); e o valor da peça menor que 1 (o nome vem da 18.5). A falha de INTEGRIDADE da venda é o `ECON_INTEGRITY_FAULT` acima, o mesmo da forja.
const NO_SALE_PORT: String = "ECON_NO_SALE_PORT"
const SELL_FAILED: String = "ECON_SELL_FAILED"
const BAD_VALUE: String = "ECON_BAD_VALUE"
