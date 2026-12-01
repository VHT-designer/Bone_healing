"""Discretization uncertainty of the state contrasts: Finer against Extra fine.
Writes mesh_contrast_uncertainty.csv (baseline depth, all state pairs) and
mesh_depth_uncertainty.csv (S0-S4 contrast at cortical depths of 17 and 21 mm)."""
import os
import pandas as pd
from common import load, fit_m3
from paths import RAW, TAB

fit = lambda sub, name: fit_m3(*load(os.path.join(RAW, sub, name)))
P = {s: (fit('mesh', f'Z_Wenner_S{s}_finer.csv'), fit('mesh', f'Z_Wenner_S{s}_xfine.csv')) for s in range(6)}
rows = []
for i, j in [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (0, 3), (0, 4)]:
    d = lambda k, q: P[j][q][k] - P[i][q][k]
    rows.append(dict(pair=f'S{i}-S{j}', dR2_F=d('R2', 0), dR2_X=d('R2', 1), dm_R2=abs(d('R2', 1) - d('R2', 0)),
                     da2_F=d('alpha2', 0), da2_X=d('alpha2', 1), dm_a2=abs(d('alpha2', 1) - d('alpha2', 0))))
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'mesh_contrast_uncertainty.csv'), index=False)
rows = []
for depth in (17, 21):
    F = {s: fit('anat', f'Z_Wenner_depth{depth}_S{s}.csv') for s in (0, 4)}
    X = {s: fit('mesh', f'Z_Wenner_depth{depth}_S{s}_xfine.csv') for s in (0, 4)}
    r = dict(depth_mm=depth, pair='S0-S4')
    for k, n in (('R2', 'R2'), ('alpha2', 'a2')):
        cF, cX = F[4][k] - F[0][k], X[4][k] - X[0][k]
        r.update({f'd{n}_F': cF, f'd{n}_X': cX, f'dm_{n}': abs(cX - cF)})
    rows.append(r)
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'mesh_depth_uncertainty.csv'), index=False)
print('done')
