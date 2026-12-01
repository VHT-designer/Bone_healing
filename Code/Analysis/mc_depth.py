"""Monte Carlo at the cortical depths of 13 to 21 mm (independent noise, full band).
python mc_depth.py [N]  -> Data/02_Paper_Tables/monte_carlo/mc_depth.npz, keys "depth|state|eta"."""
import os, sys
import numpy as np
from multiprocessing import Pool
from common import load, fit_m3
from noise_models import make_noisy, SEED, ETAS
from paths import RAW, MC


def task(args):
    d, s, eta, N = args
    f, Z = load(os.path.join(RAW, 'anat', f'Z_Wenner_depth{d}_S{s}.csv'))
    p0 = fit_m3(f, Z)
    rng = np.random.default_rng(np.random.SeedSequence([SEED, 4242, s, int(round(eta * 1e5)), 1, 0, 1000 + d]))
    out = np.empty((N, 3))
    for i in range(N):
        Zn = make_noisy(f, Z, eta, rng, 'iid', None)
        try:
            p = fit_m3(f, Zn, n_starts=3, extra_starts=[p0['theta']]); out[i] = [p['R2'], p['alpha2'], p['Rs']]
        except Exception:
            out[i] = np.nan
    return (d, s, eta), out, (p0['R2'], p0['alpha2'])


if __name__ == '__main__':
    N = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    tasks = [(d, s, e, N) for d in (13, 15, 17, 19, 21) for s in range(5) for e in ETAS]
    with Pool() as pool:
        res = pool.map(task, tasks, chunksize=1)
    store = {}
    for key, arr, p0 in res:
        k = '|'.join(map(str, key)); store[k] = arr; store[k + '|nf'] = np.array(p0)
    os.makedirs(MC, exist_ok=True)
    np.savez_compressed(os.path.join(MC, 'mc_depth.npz'), **store)
