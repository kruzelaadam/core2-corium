# usage: python check_handlers.py Application.bin   (after build_corium.py, needs capstone)
# key handlers get their own address in r0 and the key in r1: a handler that reads r0/r2/r3 before writing it is wrong
import os,struct,subprocess,sys
from capstone import *; from capstone.arm import *
from build_corium import GEN, tool
SY={p[2]:int(p[0],16) for p in (l.split() for l in subprocess.run([tool('nm'),os.path.join(GEN,'corium.elf')],check=True,capture_output=True,text=True).stdout.splitlines()) if len(p)==3}
PASS={'sw_enter','sw_up_long','cd_back','cd_up','k_brg_up','k_brg_down'}      # hand r0 on to the stock handler, checked
f=sys.argv[1]
b=open(f,'rb').read(); B=0x12000; N=B+len(b); m=Cs(CS_ARCH_ARM,CS_MODE_THUMB|CS_MODE_MCLASS); m.detail=True
u=lambda a: struct.unpack_from('<I',b,a-B)[0] if B<=a<=N-4 else 0
R={ARM_REG_R0:0,ARM_REG_R1:1,ARM_REG_R2:2,ARM_REG_R3:3}; memo={}; C={}
def dec(a):
    if a not in C: C[a]=next(m.disasm(b[a-B:a-B+4],a,1),None)
    return C[a]
def live(fn,depth=0):
    """registers r0..r3 read before written, first site"""
    if fn in memo: return memo[fn]
    memo[fn]={}; out={}; q=[(fn,frozenset())]; seen=set()
    while q:
        a,w=q.pop()
        while (a,w) not in seen and B<=a<N:
            seen.add((a,w)); i=dec(a)
            if i is None: break
            mn=i.mnemonic; rd,wr=i.regs_access(); rd={R[x] for x in rd if x in R}; wr={R[x] for x in wr if x in R}
            if mn=='push' or mn in('stm','stmdb') and 'sp' in i.op_str: rd=set()      # saving is not using
            if mn in('eors','subs') and len({o.reg for o in i.operands if o.type==ARM_OP_REG})==1 and all(o.type==ARM_OP_REG for o in i.operands): rd=set()
            if mn=='bl':
                t=i.operands[0].imm; lv=live(t,depth+1) if depth<14 else {}
                rd=set(lv); wr={0,1,2,3}
            if mn=='blx': rd-= {0,1,2,3}; wr={0,1,2,3}
            for r in rd-w: out.setdefault(r,a)
            w=w|frozenset(wr)
            if mn in('b','b.w'): a=i.operands[0].imm; continue
            if i.group(CS_GRP_JUMP) and mn not in('bx','blx') and mn!='bl' and mn[0]=='b': q.append((i.operands[0].imm,w))
            if mn=='bx' or mn=='pop' and 'pc' in i.op_str or mn=='mov' and i.op_str.startswith('pc') or mn.startswith('udf'): break
            a+=i.size
    memo[fn]=out; return out
NM={}
for k,v in SY.items(): NM.setdefault(v&~1,k)
KEYS=0x2CA7F; seen={}; tabs=0
for a in range(0x40000,N-12,4):
    if u(a)!=KEYS: continue
    ref=u(a+8); 
    if not B<=ref<N-8 or ref%4: continue
    t,n=u(ref),b[ref+4-B]
    if not B<=t<N-8*n or t%4 or not 0<n<24: continue
    tabs+=1
    for i in range(n):
        h,k=u(t+8*i),u(t+8*i+4)&255
        if h&1 and B<=h<N: seen.setdefault(h&~1,set()).add(k)
print('key tables',tabs,'handlers',len(seen)); bad=0
for h,k in sorted(seen.items()):
    lv={r:s for r,s in live(h).items() if r in(0,2,3)}
    if lv and h in NM and NM[h] not in PASS: bad+=1; print(hex(h),NM.get(h,'?'),'keys',[hex(x) for x in sorted(k)],{('r%d'%r):hex(s) for r,s in lv.items()})
print('suspicious',bad); sys.exit(bool(bad))
