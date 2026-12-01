import sys, collections
sys.path.insert(0, '/private/tmp/claude-501/-Users-arthurlk-LivingWorld/42f6a974-1a60-4dc8-a2f5-233cb25a262e/scratchpad/missao/liquidez')
from anal import load

D = '/private/tmp/claude-501/-Users-arthurlk-LivingWorld/42f6a974-1a60-4dc8-a2f5-233cb25a262e/scratchpad/missao/liquidez/'
runs = {n: load(D + n + '.out') for n in ('base2', 'c4', 'stub0')}
DAYS = (0, 1, 2, 3, 5, 7, 10, 15, 20, 25, 30)


def bal(d, label, tick):
    for r in d['B']:
        if int(r[0]) == tick and r[1] == label:
            return int(r[2])
    return 0


def vrow(d, tick):
    for r in d['V']:
        if int(r[0]) == tick:
            return r
    return None


def classify(cp):
    if cp.startswith('npc_') and (cp.endswith('guard') or cp.endswith('innkeeper')):
        return 'NPC-posto'
    if cp.startswith('npc_'):
        return 'NPC-outros'
    if cp.startswith('site_'):
        return 'locais'
    if cp.startswith('merchant'):
        return 'comerciantes'
    return cp


def flows(d, day_lo, day_hi):
    agg = collections.defaultdict(int)
    for r in d['F']:
        t = int(r[0])
        day = (t + 23) // 24
        if not (day_lo <= day <= day_hi):
            continue
        m, dr, reason, cp, amt = r[1], r[2], r[3], r[4], int(r[5])
        agg[(m, dr, reason, classify(cp))] += amt
    return agg


for name, d in runs.items():
    print('\n==== %s ====' % name)
    print('dia | saldo A B C | vivos mortos | dinheiro total | conserv ok | bens ok | problemas | locais rodando | postos rodando')
    for day in DAYS:
        t = day * 24
        v = vrow(d, t)
        w = [r for r in d['W'] if int(r[0]) == t][0]
        print('%3d | %5d %5d %5d | %3s %3s | %6s | %s | %s | %s | %s/%s | %s/%s' % (day, bal(d, 'mkt_A', t), bal(d, 'mkt_B', t), bal(d, 'mkt_C', t), v[2], v[3], v[4], v[5], v[6], v[7], w[1], w[2], w[3], w[4]))
    ok = all(r[5] == '1' and r[6] == '1' and r[7] == '0' for r in d['V'])
    print('conservacao/bens/problemas OK em TODAS as amostras:', ok, '| criado/destruido no fim:', d['V'][-1][8], d['V'][-1][9])
    print('estoque do FoodStub (A,B,C) dias 0/5/10/20/30:', [(day, [int(r[2]) for r in d['S'] if int(r[0]) == day * 24]) for day in (0, 5, 10, 20, 30)])
    for day in (0, 10, 30):
        t = day * 24
        rows = [r for r in d['M'] if int(r[0]) == t]
        pr = collections.defaultdict(list)
        for r in rows:
            pr[r[2]].append(int(r[6]))
        stock = {(r[1], r[2]): int(r[3]) for r in rows}
        print('  dia %2d preco tabela min-max por bem: %s | metal A/B/C=%s/%s/%s madeira A/B/C=%s/%s/%s' % (day, {g: (min(v), max(v)) for g, v in sorted(pr.items())}, stock.get(('A', 'metal')), stock.get(('B', 'metal')), stock.get(('C', 'metal')), stock.get(('A', 'wood')), stock.get(('B', 'wood')), stock.get(('C', 'wood'))))

