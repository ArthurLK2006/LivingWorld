# Testes de interface que o piloto altera: a tabela para a pergunta única a Arthur (16/12)

Pronto para o Maestro juntar à tabela dos 48 testes do #417 e à lista do ganho 16 (7, que só valem na cópia J e não vão ao `main`). Decisão do Maestro (16/12): nenhum PR agora; ele pede os PRs quando o piloto for à integração, e até lá ninguém mexe nos testes da interface. Não é aceite, nem teste obrigatório.

## O que acontece

O piloto (#396 a #417) muda dois dados que testes de interface têm escritos no código: a madeira passa a pedir MACHADO (`axe_stone`) em vez do bem genérico `tool`, e o jogo passa de 10 para 21 bens (o primeiro da lista deixa de ser o pão e passa a ser `axe_bronze`). Juntados os dois, 23 testes falham, sem defeito no jogo. Eles não estão no `main`: estão em PRs de interface em rascunho (#371, #372, #407 e #418 para a coleta; #420 para o mercado) e numa cópia local da demonstração.

## Pergunta a Arthur, em palavras simples

Posso mudar só a montagem desses testes (a ferramenta que o jogador recebe e de onde vêm a quantidade e o primeiro bem da lista), para valerem com os dados de hoje E com os do piloto, sem tirar nenhuma verificação? Alternativa: deixar como estão e escrever o machado e o 21 no PR do piloto, depois que a interface entrar no `main`; isso só vale depois do piloto e se refaz a cada bem novo.

## A tabela (antes, depois, motivo)

| Arquivo (onde está) | Testes | Antes, com os dados do piloto | Depois |
|---|---|---|---|
| `test_gather2_view.gd` (PRs da coleta B: #371, #372, #407, #418) | 15 dos 16 (os que iniciam a coleta) | a coleta de madeira era recusada por falta de machado; a primeira asserção ("A tecla perto do bosque inicia a coleta.") falhava e arrastava as seguintes | passam; a montagem dá `axe_stone` se o bem existe nos dados e `tool` se não (auxiliar `_wood_tool()`); as asserções são as mesmas |
| `test_market2_view.gd` (#420) | 6 dos 18 | contavam 10 linhas e esperavam o pão como primeira linha; com 21 bens, 21 linhas e `axe_bronze` em primeiro | passam; a quantidade e o primeiro bem vêm do `goods.json` (menor `good_id`, a ordem das linhas), não da tela nem da ponte |
| `test_demo_activity_clips.gd` (só na cópia local da demonstração, sem push) | 2 dos 3 | a coleta do bosque era recusada por falta de machado; o clipe ficava na postura parada | o mesmo auxiliar `_wood_tool()` (3 trechos: duas constantes, o auxiliar e as duas chamadas) |

Os 15 da coleta: `the_bar_only_exists_while_gathering_and_follows_the_progress`, `the_bar_sits_above_the_resource_on_screen`, `the_part_done_so_far_shows_beside_the_bar_and_leaves_with_it`, `delivery_happens_once_and_only_what_came_in_floats_up`, `minute_by_minute_what_floats_up_is_exactly_what_entered`, `when_less_comes_in_than_announced_it_says_how_much_stayed`, `the_stop_button_cancels_in_the_simulation_and_says_so`, `what_entered_the_backpack_by_the_time_of_stopping_floats_up`, `walking_away_says_the_gathering_stopped`, `a_refused_delivery_stays_on_screen_while_the_gathering_is_pending`, `the_stop_button_is_gone_and_sends_nothing_while_the_game_is_paused`, `a_delivery_made_by_the_key_still_floats_up`, `a_refusal_found_on_the_first_read_stays_on_screen`, `each_unit_that_enters_the_backpack_while_gathering_floats_up`, `what_entered_just_before_the_end_still_floats_up_with_the_rest`.

Os 6 do mercado: `open_shows_what_the_bridge_says_and_no_text_of_a_missing_key`, `choosing_a_row_by_click_or_enter_changes_the_order_and_only_passing_the_focus_does_not`, `buying_sends_one_request_and_shows_the_answer_the_money_and_what_the_player_now_carries`, `selling_from_the_right_list_sends_a_sell_request_and_selling_it_all_keeps_a_sale_order_turned_off`, `a_reading_that_fails_after_a_good_one_leaves_no_row_no_empty_phrase_and_no_tab_path_to_a_freed_row`, `it_refreshes_by_itself_every_second_and_keeps_the_choice_and_the_focus`.

Os 2 da animação: `gathering_plays_pick_up_until_she_walks_or_cancels` e `the_clip_stops_when_the_time_of_the_gathering_is_over`.

## Verificações (sem janela, 16/12)

- Dados de hoje (as bases `ux-coleta-b` e `ux-mercado-b`): a coleta passa inteira, 16 de 16 (178 asserções); o mercado, 18 de 18 (379).
- Dados do piloto (cópia J: visual B + #417): os três arquivos passam, 37 de 37 (736 asserções); antes, 23 falhavam.
- Defeitos plantados de propósito no mercado, cada um desfeito depois: o modelo esquece a última linha de bem, 5 dos 18 falham; a tela escolhe a segunda linha ao abrir, 2 dos 18 falham.
- Varredura de avisos do GDScript nas duas pastas de teste: zero.
- Revisão independente (agente `revisor`, contexto novo, só leitura): nada que bloqueie. Observações menores, aceitas: o auxiliar da coleta decide por "o machado de pedra existe nos dados" e não pelo requisito do nó (falha alto se divergirem); no mercado, o `goods.json` inteiro faz o papel de "bens que o mercado A negocia" (coincidem hoje; um bem novo que o A não negocie quebraria o teste com falha ruidosa, nunca passa falso, e a fonte passaria a ser o `market_targets.json` do povoado).
- Não verificado: a bateria completa desses ramos (vale o CI do GitHub no head exato quando os PRs forem abertos).

## Onde está pronto (só local, nada empurrado)

- Coleta: ramo local `eco-ui-testes-coleta`, 1 commit (+9 −1 linhas, 1 arquivo) sobre `origin/ux-coleta-b`. O arquivo de teste é idêntico em `ux-coleta`, `ux-oficina` e `ux-oficina-b`, então a mesma mudança serve a todos.
- Mercado: ramo local `eco-ui-testes-mercado`, 1 commit (+23 −9 linhas, 1 arquivo) sobre `origin/ux-mercado-b`.
- Animação: 3 trechos de poucas linhas na cópia local do Maestro, que o Maestro aplica depois do aceite.
- Quando o Maestro pedir: empurrar cada ramo e abrir RASCUNHO com a base no ramo de interface correspondente, marcado "Aguarda aprovação de Arthur (teste alterado)" e com a pergunta acima.
