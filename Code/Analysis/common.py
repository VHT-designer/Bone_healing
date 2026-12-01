import numpy as np, pandas as pd
from bfh_common.m3fit import fit_m3


def load(path):
    """Spectrum CSV (freq_Hz, ReZ_Ohm, ImZ_Ohm) -> frequency array, complex impedance array."""
    t = pd.read_csv(path)
    return t.freq_Hz.values, t.ReZ_Ohm.values + 1j * t.ImZ_Ohm.values
