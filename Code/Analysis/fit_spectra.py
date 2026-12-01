"""Two-branch RC-CPE fit of every spectrum in Data/01_COMSOL_Raw -> Data/02_Paper_Tables/fits_all_spectra.csv."""
import glob, os
import numpy as np, pandas as pd
from common import load, fit_m3
from paths import RAW, TAB

rows = []
for path in sorted(glob.glob(os.path.join(RAW, '*', 'Z_*.csv'))):
    folder = os.path.basename(os.path.dirname(path))
    if folder == 'lowfreq':
        continue
    f, Z = load(path)
    p = fit_m3(f, Z)
    rows.append(dict(folder=folder, spectrum=os.path.basename(path)[2:-4], Rs=p['Rs'], R1=p['R1'], C1=p['tau1'] / p['R1'],
                     R2=p['R2'], Q2=p['tau2'] ** p['alpha2'] / p['R2'], alpha2=p['alpha2'],
                     f1_Hz=1 / (2 * np.pi * p['tau1']), f2_Hz=1 / (2 * np.pi * p['tau2']), R2w=p['R2w'],
                     absZ_1Hz=abs(Z[0]), ReZ_1Hz=Z.real[0], ReZ_100kHz=Z.real[-1]))
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'fits_all_spectra.csv'), index=False)
print(len(rows), 'spectra fitted')
