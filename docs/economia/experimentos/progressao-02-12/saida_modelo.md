
### 0. Validacao da replica (usos de UMA receita so; numeros ja documentados em balanceamento-venda-02-12.md)

| dificuldade | niveis | documentado | modelo | resultado |
|---|---|---|---|---|
| 20 | 0 a 25 | 228 | 228 | ok |
| 24 | 0 a 25 | 88 | 88 | ok |
| 26 | 0 a 25 | 69 | 69 | ok |
| 30 | 0 a 25 | 50 | 50 | ok |
| 45 | 0 a 25 | 26 | 26 | ok |
| 70 | 0 a 25 | 15 | 15 | ok |
| 45 | 25 a 60 | 1656 | 1656 | ok |
| 70 | 25 a 60 | 124 | 124 | ok |

Replica da regra: **CONFERE**. Pontos para o Profissional (nivel 25): 850; do 25 ao Mestre (nivel 60): 3290.

### 1. Pontos por uso e, entre parenteses, por unidade de metal, em cada nivel (receitas de hoje)

| receita | nivel 0 | nivel 10 | nivel 20 | nivel 25 | nivel 35 | nivel 45 | nivel 55 |
|---|---|---|---|---|---|---|---|
| espada (d20, 3 metal) | 24 (8.0) | 14 (4.7) | 4 (1.3) | 1 (0.3) | 1 (0.3) | 1 (0.3) | 1 (0.3) |
| leve (d45, 4 metal) | 49 (12.2) | 39 (9.8) | 29 (7.2) | 24 (6.0) | 14 (3.5) | 4 (1.0) | 1 (0.2) |
| pesada (d70, 8 metal) | 74 (9.2) | 64 (8.0) | 54 (6.8) | 49 (6.1) | 39 (4.9) | 29 (3.6) | 19 (2.4) |

Quando a dificuldade fica abaixo do nivel o ganho cai a 1 ponto por uso (piso). A espada (d20) rende 4 a 1 pontos por uso do nivel 20 em diante.

### 2. HOJE sem instrutor (espada ate o 25; de 25 a 60 espada e armadura leve, porque a pesada so abre para Mestre) com 40 moedas/dia de outra renda (o limite da linha ilimitada e o caixa, nao o metal)

| suprimento | Aprendiz>Profissional | usos | metal | Profissional>Mestre | usos | metal |
|---|---|---|---|---|---|---|
| ilimitado | 50.5 h (101 d) | 228 | 684 | 43.0 h (86 d) | 1656 | 5221 |
| 12 metal/dia | 50.5 h (101 d) | 228 | 684 | 218.0 h (436 d) | 1656 | 5221 |
| 6 metal/dia | 57.0 h (114 d) | 228 | 684 | 435.5 h (871 d) | 1656 | 5221 |
| 3 metal/dia | 114.0 h (228 d) | 228 | 684 | 870.5 h (1741 d) | 1656 | 5221 |

Sem outra renda o Aprendiz trava em 3 espadas (caixa de 100 e perda de cerca de 18 por espada). Sem a armadura pesada o Mestre exige cerca de 1.656 fabricacoes (a espada e a armadura leve rendem 1 ponto por uso no piso): **na pratica so se chega a Mestre comprando a armadura pesada do instrutor**.

### 3. HOJE com o instrutor da DEC-243 sem limite (compra a leve no nivel 0 por 400 e a pesada no 25 por 1.200; renda de 400/dia so para nao travar)

| suprimento | Aprendiz>Profissional | usos | metal | taxas | Profissional>Mestre | usos | metal |
|---|---|---|---|---|---|---|---|
| ilimitado | 1.5 h (3 d) | 26 | 104 | 400 | 6.0 h (12 d) | 152 | 1024 |
| 12 metal/dia | 4.5 h (9 d) | 26 | 104 | 400 | 41.5 h (83 d) | 129 | 996 |
| 6 metal/dia | 9.0 h (18 d) | 26 | 104 | 400 | 82.5 h (165 d) | 126 | 988 |
| 3 metal/dia | 17.5 h (35 d) | 26 | 104 | 400 | 185.0 h (370 d) | 125 | 988 |

