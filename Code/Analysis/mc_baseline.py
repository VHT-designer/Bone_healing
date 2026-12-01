"""Monte Carlo on the baseline Wenner spectra (1000 noisy realizations per state and noise level).
python mc_baseline.py base   -> independent noise, full band and band from 10 Hz
python mc_baseline.py noise  -> correlated noise (ar0.1, ar0.5), drift (gain), correlated noise with drift (cd)
Output: Data/02_Paper_Tables/monte_carlo/mc_baseline_<job>.npz, keys "state|eta|variant|band"."""
import os, sys
import numpy as np
from multiprocessing import Pool
from common import load, fit_m3
from noise_models import make_noisy, SEED, ETAS
from paths import RAW, MC


def task(args):
    s, eta, variant, band, N = args
    f, Z = load(os.path.join(RAW, 'comsol_new', f'Z_Wenner_S{s}.csv'))
    m = np.ones(len(f), bool)
    if band == 'trunc':
        m = f >= 10.0 - 1e-9
    f, Z = f[m], Z[m]
    p0 = fit_m3(f, Z)
    vcode = {'iid': 1, 'ar0.1': 2, 'ar0.5': 3, 'gain': 4, 'cd': 5}[variant]
    rng = np.random.default_rng(np.random.SeedSequence([SEED, 4242, s, int(round(eta * 1e5)), vcode, 1 if band == 'trunc' else 0]))
    out = np.empty((N, 3))
    for i in range(N):
        Zn = make_noisy(f, Z, eta, rng, 'full' if variant == 'cd' else variant, None)
        try:
            p = fit_m3(f, Zn, n_starts=3, extra_starts=[p0['theta']])
            out[i] = [p['R2'], p['alpha2'], p['Rs']]
        except Exception:
            out[i] = np.nan
    return (s, eta, variant, band), out, (p0['R2'], p0['alpha2'], p0['Rs'], p0['R1'])


if __name__ == '__main__':
    job = sys.argv[1]
    N = int(sys.argv[2]) if len(sys.argv) > 2 else 1000
    tasks = []
    if job == 'base':
        tasks = [(s, e, 'iid', band, N) for band in ('full', 'trunc') for s in range(6) for e in ETAS]
    elif job == 'noise':
        tasks = [(s, e, v, 'full', N) for v in ('ar0.1', 'ar0.5', 'gain', 'cd') for s in range(6) for e in (0.005, 0.01)]
    with Pool() as pool:
        res = pool.map(task, tasks, chunksize=1)
    store = {}
    for key, arr, p0 in res:
        k = '|'.join(map(str, key)); store[k] = arr; store[k + '|nf'] = np.array(p0)
    os.makedirs(MC, exist_ok=True)
    np.savez_compressed(os.path.join(MC, f'mc_baseline_{job}.npz'), **store)
