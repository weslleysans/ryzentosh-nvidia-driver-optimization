#!/usr/bin/env python3
"""Remove os binds <flat-namespace> weak-import de _nvk_* de uma dylib x86_64 (copia). Uso: unflat.py entrada saida"""
import struct,sys,shutil
src,dst=sys.argv[1:3]
shutil.copyfile(src,dst)
f=open(dst,'r+b'); d=bytearray(f.read())
magic,ct,cs,ft,ncmds,szc,flags,_=struct.unpack_from('<8I',d,0)
off=32; di=None
for _ in range(ncmds):
    cmd,sz=struct.unpack_from('<2I',d,off)
    if cmd in (0x22,0x80000022): di=off
    off+=sz
cmd,sz,roff,rsz,boff,bsz,woff,wsz,loff,lsz,eoff,esz=struct.unpack_from('<12I',d,di)
def uleb(b,i):
    r=0;s=0
    while True:
        x=b[i];i+=1;r|=(x&0x7f)<<s;s+=7
        if not x&0x80:return r,i
def sleb(b,i):
    r=0;s=0
    while True:
        x=b[i];i+=1;r|=(x&0x7f)<<s;s+=7
        if not x&0x80:
            if x&0x40:r-=1<<s
            return r,i
b=bytes(d[boff:boff+bsz]); i=0
ordn=0;sym=b'';flg=0;typ=1;add=0;seg=0;so=0
recs=[]
while i<len(b):
    op=b[i];i+=1;hi=op&0xF0;lo=op&0x0F
    if hi==0x00:
        if op==0:
            continue
    elif hi==0x10: ordn=lo
    elif hi==0x20: ordn,i=uleb(b,i)
    elif hi==0x30: ordn=-lo if lo==0 else (lo|0xF0)-256   # special imm (0,-1,-2)
    elif hi==0x40:
        j=b.index(0,i);sym=b[i:j];i=j+1;flg=lo
    elif hi==0x50: typ=lo
    elif hi==0x60: add,i=sleb(b,i)
    elif hi==0x70: seg=lo;so,i=uleb(b,i)
    elif hi==0x80: x,i=uleb(b,i);so=(so+x)&0xFFFFFFFFFFFFFFFF
    elif hi==0x90: recs.append((ordn,sym,flg,typ,add,seg,so));so+=8
    elif hi==0xA0: recs.append((ordn,sym,flg,typ,add,seg,so));x,i=uleb(b,i);so=(so+8+x)&0xFFFFFFFFFFFFFFFF
    elif hi==0xB0: recs.append((ordn,sym,flg,typ,add,seg,so));so+=8+lo*8
    elif hi==0xC0:
        n,i=uleb(b,i);sk,i=uleb(b,i)
        for _ in range(n): recs.append((ordn,sym,flg,typ,add,seg,so));so+=8+sk
    else: raise SystemExit("opcode %x"%op)
drop=[r for r in recs if r[0]==-2 and (r[2]&1)]
keep=[r for r in recs if r not in drop]
print("binds:",len(recs),"removidos:",len(drop),"mantidos:",len(keep))
def eu(v):
    o=bytearray()
    while True:
        x=v&0x7f;v>>=7
        if v: o.append(x|0x80)
        else: o.append(x);return bytes(o)
def es(v):
    o=bytearray()
    while True:
        x=v&0x7f;v>>=7
        if (v==0 and not x&0x40) or (v==-1 and x&0x40): o.append(x);return bytes(o)
        o.append(x|0x80)
out=bytearray()
for (o_,s_,f_,t_,a_,sg,so_) in keep:
    if o_>0: out+= bytes([0x10|o_]) if o_<16 else b'\x20'+eu(o_)
    else: out+= bytes([0x30|(o_&0x0F)])
    out+=bytes([0x40|f_])+s_+b'\0'
    out+=bytes([0x50|t_])
    if a_: out+=b'\x60'+es(a_)
    out+=bytes([0x70|sg])+eu(so_)+b'\x90'
assert len(out)<=bsz,(len(out),bsz)
d[boff:boff+bsz]=bytes(out)+b'\0'*(bsz-len(out))
f.seek(0);f.write(d);f.close()
print("bind stream: %d -> %d bytes (preenchido com zeros)"%(bsz,len(out)))
