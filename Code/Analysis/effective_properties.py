"""Effective conductivity and relative permittivity of the fracture-related region for S0-S4
at 10 Hz, 1 kHz and 100 kHz -> Data/02_Paper_Tables/effective_properties.csv."""
import os
import numpy as np, pandas as pd
from paths import TAB

EPS0 = 8.8541878128e-12
T = {'blood':  dict(einf=4.0, d=[56, 5200, 0, 0], tau=[8.377e-12, 132.629e-9, 159.155e-6, 15.915e-3], a=[0.1, 0.1, 0.2, 0.0], sig=0.7),
     'marrow': dict(einf=2.5, d=[3, 25, 5000, 2e6], tau=[7.958e-12, 15.915e-9, 1591.549e-6, 15.915e-3], a=[0.2, 0.1, 0.1, 0.1], sig=0.001)}


def eps(t, f):
    w = 2 * np.pi * f; e = T[t]['einf'] + 0j
    for d, tau, a in zip(T[t]['d'], T[t]['tau'], T[t]['a']):
        e += d / (1 + (1j * w * tau) ** (1 - a))
    return e + T[t]['sig'] / (1j * w * EPS0)


rows = []
for k, wb in enumerate([1.0, 0.75, 0.5, 0.25, 0.0]):
    for f in (10.0, 1e3, 1e5):
        e = wb * eps('blood', f) + (1 - wb) * eps('marrow', f)
        rows.append(dict(state=f'S{k}', w_blood=wb, freq_Hz=f, sigma_eff_S_per_m=-2 * np.pi * f * EPS0 * e.imag, eps_r_eff=e.real))
pd.DataFrame(rows).to_csv(os.path.join(TAB, 'effective_properties.csv'), index=False)
print('done')
