#!/bin/sh
# E4b: junta todas as tabelas em `saida/alt_tabelas.md` (rodar depois de `converter_alt.py` de todas as rodadas).
cd "$(dirname "$0")"
R=resumir_alt.py
{
echo "# E4b: tabelas (geradas por relatorio_alt.sh)"
echo; echo "## Fase 1: semente 1, 60 dias, sem jogador (S1 a S4)"
python3 $R saida fase1 alt_R0_s1 alt_A_s1 alt_B_s1 alt_AB_s1 alt_ABD_s1 alt_ABDE_s1 alt_ABDEF_s1 alt_ABF_s1 alt_ABFG_s1 alt_ABDEFG_s1 alt_ABDEcFG_s1
echo; echo "## Fase 1: efeitos colaterais"
python3 $R saida efeitos alt_R0_s1 alt_A_s1 alt_B_s1 alt_AB_s1 alt_ABDE_s1 alt_ABDEF_s1 alt_ABF_s1 alt_ABFG_s1 alt_ABDEFG_s1 alt_ABDEcFG_s1
echo; echo "## Fase 2 (S5): resposta à demanda do jogador, 30 dias"
python3 $R saida demanda alt_R0_n3 alt_R0_n6 alt_R0_n9 alt_ABFG_n3 alt_ABFG_n6 alt_ABFG_n9 alt_ABDEFG_n6 alt_ABDEcFG_n6
echo; echo "## Fase 2 (S6): pulso (6/dia nos dias 10 a 30, depois 0 até o dia 60)"
python3 $R saida pulso alt_R0_pulso alt_ABFG_pulso
echo; echo "## Fase 3: outras sementes e choque do minério (S1 a S4)"
python3 $R saida fase1 alt_R0_s7 alt_ABFG_s7 alt_R0_s12345 alt_ABFG_s12345 sist_a_ore alt_ABFG_oremeio
python3 $R saida efeitos alt_R0_s7 alt_ABFG_s7 alt_R0_s12345 alt_ABFG_s12345 sist_a_ore alt_ABFG_oremeio | sed -n '1,8p'
echo; echo "## S7: conservação e determinismo"
python3 $R saida conserv alt_R0_s1 alt_A_s1 alt_B_s1 alt_AB_s1 alt_ABDE_s1 alt_ABDEF_s1 alt_ABF_s1 alt_ABFG_s1 alt_ABDEFG_s1 alt_ABDEcFG_s1 alt_R0_n3 alt_R0_n6 alt_R0_n9 alt_R0_pulso alt_ABFG_n3 alt_ABFG_n6 alt_ABFG_n9 alt_ABFG_pulso alt_R0_s7 alt_R0_s12345 alt_ABFG_s7 alt_ABFG_s12345 alt_ABFG_oremeio alt_ABFG_s1_rep alt_R0_s1_final alt_ABDEFG_n6 alt_ABDEcFG_n6
python3 $R saida igual alt_ABFG_s1 alt_ABFG_s1_rep
python3 $R saida igual alt_R0_s1 alt_R0_s1_final
python3 $R saida igual alt_AB_s1 alt_ABD_s1
} > saida/alt_tabelas.md 2>&1
