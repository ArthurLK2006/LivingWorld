# ART-15c: armadura leve de bronze em peças (14/12/2026)

## O que entra

- `assets/characters/lwae/armaduras/bronze_leve_mulher/` e `bronze_leve_homem/`: `torso_arms`, `legs` e `boots` (65 ossos, uma superfície, cor por
  vértice). A leve não tem elmo, então leva cabelo: a mulher usa o da guerreira; o do homem é `homem/hair.glb`. Linhas novas em `conjuntos.json`.
- `boots.ground.json` das botas de bronze, leve e pesada, gerados por `tools/assets/measure_ground_contacts.gd`, para quem ligar a trava de chão.

## Aceite

- Mulher: leve de bronze aceita por Arthur em 10/12, sem mudança.
- Homem: refeita em 14/12 a partir do corte da pesada dele (peito reto, saia até o joelho, correias cruzadas) e aceita por Arthur em 14/12.

## Tamanho (aceito por Arthur em 15/12)

A pasta `armaduras/` passa a 14.357.406 bytes em 45 arquivos (13,7 MiB; o teste conta também os `.import`: 14.406.210), cerca de 2 MiB a mais. Passava do
teto de 12 MiB aceito para a ART-15a, então perguntei a Arthur: "Publico a leve de bronze, subindo o teto das armaduras de 12 para 14 MiB?". Resposta
dele, por escrito: "Sim, publicar". O teto do teste passa a 14 MiB (14.680.064 bytes), só para as armaduras; não é o limite da biblioteca artística.
O teto de 20 MiB (`test_character_assets`, só os ativos da Quaternius, 18,6 MiB) não muda.

## Verificações

- Nove arquivos de teste de personagem (79 testes, 3.044 asserções): todos passam, inclusive o teto de 14 MiB e a conferência do manifesto.
- `check_gdscript_warnings` (968 scripts), `check_architecture`, `check_input_keys`, `check_literal_text`, `validate_data` e `check_content_ids`: sem falhas.
- A suíte completa (integração e soak) não rodou aqui; fica para o CI do PR.

## Limites

- Vista só em renderizações do Blender, não na janela da Godot.
- O dourado da leve é mais apagado que o da pesada, nas duas versões.
