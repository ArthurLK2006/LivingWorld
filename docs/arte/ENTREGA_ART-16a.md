# ART-16a: clipes de coleta, cortar madeira e minerar (16/12/2026)

## O que entra

- `assets/characters/lwae/animacoes/gather_chop.glb` (clipe `Gather_Chop`, 1,2 s, 37 quadros) e `gather_mine.glb` (`Gather_Mine`, 1,3 s, 40 quadros): 30 quadros por segundo, laço fechado (o último quadro é o primeiro), esqueleto de 65 ossos e as trilhas do `UAL1_Armed_Subset.glb` (rotação de todo osso, translação de `root` e `pelvis`), sem malha. Uma volta do laço é um golpe, com a ferramenta de duas mãos presa como a espada larga (`espada_larga.attach.json`).
- `assets/characters/quaternius/animations/gather_states.json`, ao lado do `armed_states.json`: versão 1, FECHADO, `version` e `actions` (id -> ação). Cada ação traz, todos obrigatórios e sem campo extra, `file` (`res://...glb`), `clip` (nome da animação), `loop` (`true`: um golpe por volta) e `contact_s` (instante do golpe ou da pegada, em segundos desde o começo do clipe; maior que 0 e menor que o comprimento). Ids: `gather_chop`, `gather_mine` e `gather_pick`, que é o `PickUp_Table` já existente (`UAL1_Standard_Subset.glb`), sem arte nova.
- O formato é PROPOSTA: não há leitor ainda; ele nasce com a ligação do Maestro, que pode renomear os campos. Para ligar: `add_clips({chave: {"path": file, "name": clip, "loop": loop}})` sem `options` (recebe a trava de chão do `build`) e `play(chave)` enquanto a coleta dura; a unidade se cumpre em `contact_s` de cada volta. O clipe não depende do id da ferramenta.

## Aceite

Arthur aceitou os dois clipes em 16/12/2026 ("Aceitar os dois"), vendo as tiras de quadros (de lado e de três quartos) com o machado e a picareta de pedra.

## Medido (guerreira, montador e `CharacterRetarget` reais, Godot sem janela)

- `contact_s`: `gather_chop` 0,4667 s (quadro 14) e `gather_mine` 0,5000 s (quadro 15), o instante em que o gume e a ponta chegam ao alvo. `gather_pick` 0,25 s [HIP]: a mão esquerda no ponto mais baixo e mais à frente do `PickUp_Table` (0,86 m e 0,48 m, entre 0,233 e 0,267 s), antes de subir com o objeto.
- Alcance no golpe, a partir do centro dos pés: o gume do machado a 1,17 m à frente e 1,04 m de altura; a ponta da picareta a 0,99 m e 1,28 m (peito).
- Punho, com machado e picareta de pedra e de bronze: o eixo do cabo a 0,0 mm do centro do oco e a 10° do eixo do punho.
- Chão, pelo `add_clips` real lendo este `gather_states.json`, a 60 amostras por segundo: sem a trava a sola desce a -1,53 cm no golpe e a -1,97 cm no pegar; com os contatos da guerreira fica entre -0,58 e -0,05 cm nos três.

## Limites

- Só a guerreira, com machado e picareta de pedra e de bronze, foi medida; o ferro e o aço usam a mesma matriz de encaixe, sem medição própria; outro corpo pede a prova de novo.
- O tronco e o bloco das tiras eram só referência: a posição do alvo no jogo é do Maestro (o machado espera o tronco à frente, a picareta o alvo à altura do peito).
- Machado e picareta (GLB e `.attach.json`) NÃO entram aqui: só os ícones estão aceitos para publicação. Nada está ligado ao jogo; leitor e driver são do Maestro.
- Tamanho: `animacoes/` 149.084 bytes em 2 arquivos; os ativos da Quaternius passam de 19.593.386 para 19.593.910 bytes (teto de 20 MiB, folga de 1.377.610).
