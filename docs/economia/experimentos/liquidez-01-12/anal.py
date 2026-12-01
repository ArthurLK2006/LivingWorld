import sys, collections
def load(path):
    d=collections.defaultdict(list)
    for l in open(path):
        l=l.rstrip('\n')
        if len(l)>2 and l[1]=='|' and l[0] in 'VBFXMTDSW':
            d[l[0]].append(l.split('|')[1:])
    return d
def bal(d, label):
    return {int(r[0]):int(r[2]) for r in d['B'] if r[1]==label}
if __name__=='__main__':
    d=load(sys.argv[1])
    print('V rows',len(d['V']),'F',len(d['F']),'X',len(d['X']),'B',len(d['B']))
    A=bal(d,'mkt_A');B=bal(d,'mkt_B');C=bal(d,'mkt_C')
    print('dia | mkt_A mkt_B mkt_C (saldo no fim do dia)')
    for t in sorted(A):
        if t%24==0:
            print(t//24, A[t],B[t],C[t])
