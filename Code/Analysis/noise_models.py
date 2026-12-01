"""Noise realizations added to a spectrum: iid, ar<decades> (correlated), gain (gain and phase drift), full (correlated with drift)."""
import numpy as np
from bfh_common.noise import noise_sd

ETAS = [0.001, 0.002, 0.003, 0.005, 0.0075, 0.01, 0.015, 0.02]
SEED = 20261120


def make_noisy(f, Z, eta, rng, variant, extra=None):
    s = noise_sd(Z, eta)
    n = len(f)
    if variant in ('iid','gain','full'):
        nr = rng.normal(0,1,n); ni = rng.normal(0,1,n)
    if variant.startswith('ar'):
        ell = float(variant[2:])  # correlation length in decades
        rho = np.exp(-0.02/ell)   # 0.02 decade spacing
        def ar(): 
            e = rng.normal(0,1,n); x = np.empty(n); x[0]=e[0]
            for i in range(1,n): x[i]=rho*x[i-1]+np.sqrt(1-rho**2)*e[i]
            return x
        nr, ni = ar(), ar()
    if variant == 'full':
        rho = np.exp(-0.02/0.1)
        e = rng.normal(0,1,(2,n)); x = np.empty((2,n)); x[:,0]=e[:,0]
        for i in range(1,n): x[:,i]=rho*x[:,i-1]+np.sqrt(1-rho**2)*e[:,i]
        nr, ni = x
    Zn = Z + s*nr + 1j*s*ni
    if variant in ('gain','full'):
        u = (np.log10(f)-2.5)/2.5   # -1..1 across the band
        g = rng.normal(0,0.005); ph0 = np.deg2rad(rng.normal(0,0.2)); ph1 = np.deg2rad(rng.normal(0,0.2))
        Zn = Zn*(1+g)*np.exp(1j*(ph0+ph1*u))
    if variant == 'full' and extra is not None:
        # frequency-dependent resistive interface, independent per session:
        # zc(f) = A*(f/1Hz)^-0.33 kOhm cm^2 (Rosell-type slope), A log-uniform in [1,10] kOhm cm^2
        A = 10**rng.uniform(0,1)
        zc = A*f**(-0.33)            # kOhm cm^2
        lz = np.log10(np.clip(zc, 1e-5, 10.0))
        anc = np.array([-5.0, 0.0, 1.0])  # ideal(1e-5), 1k, 10k
        sh = extra   # dict anchor->dZ
        D0 = np.zeros_like(Z); D1 = sh['const1k']; D2 = sh['const10k']
        w1 = np.clip((lz-anc[0])/(anc[1]-anc[0]),0,1); w2 = np.clip((lz-anc[1])/(anc[2]-anc[1]),0,1)
        dZ = np.where(lz<=0, D0+(D1-D0)*w1, D1+(D2-D1)*w2)
        Zn = Zn + dZ
    return Zn

