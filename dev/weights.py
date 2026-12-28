"""DO THE WEIGHTS CHOOSE LIKE THE RAID LISTS? (28 Dec 2026) Hides BiS>OS's lists, hands Weights.lua every raid consumable with the words the
game prints on it, and compares. The words are read off the installed game (BiSShell/dev/eyes), nothing is downloaded or kept.
    python dev/weights.py [--root <folder with BiSShell and BiSTools>]        (from the addon's folder; needs lua on the PATH)"""
import argparse, json, os, re, shutil, struct, subprocess, sys, tempfile
A = argparse.ArgumentParser(); A.add_argument("--root", default=".."); A = A.parse_args()
sys.path.insert(0, os.path.join(A.root, "BiSShell", "dev", "eyes"))
import casc, db2
S = casc.Store(cache_dir=os.path.join(A.root, "BiSShell", "dev", "eyes", "cache"))


def head(b):
    p=4+(132 if b[:4]==b'WDC5' else 0)
    h=struct.unpack_from('<9I2H7I',b,p); nsec=h[-1]; flags=h[9]; total=h[11]
    p+=9*4+4+7*4; secs=[]
    for _ in range(nsec): secs.append(struct.unpack_from('<Q8I',b,p)); p+=40
    return h,secs,flags,p
def rel(b):
    h,secs,flags,_=head(b); out={}; size=h[2]
    for key,off,n,strings,offend,idsize,relsize,omc,copies in secs:
        if not relsize: continue
        base=(offend if flags&1 else off+n*size+strings)
        if key and not any(b[off:off+n*size]): continue
        ids=struct.unpack_from('<%dI'%(idsize//4),b,base) if idsize else None
        q=base+idsize+8*copies+6*omc
        if flags&1 and not (flags&2): pass
        cnt,lo,hi=struct.unpack_from('<3I',b,q)
        for k in range(cnt):
            f,r=struct.unpack_from('<2I',b,q+12+8*k); out.setdefault(f,[]).append(ids[r] if ids else r)
    return out
def sparse(b,nstr):
    CP={}; h,secs,flags,_=head(b); out={}
    for key,off,n,strings,offend,idsize,relsize,omc,copies in secs:
        base=offend; q=base+idsize+8*copies
        om=[struct.unpack_from('<IH',b,q+6*k) for k in range(omc)]
        q2=q+6*omc+relsize
        oid=struct.unpack_from('<%dI'%omc,b,q2) if omc else ()
        ids=struct.unpack_from('<%dI'%(idsize//4),b,base) if idsize else oid
        for (o,sz),i in zip(om,oid or ids):
            if not o or key and not any(b[o:o+sz]): continue
            r=b[o:o+sz]; p=0; L=[]
            for _ in range(nstr):
                e=r.find(b'\0',p); L.append(r[p:e].decode('utf-8','replace')); p=e+1
            out[i]=L
        for k in range(copies):
            a,c=struct.unpack_from('<2I',b,base+idsize+8*k)
            CP[a]=c
    for a,c in CP.items():
        if c in out and a not in out: out[a]=out[c]
    return out


ie=db2.rows(S.read_fid(969941)); xb=S.read_fid(3177687); X=rel(xb); xr=db2.rows(xb)
se=S.read_fid(1140088); R=rel(se); E=db2.rows(se); sp=sparse(S.read_fid(1140089),3); nm=sparse(S.read_fid(1572924),6); it=db2.rows(S.read_fid(841626))
f=db2.f32
# which field of ItemXItemEffect is the effect: the one whose values are ItemEffect ids
k0=max(range(len(next(iter(xr.values())))),key=lambda k:sum(v[k] in ie for v in xr.values()))
def pts(sid):
    L=[E[e] for e in R.get(sid,[]) if e in E]; return {v[2]+1:round(f(v[22])) for v in L},L
def text(sid,deep=0):
    d=(sp.get(sid) or ['','',''])[1]; p,_=pts(sid)
    def r(m):
        q,k,i=m.group(1),m.group(2),m.group(3)
        P=p if not q else pts(int(q))[0]
        if k in 'smow' : return str(abs(P.get(int(i or 1),0)))
        return '#'
    if deep<2: d=re.sub(r'\$@spelldesc(\d+)',lambda m:text(int(m.group(1)),deep+1),d)
    d=re.sub(r'\$\?\w+\[(.*?)\]\[(.*?)\]',r'\2',d)
    return re.sub(r'\$(\d+)?([a-zA-Z])(\d)?',r,d)
out={}
for item,L in X.items():
    v=it.get(item)
    if not v or item not in nm: continue
    n=[s for s in nm[item] if s][:1]
    if not n: continue
    ss=[ie[xr[x][k0]][6] for x in L if x in xr and xr[x][k0] in ie]
    out[item]=dict(n=n[0],c=v[0],s=v[1],sp=[(s,text(s)) for s in ss if s], raw=v[:6])
def q(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\r', '').replace('\n', '\\n') + '"'
LUA = r'''local NS={} loadfile("Weights.lua")("x",NS)
local T={} loadfile(arg[1])("x",T)
local CD,WT=T.ConsumesData,NS.WT
local W=dofile(arg[2])
local bag,key={}, {}
for k,e in pairs(CD.I) do local w=W[e[1]] if w then bag[#bag+1]={id=e[1],class=w[1],sub=w[2],words=w[3]} key[e[1]]=k end end
local SP={ {"Warrior|Fury / Arms","WARRIOR",2},{"Warrior|Tank","WARRIOR",3},{"Rogue","ROGUE",1},{"Hunter","HUNTER",1},{"Mage","MAGE",2},{"Warlock","WARLOCK",1},{"Priest|Holy / Disc","PRIEST",2},{"Priest|Shadow","PRIEST",3},{"Druid|Resto","DRUID",3},{"Druid|Feral (cat)","DRUID",2},{"Druid|Balance","DRUID",1},{"Shaman|Resto","SHAMAN",3},{"Shaman|Enhancement","SHAMAN",2},{"Shaman|Elemental","SHAMAN",1},{"Paladin|Holy","PALADIN",1},{"Paladin|Retribution","PALADIN",3},{"Paladin|Protection","PALADIN",2} }
local hitS,rowS,okS,pickS=0,0,0,0
for _,s in ipairs(SP) do
 local want={} local rows=CD.LISTS[s[1]]
 for i,r in ipairs(rows) do for _,k in ipairs(r[3]) do want[k]=want[k] or i for _,c in ipairs(CD.CHEAPER[k] or {}) do want[c]=want[c] or i end end end
 local got,extra,names={}, {}, {}
 for _,p in ipairs(WT.Pick(bag,WT.Likes(s[2],s[3]))) do local k=key[p.id] names[#names+1]=k pickS=pickS+1 if want[k] then got[want[k]]=true okS=okS+1 else extra[#extra+1]=k..":"..p.what end end
 local miss,n={},0 for i,r in ipairs(rows) do rowS=rowS+1 if got[i] then n=n+1 hitS=hitS+1 else miss[#miss+1]=r[3][1] end end
 print(("%-22s %d/%d  miss: %s  | not on the list: %s"):format(s[1],n,#rows,table.concat(miss," "),table.concat(extra," ")))
end
print(("rows met %d of %d (%d%%), picks on the list %d of %d (%d%%)"):format(hitS,rowS,hitS*100/rowS,okS,pickS,okS*100/pickS))'''
with tempfile.TemporaryDirectory() as T:
    w, l = os.path.join(T, "words.lua"), os.path.join(T, "hide.lua")
    open(w, "w", encoding="utf-8").write("return {\n" + "".join("[%s]={%d,%d,%s},\n" % (i, v["c"], v["s"], q(" ".join(t for _, t in v["sp"]))) for i, v in out.items() if v["c"] in (0, 7, 12)) + "}\n")
    open(l, "w", encoding="utf-8").write(LUA)
    sys.exit(subprocess.call([shutil.which("lua") or "lua.exe", l, os.path.join(A.root, "BiSTools", "Tools", "ConsumesData.lua"), w]))