Com metal ilimitado o atalho leva o Aprendiz ao Profissional em 26 fabricacoes: **pagar o instrutor compra o titulo quase sem pratica**, o que Arthur nao quer.

Pontos: Aprendiz>Profissional 580 (hoje 850); Profissional>Mestre 1850 (hoje 3290).

### 4. ESCADA COERENTE: Profissional no nivel 20 e Mestre no 45 (2 numeros em skills.json), mesmas 3 receitas, abrindo no marco (sem instrutor)

| suprimento | Aprendiz>Profissional | usos | metal | Profissional>Mestre | usos | metal | receitas (P>M) |
|---|---|---|---|---|---|---|---|
| ilimitado | 12.5 h (25 d) | 58 | 174 | 5.0 h (10 d) | 152 | 608 | {'leve': 152} |
| 12 metal/dia | 12.5 h (25 d) | 58 | 174 | 25.5 h (51 d) | 152 | 608 | {'leve': 152} |
| 6 metal/dia | 14.5 h (29 d) | 58 | 174 | 51.0 h (102 d) | 152 | 608 | {'leve': 152} |
| 3 metal/dia | 29.0 h (58 d) | 58 | 174 | 101.5 h (203 d) | 152 | 608 | {'leve': 152} |

Onde se gastam os 228 usos da espada hoje: do nivel 0 ao 20 = 58 usos; do 20 ao 25 = 170 usos (a espada de d20 so rende 4 a 1 ponto por uso depois do 20).

### 5. DESENHO Q: limiares 20/45 e menos metal por receita (espada 2, leve 3, pesada 5), sem instrutor, 40 moedas/dia de outra renda

| suprimento | Aprendiz>Profissional | usos | metal | caixa min. | Profissional>Mestre | usos | metal | caixa min. |
|---|---|---|---|---|---|---|---|---|
| ilimitado | 1.5 h (3 d) | 58 | 116 | 100 | 5.0 h (10 d) | 152 | 456 | 100 |
| 12 metal/dia | 5.0 h (10 d) | 58 | 116 | 100 | 19.0 h (38 d) | 152 | 456 | 100 |
| 6 metal/dia | 10.0 h (20 d) | 58 | 116 | 100 | 38.0 h (76 d) | 152 | 456 | 100 |
| 3 metal/dia | 19.5 h (39 d) | 58 | 116 | 100 | 76.0 h (152 d) | 152 | 456 | 100 |

### 6. Metal que cada desenho consome e o suprimento diario que as janelas de Arthur exigem (Aprendiz>Profissional em 10 h = 20 dias de jogo; Profissional>Mestre em 25 h = 50 dias)

| desenho | pontos A>P | usos | metal | pontos/metal | metal/dia p/ 10 h | pontos P>M | usos | metal | pontos/metal | metal/dia p/ 25 h |
|---|---|---|---|---|---|---|---|---|---|---|
| hoje (limiares 25/60, 3 receitas, so marcos) | 850 | 228 | 684 | 1.2 | 34.2 | 3290 | 1656 | 5221 | 0.6 | 104.4 |
| limiares 20/45 | 580 | 58 | 174 | 3.3 | 8.7 | 1850 | 152 | 608 | 3.0 | 12.2 |
| desenho Q (20/45 e metal 2/3/5) | 580 | 58 | 116 | 5.0 | 5.8 | 1850 | 152 | 456 | 4.1 | 9.1 |

Suprimento exigido = metal da rota dividido pelos dias da janela. Quanto metal por dia o mundo consegue entregar ao jogador sem quebrar a economia e o que a mina e a fundicao dos NPCs produzem e consomem sao medidas do E4a e do E4b (estudo da sustentabilidade das cadeias), nao desta conta.