d = runs['base2']
print('\n==== BASE: fluxos por mercado e categoria ====')
for (lo, hi, label) in ((10, 10, 'DIA 10'), (30, 30, 'DIA 30'), (1, 10, 'dias 1-10'), (11, 30, 'dias 11-30'), (1, 30, 'dias 1-30')):
    agg = flows(d, lo, hi)
    print('-- %s' % label)
    for m in 'ABC':
        ent = {k[3] + '/' + k[2]: v for k, v in agg.items() if k[0] == m and k[1] == 'in'}
        sai = {k[3] + '/' + k[2]: v for k, v in agg.items() if k[0] == m and k[1] == 'out'}
        print('  %s ENTRA %5d %s' % (m, sum(ent.values()), dict(sorted(ent.items(), key=lambda kv: -kv[1]))))
        print('  %s SAI   %5d %s' % (m, sum(sai.values()), dict(sorted(sai.items(), key=lambda kv: -kv[1]))))

print('\n==== BASE: concentracao do dinheiro ====')
for day in (0, 10, 30):
    t = day * 24
    tot = int(vrow(d, t)[4])
    rows = [r for r in d['D'] if int(r[0]) == t]
    posto = sum(int(r[4]) for r in rows if r[2] in ('guard', 'innkeeper'))
    npc_other = sum(int(r[4]) for r in rows if r[2] not in ('guard', 'innkeeper'))
    merch = sum(int(r[2]) for r in d['B'] if int(r[0]) == t and r[1].startswith('merchant'))
    sites = sum(int(r[2]) for r in d['B'] if int(r[0]) == t and r[1].startswith('site_'))
    mk = sum(bal(d, 'mkt_' + m, t) for m in 'ABC')
    print('dia %2d total %d | NPC de posto (guarda+estalajadeiro, 30) %d (%.0f%%) | outros NPC (102) %d (%.0f%%) | comerciantes (6) %d | locais (14) %d | mercados %d (%.0f%%)' % (day, tot, posto, 100.0 * posto / tot, npc_other, 100.0 * npc_other / tot, merch, sites, mk, 100.0 * mk / tot))
    print('   maiores saldos:', [(r[3], int(r[4])) for r in d['T'] if int(r[0]) == t][:6])

print('\n==== antes/depois por mercado (saldo e folha dos postos paga por mercado nos dias 1-30) ====')
for name in ('base2', 'c4', 'stub0'):
    agg = flows(runs[name], 1, 30)
    pay = {m: sum(v for k, v in agg.items() if k[0] == m and k[1] == 'out' and k[2] == 'salary') for m in 'ABC'}
    nin = {m: sum(v for k, v in agg.items() if k[0] == m and k[1] == 'in' and k[2] == 'trade') for m in 'ABC'}
    nout = {m: sum(v for k, v in agg.items() if k[0] == m and k[1] == 'out' and k[2] == 'trade') for m in 'ABC'}
    print(name, 'folha dos postos paga:', pay, '| total', sum(pay.values()), '| comercio entra:', nin, 'sai:', nout)

print('\n==== CONTRATO 5: quantas vendas o mercado aguenta (saldo / pagamento, sem repor nada) ====')
P50 = (30, 100, 175)
P60 = (36, 120, 210)
for name in ('base2', 'c4', 'stub0'):
    d = runs[name]
    for day in (0, 5, 10, 30):
        t = day * 24
        out = []
        for m in 'ABC':
            b = bal(d, 'mkt_' + m, t)
            out.append('%s saldo %4d: 50%%->%s | 60%%->%s' % (m, b, '/'.join(str(b // p) for p in P50), '/'.join(str(b // p) for p in P60)))
        print('%-5s dia %2d (vendas de 30/100/175 e de 36/120/210) %s' % (name, day, ' || '.join(out)))
print('Dias ate zerar a 6 vendas por dia (3 por hora real a velocidade 1; 1 dia simulado = 30 min reais) de 100 moedas, parte do saldo do dia 0, com a folha NOMINAL dos postos (A 336, B 192, C 192 por dia; com C4: 154, 88, 88):')
for lab, drain in (('base', {'A': 336, 'B': 192, 'C': 192}), ('c4', {'A': 154, 'B': 88, 'C': 88})):
    for rate, price in ((0, 0), (6, 30), (6, 100), (6, 175)):
        print('  %s vendas/dia %d x %d: %s' % (lab, rate, price, {m: round(3000.0 / (drain[m] + rate * price), 1) for m in 'ABC'}))
