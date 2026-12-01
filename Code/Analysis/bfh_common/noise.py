"""Measurement-noise model.

    sigma(w) = sqrt(sigma0^2 + (eta*|Z(w)|)^2),   sigma0 = 0.5 Ohm (absolute floor)
    Z~(w)    = [Z'(w) + n_r(w)] + j [Z''(w) + n_i(w)],   n_r, n_i ~ N(0, sigma^2(w)) independent
"""
from __future__ import annotations
import numpy as np

SIGMA0_DEFAULT = 0.5  # Ohm


def noise_sd(Z, eta, sigma0=SIGMA0_DEFAULT):
    return np.sqrt(sigma0 ** 2 + (eta * np.abs(Z)) ** 2)


def add_noise(Z, eta, rng, sigma0=SIGMA0_DEFAULT):
    """One noisy realization of the spectrum Z (eta is the relative level, e.g. 0.005 for 0.5 %)."""
    s = noise_sd(Z, eta, sigma0)
    return Z + rng.normal(0.0, s) + 1j * rng.normal(0.0, s)


def realization_rngs(base_seed, n, tag):
    """Independent, reproducible generators for n realizations of one (state, level) cell.
    `tag` is any hashable (e.g. ('Wenner','S3',0.005)) mixed into the seed stream."""
    import zlib
    h = zlib.crc32(repr(tag).encode("utf-8")) & 0x7FFFFFFF   # deterministic across processes
    ss = np.random.SeedSequence([int(base_seed), h])
    return [np.random.default_rng(s) for s in ss.spawn(n)]