### 7. ROTAS no desenho Q2 (metal 2/2/4) com 6 metal/dia e 40 moedas/dia (tamanho das alavancas = HIPOTESES a calibrar)

| rota | Aprendiz>Profissional | menos tempo | usos | Profissional>Mestre | menos tempo | usos |
|---|---|---|---|---|---|---|
| Pratica convencional (so o desenho Q2) | 10.0 h (20 d) | - | 58 | 25.5 h (51 d) | - | 152 |
| + contratos (1 a cada 2 dias, material do cliente, taxa de 40%) | 8.5 h (17 d) | 15% | 58 | 22.0 h (44 d) | 14% | 152 |
| + instrutor (aula 3 niveis antes do marco + mentoria de 6 usos x1,25) | 7.0 h (14 d) | 30% | 40 | 20.5 h (41 d) | 20% | 113 |
| + descobertas/livros (1 a cada 10 dias, vale 1 nivel de pontos, ate 3) | 9.0 h (18 d) | 10% | 53 | 21.5 h (43 d) | 16% | 129 |
| + novidade (+20 pontos na 1a fabricacao de cada receita) | 9.5 h (19 d) | 5% | 57 | 25.5 h (51 d) | 0% | 152 |
| + marco alternativo (titulo aos 95% com 1 descoberta) | 8.5 h (17 d) | 15% | 48 | 18.0 h (36 d) | 29% | 105 |
| **TUDO junto (planeja bem)** | 5.5 h (11 d) | 45% | 37 | 13.5 h (27 d) | 47% | 91 |

### 8. Nenhuma rota e obrigatoria: tirar UMA alavanca por vez (mesmas hipoteses)

| rota | Aprendiz>Profissional | menos tempo | Profissional>Mestre | menos tempo |
|---|---|---|---|---|
| tudo MENOS contratos | 5.5 h (11 d) | 45% | 15.0 h (30 d) | 41% |
| tudo MENOS instrutor | 6.5 h (13 d) | 35% | 13.5 h (27 d) | 47% |
| tudo MENOS descobertas/livros | 5.5 h (11 d) | 45% | 15.5 h (31 d) | 39% |
| tudo MENOS novidade | 5.5 h (11 d) | 45% | 13.5 h (27 d) | 47% |
| tudo MENOS marco alternativo | 5.5 h (11 d) | 45% | 15.0 h (30 d) | 41% |
| so a pratica (nenhuma alavanca) | 10.0 h (20 d) | 0% | 25.5 h (51 d) | 0% |

### 9. Desenho Q (metal 2/3/5) contra Q2 (metal 2/2/4): metal consumido e suprimento exigido

| desenho | metal A>P | metal/dia p/ 10 h | metal P>M | metal/dia p/ 25 h | receitas P>M |
|---|---|---|---|---|---|
| Q  (2/3/5) | 116 | 5.8 | 456 | 9.1 | {'leve': 152} |
| Q2 (2/2/4) | 116 | 5.8 | 304 | 6.1 | {'leve': 152} |

### 10. Sensibilidade ao suprimento: so a pratica no desenho Q2 (o tempo de oficio por dia mostra que a fabricacao ocupa pouco do dia; o resto e coleta, contratos e deslocamento)

| suprimento | Aprendiz>Profissional | Profissional>Mestre | fabricacao (espada) no dia |
|---|---|---|---|
| 2 metal/dia | 29.0 h (58 d) | 76.0 h (152 d) | 2.5% |
| 3 metal/dia | 19.5 h (39 d) | 51.0 h (102 d) | 3.8% |
| 4 metal/dia | 14.5 h (29 d) | 38.0 h (76 d) | 5.0% |
| 6 metal/dia | 10.0 h (20 d) | 25.5 h (51 d) | 7.5% |
| 9 metal/dia | 6.5 h (13 d) | 17.0 h (34 d) | 11.2% |
| 12 metal/dia | 5.0 h (10 d) | 13.0 h (26 d) | 15.0% |
| ilimitado | 1.5 h (3 d) | 5.0 h (10 d) | - |
