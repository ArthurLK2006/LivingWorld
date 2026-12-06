Combate do jogador (módulo `presentation`; contrato em `docs/modules/presentation.md`).

Implementado (LW-151 C-4a, rascunho): `combat_input_rules.gd` (`CombatInputRules`, regras puras do clique esquerdo, do Esc e das teclas 1 a 4 sobre a leitura do HUD) e `training_dummy_view.gd` (`TrainingDummyView`, o boneco de treino provisório: de pé, selecionado, ferido, caído; `pick` por raio contra uma cápsula, sem física). Só apresentação: a regra do combate é do módulo `combat`; o botão direito é só da câmera. O controlador que liga a entrada à ponte é a C-4b.
