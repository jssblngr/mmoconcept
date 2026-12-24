# Throwaway study, 24 December: run from a scratch folder with PYTHONPATH=tools/looks. See docs/looks.md.
# head-only position map + weights per texel, cached
from lib import *
import sys
from concurrent.futures import ProcessPoolExecutor
def one(n):
    pm.SIZE=2048
    uv,J,W,t,B,P=pm.load(A/(n+".glb"))
    hw=(W*(J==B.index("Head"))).sum(1)
    keep=t[(hw[t]>.02).any(1)]
    m=pm.spread(uv,keep,np.column_stack([P,hw]))
    np.save(f"map_{n}.npy",m.astype(np.float32)); 
    h=P[hw>.9]; print(n,"bbox",h.min(0).round(3),h.max(0).round(3))
if __name__=="__main__":
    with ProcessPoolExecutor(4) as ex: list(ex.map(one,"human_m human_f elf_f dwarf_f dwarf_m thoom_m thoom_f fen_m fen_f zo_m".split()))
