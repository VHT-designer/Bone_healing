"""Separability of the baseline states from the Monte Carlo clouds of mc_baseline.py.
Writes separability_full_band.csv, separability_truncated_band.csv and noise_scenarios.csv."""
import os
import numpy as np, pandas as pd
from bfh_common.auc import auc_lda_cv, eta_max_loglinear
from separability import gauss_auc
from noise_models import ETAS
from paths import TAB, MC

B = np.load(os.path.join(MC, 'mc_baseline_base.npz'))
N = np.load(os.path.join(MC, 'mc_baseline_noise.npz'))
for band, name in (('full', 'separability_full_band.csv'), ('trunc', 'separability_truncated_band.csv')):
    rows = []
    for a, b in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (0, 3), (0, 4)]:
        cv, g = [], []
        for e in ETAS:
            Xa, Xb = B[f'{a}|{e}|iid|{band}'][:, :2], B[f'{b}|{e}|iid|{band}'][:, :2]
            cv.append(auc_lda_cv(Xa, Xb, k=5, rng=np.random.default_rng(0))); g.append(gauss_auc(Xa, Xb)[0])
        em = eta_max_loglinear(np.array(ETAS) * 100, np.array(cv), 0.90); emg = eta_max_loglinear(np.array(ETAS) * 100, np.array(g), 0.90)
        rows.append(dict(pair=f'S{a}-S{b}', **{f'{e * 100:g}': c for e, c in zip(ETAS, cv)}, eta_cv=em[0], flag=em[2], eta_G=emg[0]))
    pd.DataFrame(rows).to_csv(os.path.join(TAB, name), index=False)
rows = []
for a, b in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (0, 4)]:
    for e in (0.005, 0.01):
        r = dict(pair=f'S{a}-S{b}', eta=e * 100)
        for v in ('iid', 'ar0.1', 'ar0.5', 'gain', 'cd'):
            S = B if v == 'iid' else N
            Xa, Xb = S[f'{a}|{e}|{v}|full'][:, :2], S[f'{b}|{e}|{v}|full'][:, :2]
            r[v] = gauss_auc(Xa, Xb)[0]; r[v + '_cv'] = auc_lda_cv(Xa, Xb, k=5, rng=np.random.default_rng(0))
        rows.append(r)
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'noise_scenarios.csv'), index=False)
print('done')
