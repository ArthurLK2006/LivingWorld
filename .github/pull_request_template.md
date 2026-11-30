## Resumo
<!-- 1 a 3 linhas: o que muda e por quê -->

## Escopo
- Tarefa e classe de risco (1 a 4):
- Arquivos (só os autorizados; `git diff --stat`):

## Evidências (ficam aqui, não no chat)
- CI (execução e resultado):
- Verificações locais (comando e resultado real):
- Revisão independente, quando o risco pedir (achados e como foram tratados):

## Custo, riscos e reversão
- Custo adicional: nenhum / <descreva e peça aprovação antes>
- Riscos e o que NÃO foi verificado:
- Como reverter:

## Saúde da arquitetura (uma linha cada; `n/a` vale)
- Quem é o dono de cada informação nova? (um dono por dado; `check_architecture`):
- Quais módulos são afetados? (só por porta, eventos tipados e comandos públicos; `check_architecture`):
- Dá para ampliar por dados sem mexer na lógica central? (`check_content_ids`, `tools/validate_data`):
- Funciona isolado e integrado? (teste do módulo e jogo montado):
- Salvar, economia e determinismo continuam corretos? (guarda de hash, conservação diária, jogo novo igual):
- Há impacto de desempenho mensurável? (só se mexe em laço por passo ou no save: `tools/measure_economy`, soak):
- A documentação reflete a implementação? (a linha "Estado" que o PR tocou):

## Autorrevisão (AGENTS.md, seção 11)
- [ ] Só os arquivos do escopo; nenhum arquivo protegido tocado sem autorização
- [ ] Nenhum teste removido, desativado ou enfraquecido
- [ ] `check_all` executado de verdade (no CI e/ou local)
- [ ] Sem dependência, serviço, segredo ou ação de terceiros novos
- [ ] Documentação e contratos atualizados, se afetados
- [ ] Integração: ordem expressa de Arthur (classe 4 ou arquivo protegido) ou as 6 condições da seção 14.2 do AGENTS.md (classes 1 a 3)
