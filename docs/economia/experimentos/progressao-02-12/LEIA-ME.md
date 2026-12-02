# Modelo analítico da progressão profissional (02/12/2026)

`modelo_progressao.py` (Python 3, só biblioteca padrão; não usa o Godot e não altera o jogo) replica a regra de habilidade de `src/sim/character/skills/skill_rule.gd` com os parâmetros de `data/character/skills.json` e simula, dia a dia, quantas horas de jogo a 1x levam as fases Aprendiz>Profissional e Profissional>Mestre da habilidade `forging`, sob um suprimento diário de metal. A saída completa (tabelas 0 a 10) está em `saida_modelo.md`.

- **Rodar:** `python3 docs/economia/experimentos/progressao-02-12/modelo_progressao.py`.
- **Dado real do jogo:** a regra da habilidade, as receitas, os valores dos itens, a recompra (50%) e a escala do relógio (1,25 s reais por minuto de jogo, o padrão do jogo).
- **Hipóteses a calibrar** (marcadas nas saídas): suprimento S, renda extra G, contratos, instrutor e mentoria, livros, bônus de novidade, marco, `overhead_s` (20 s por fabricação), `oficio_frac` (metade do dia em oficina) e o preço do metal fixo em 16.
- **Revisão independente (02/12/2026):** CONFERE COM AJUSTES (ajustes aplicados). A réplica bate com a regra em 2.709 estados e nos oito números já documentados; os dados batem com os arquivos reais.
- Proposta que usa o modelo: `docs/economia/proposta-progressao-hibrida-02-12.md`.
