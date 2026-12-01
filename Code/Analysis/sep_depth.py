"""Depth dependence of the separability -> Data/02_Paper_Tables/depth_separability.csv.
cv: cross-validated AUC under measurement noise. gn: Gaussian AUC with the discretization uncertainty.
The S0-S4 contrast at 17 and 21 mm uses the depth-specific uncertainty of mesh_depth_uncertainty.csv."""
import os
import numpy as np, pandas as pd
from bfh_common.auc import auc_lda_cv, eta_max_loglinear
from separability import gauss_auc
from noise_models import ETAS
from paths import TAB, MC

M = np.load(os.path.join(MC, 'mc_depth.npz'))
B = np.load(os.path.join(MC, 'mc_baseline_base.npz'))
P = pd.read_csv(os.path.join(TAB, 'mesh_contrast_uncertainty.csv')).set_index('pair')
Q = pd.read_csv(os.path.join(TAB, 'mesh_depth_uncertainty.csv')).set_index('depth_mm')


def X(d, s, e):
    return B[f'{s}|{e}|iid|full'][:, :2] if d == 11 else M[f'{d}|{s}|{e}'][:, :2]


def fmt(em, st):
    return '>2' if st == 'above_highest' else ('<0.1' if st == 'below_lowest' else f'{em:.2f}')


rows = []
for d in (11, 13, 15, 17, 19, 21):
    for a, b in [(0, 1), (1, 2), (2, 3), (3, 4), (0, 4)]:
        dn = (P.loc[f'S{a}-S{b}', 'dm_R2'], P.loc[f'S{a}-S{b}', 'dm_a2'])
        if (a, b) == (0, 4) and d in Q.index:
            dn = (Q.loc[d, 'dm_R2'], Q.loc[d, 'dm_a2'])
        cv, gn = [], []
        for e in ETAS:
            Xa, Xb = X(d, a, e), X(d, b, e)
            Xa = Xa[np.isfinite(Xa).all(1)]; Xb = Xb[np.isfinite(Xb).all(1)]
            cv.append(auc_lda_cv(Xa, Xb, k=5, rng=np.random.default_rng(0))); gn.append(gauss_auc(Xa, Xb, dnum=dn)[0])
        e1 = eta_max_loglinear(np.array(ETAS) * 100, np.array(cv), 0.90); e2 = eta_max_loglinear(np.array(ETAS) * 100, np.array(gn), 0.90)
        rows.append(dict(depth_mm=d, pair=f'S{a}-S{b}', dnum_R2=dn[0], dnum_a2=dn[1], cv05=cv[3], eta_cv=fmt(e1[0], e1[2]), gn05=gn[3], eta_gn=fmt(e2[0], e2[2])))
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'depth_separability.csv'), index=False)
print('done')
