"""Equivalent-circuit models and weighted complex least-squares fitting.

Models (omega = 2*pi*f):
    M1: Z = Rs + R1/(1 + j w R1 C1)                                   k = 3
    M2: Z = Rs + R1/(1 + j w R1 C1) + R2/(1 + j w R2 C2)             k = 5
    M3: Z = Rs + R1/(1 + j w R1 C1) + R2/(1 + R2 Q2 (j w)^alpha2)    k = 6   (RC-CPE, Cole-type)

Internal parameterisation (all fits):
    branch 1 : (ln R1, ln tau1) with tau1 = R1*C1               -> high-frequency window
    branch 2 : (ln R2, ln tau2, alpha2) with R2*Q2 = tau2^alpha2 -> low-frequency window
The two branches are kept in distinct time-constant windows (bounds on ln tau), which is the
"constrained to distinct low- and high-frequency ranges to prevent branch interchange" rule
of the manuscript.  Objective, weights, R2w and AIC are defined as:
    w_i = w_m,i * w_f,i,  w_m,i = 1/(|Z_i| + eps),  w_f,i = local log-frequency spacing,
    sum_i w_i = N_f ;  WRSS = sum_i w_i |Z_i - Zmodel_i|^2 ;
    R2w = 1 - WRSS / sum_i w_i |Z_i - Zbar|^2 ;  AIC = N_f ln(WRSS/N_f) + 2k.
"""
from __future__ import annotations
import numpy as np
from scipy.optimize import least_squares

LN = np.log

# time-constant windows (s): branch 1 (kHz arc) and branch 2 (~10 Hz arc)
TAU1_BOUNDS = (1e-6, 1e-3)     # f1 in 159 Hz .. 159 kHz
TAU2_BOUNDS = (1e-3, 10.0)     # f2 in 0.016 Hz .. 159 Hz
R_BOUNDS = (1e-3, 1e6)         # Ohm
ALPHA_BOUNDS = (0.2, 1.0)


# --------------------------------------------------------------------------------------
# weights
# --------------------------------------------------------------------------------------
def spectral_weights(f, Z, eps=1e-9):
    """Magnitude x log-frequency weights normalised so that sum(w) = N_f."""
    f = np.asarray(f, float)
    lf = np.log10(f)
    n = f.size
    wf = np.empty(n)
    if n == 1:
        wf[:] = 1.0
    else:
        d = np.diff(lf)
        wf[0] = d[0]
        wf[-1] = d[-1]
        wf[1:-1] = 0.5 * (d[:-1] + d[1:])
    wm = 1.0 / (np.abs(Z) + eps)
    w = wm * wf
    return w * (n / w.sum())


# --------------------------------------------------------------------------------------
# model evaluation
# --------------------------------------------------------------------------------------
def m3_from_theta(theta):
    """theta = [lnRs, lnR1, lntau1, lnR2, lntau2, alpha2] -> dict of physical parameters."""
    Rs, R1, t1, R2, t2 = np.exp(theta[:5])
    a2 = theta[5]
    return dict(Rs=Rs, R1=R1, C1=t1 / R1, tau1=t1, R2=R2, Q2=t2 ** a2 / R2, tau2=t2, alpha2=a2,
                f1=1.0 / (2 * np.pi * t1), f2=1.0 / (2 * np.pi * t2))


def theta_from_params(Rs, R1, C1, R2, Q2, alpha2):
    t1 = R1 * C1
    t2 = (R2 * Q2) ** (1.0 / alpha2)
    return np.array([LN(Rs), LN(R1), LN(t1), LN(R2), LN(t2), alpha2])


def m3_impedance(f, Rs, R1, C1, R2, Q2, alpha2):
    w = 2 * np.pi * np.asarray(f, float)
    return Rs + R1 / (1 + 1j * w * R1 * C1) + R2 / (1 + R2 * Q2 * (1j * w) ** alpha2)


def m2_impedance(f, Rs, R1, C1, R2, C2):
    w = 2 * np.pi * np.asarray(f, float)
    return Rs + R1 / (1 + 1j * w * R1 * C1) + R2 / (1 + 1j * w * R2 * C2)


def m1_impedance(f, Rs, R1, C1):
    w = 2 * np.pi * np.asarray(f, float)
    return Rs + R1 / (1 + 1j * w * R1 * C1)


def _m3_theta_eval(theta, w):
    Rs, R1, t1, R2, t2 = np.exp(theta[:5])
    a2 = theta[5]
    jw = 1j * w
    D1 = 1 + jw * t1
    P2 = (jw * t2) ** a2
    D2 = 1 + P2
    Z1 = R1 / D1
    Z2 = R2 / D2
    Z = Rs + Z1 + Z2
    # analytic derivatives w.r.t. theta
    dZ = np.empty((theta.size, w.size), dtype=complex)
    dZ[0] = Rs
    dZ[1] = Z1
    dZ[2] = -Z1 * (jw * t1) / D1
    dZ[3] = Z2
    dZ[4] = -Z2 * a2 * P2 / D2
    dZ[5] = -Z2 * P2 * (np.log(w * t2) + 1j * np.pi / 2) / D2
    return Z, dZ


def _residual_and_jac(theta, w, Zsim, sw):
    Z, dZ = _m3_theta_eval(theta, w)
    r = np.concatenate([sw * (Zsim.real - Z.real), sw * (Zsim.imag - Z.imag)])
    J = -np.concatenate([sw * dZ.real, sw * dZ.imag], axis=1).T  # (2N, 6)
    return r, J


def wrss_r2w_aic(f, Zsim, Zmodel, weights, k):
    w = weights
    res = w * np.abs(Zsim - Zmodel) ** 2
    WRSS = res.sum()
    Zbar = (w * Zsim).sum() / w.sum()
    SST = (w * np.abs(Zsim - Zbar) ** 2).sum()
    R2w = 1.0 - WRSS / SST
    N = f.size
    AIC = N * np.log(WRSS / N) + 2 * k
    return WRSS, R2w, AIC


# --------------------------------------------------------------------------------------
# initial guesses and bounded multi-start fit for M3
# --------------------------------------------------------------------------------------
def m3_initial_guesses(f, Z, n_starts=6):
    f = np.asarray(f, float)
    Rs0 = max(float(Z.real[np.argmax(f)]), 1e-2)
    R00 = float(Z.real[np.argmin(f)])
    Rtot = max(R00 - Rs0, 1.0)
    hf = f > 300.0
    if hf.any():
        fpk = f[hf][np.argmax(-Z.imag[hf])]
    else:
        fpk = 3000.0
    t1 = np.clip(1.0 / (2 * np.pi * fpk), TAU1_BOUNDS[0] * 1.5, TAU1_BOUNDS[1] / 1.5)
    fracs = [0.85, 0.70, 0.55, 0.95, 0.40]
    alphas = [0.95, 0.85]
    t2s = [1.0 / (2 * np.pi * 12.0), 1.0 / (2 * np.pi * 30.0)]
    starts = []
    for i in range(n_starts):
        fr = fracs[i % len(fracs)]
        a2 = alphas[(i // len(fracs)) % len(alphas)]
        t2 = t2s[(i // (len(fracs) * len(alphas))) % len(t2s)]
        R1 = fr * Rtot
        R2 = (1 - fr) * Rtot
        starts.append(np.array([LN(Rs0), LN(R1), LN(t1), LN(R2), LN(t2), a2]))
    return starts


def _bounds():
    lo = np.array([LN(R_BOUNDS[0]), LN(R_BOUNDS[0]), LN(TAU1_BOUNDS[0]), LN(R_BOUNDS[0]),
                   LN(TAU2_BOUNDS[0]), ALPHA_BOUNDS[0]])
    hi = np.array([LN(R_BOUNDS[1]), LN(R_BOUNDS[1]), LN(TAU1_BOUNDS[1]), LN(R_BOUNDS[1]),
                   LN(TAU2_BOUNDS[1]), ALPHA_BOUNDS[1]])
    return lo, hi


def fit_m3(f, Z, n_starts=6, extra_starts=None, weights=None, max_nfev=3000):
    """Bounded trust-region-reflective multi-start fit of M3.

    Returns dict with physical parameters, theta, WRSS, R2w, AIC, n_success, best_start.
    `extra_starts` (list of theta vectors, e.g. the noise-free solution) are tried first.
    """
    f = np.asarray(f, float)
    Z = np.asarray(Z, complex)
    w = 2 * np.pi * f
    wts = spectral_weights(f, Z) if weights is None else weights
    sw = np.sqrt(wts)
    lo, hi = _bounds()
    starts = list(extra_starts or []) + m3_initial_guesses(f, Z, n_starts)
    best = None
    n_ok = 0
    for si, th0 in enumerate(starts):
        th0 = np.clip(th0, lo + 1e-9, hi - 1e-9)
        try:
            sol = least_squares(lambda th: _residual_and_jac(th, w, Z, sw)[0], th0,
                                jac=lambda th: _residual_and_jac(th, w, Z, sw)[1],
                                bounds=(lo, hi), method="trf", x_scale="jac",
                                ftol=1e-12, xtol=1e-12, gtol=1e-12, max_nfev=max_nfev)
        except Exception:
            continue
        n_ok += 1
        cost = 2 * sol.cost  # = WRSS
        if best is None or cost < best[0]:
            best = (cost, sol.x, si, sol.nfev)
    if best is None:
        raise RuntimeError("M3 fit failed for all starts")
    cost, th, si, nfev = best
    p = m3_from_theta(th)
    Zm = m3_impedance(f, p["Rs"], p["R1"], p["C1"], p["R2"], p["Q2"], p["alpha2"])
    WRSS, R2w, AIC = wrss_r2w_aic(f, Z, Zm, wts, 6)
    p.update(dict(theta=th, WRSS=WRSS, R2w=R2w, AIC=AIC, n_success=n_ok, best_start=si, nfev=nfev))
    return p


# --------------------------------------------------------------------------------------
# M1 / M2 (numeric Jacobian; used for model-comparison checks only)
# --------------------------------------------------------------------------------------
def fit_m2(f, Z, n_starts=4):
    f = np.asarray(f, float); Z = np.asarray(Z, complex)
    w = 2 * np.pi * f
    wts = spectral_weights(f, Z); sw = np.sqrt(wts)
    lo = np.array([LN(R_BOUNDS[0])] * 2 + [LN(TAU1_BOUNDS[0]), LN(R_BOUNDS[0]), LN(TAU2_BOUNDS[0])])
    hi = np.array([LN(R_BOUNDS[1])] * 2 + [LN(TAU1_BOUNDS[1]), LN(R_BOUNDS[1]), LN(TAU2_BOUNDS[1])])

    def resid(th):
        Rs, R1, t1, R2, t2 = np.exp(th)
        Zm = Rs + R1 / (1 + 1j * w * t1) + R2 / (1 + 1j * w * t2)
        return np.concatenate([sw * (Z.real - Zm.real), sw * (Z.imag - Zm.imag)])

    best = None
    for th0 in m3_initial_guesses(f, Z, n_starts):
        th0 = np.clip(th0[:5], lo + 1e-9, hi - 1e-9)
        sol = least_squares(resid, th0, bounds=(lo, hi), method="trf", x_scale="jac",
                            ftol=1e-12, xtol=1e-12, gtol=1e-12, max_nfev=3000)
        if best is None or sol.cost < best.cost:
            best = sol
    Rs, R1, t1, R2, t2 = np.exp(best.x)
    Zm = m2_impedance(f, Rs, R1, t1 / R1, R2, t2 / R2)
    WRSS, R2w, AIC = wrss_r2w_aic(f, Z, Zm, wts, 5)
    return dict(Rs=Rs, R1=R1, C1=t1 / R1, R2=R2, C2=t2 / R2, WRSS=WRSS, R2w=R2w, AIC=AIC)


def fit_m1(f, Z, n_starts=3):
    f = np.asarray(f, float); Z = np.asarray(Z, complex)
    w = 2 * np.pi * f
    wts = spectral_weights(f, Z); sw = np.sqrt(wts)
    lo = np.array([LN(R_BOUNDS[0]), LN(R_BOUNDS[0]), LN(1e-7)])
    hi = np.array([LN(R_BOUNDS[1]), LN(R_BOUNDS[1]), LN(1.0)])

    def resid(th):
        Rs, R1, t1 = np.exp(th)
        Zm = Rs + R1 / (1 + 1j * w * t1)
        return np.concatenate([sw * (Z.real - Zm.real), sw * (Z.imag - Zm.imag)])

    best = None
    for th0 in m3_initial_guesses(f, Z, n_starts):
        t0 = np.array([th0[0], LN(np.exp(th0[1]) + np.exp(th0[3])), th0[2]])
        t0 = np.clip(t0, lo + 1e-9, hi - 1e-9)
        sol = least_squares(resid, t0, bounds=(lo, hi), method="trf", x_scale="jac",
                            ftol=1e-12, xtol=1e-12, gtol=1e-12, max_nfev=3000)
        if best is None or sol.cost < best.cost:
            best = sol
    Rs, R1, t1 = np.exp(best.x)
    Zm = m1_impedance(f, Rs, R1, t1 / R1)
    WRSS, R2w, AIC = wrss_r2w_aic(f, Z, Zm, wts, 3)
    return dict(Rs=Rs, R1=R1, C1=t1 / R1, WRSS=WRSS, R2w=R2w, AIC=AIC)


# --------------------------------------------------------------------------------------
# self-test: analytic Jacobian vs finite differences
# --------------------------------------------------------------------------------------
def selftest_jacobian(tol=1e-5):
    f = np.logspace(0, 5, 61)
    w = 2 * np.pi * f
    th = theta_from_params(180.0, 620.0, 8.4e-8, 170.0, 1.0e-4, 0.95)
    Z, dZ = _m3_theta_eval(th, w)
    Zsim = Z * (1 + 0.01)
    sw = np.sqrt(spectral_weights(f, Zsim))
    r0, J = _residual_and_jac(th, w, Zsim, sw)
    Jnum = np.empty_like(J)
    for k in range(th.size):
        h = 1e-6 * max(1.0, abs(th[k]))
        tp = th.copy(); tp[k] += h
        tm = th.copy(); tm[k] -= h
        Jnum[:, k] = (_residual_and_jac(tp, w, Zsim, sw)[0] - _residual_and_jac(tm, w, Zsim, sw)[0]) / (2 * h)
    err = np.max(np.abs(J - Jnum) / (np.max(np.abs(Jnum), axis=0) + 1e-12))
    return err < tol, err


if __name__ == "__main__":
    ok, err = selftest_jacobian()
    print("Jacobian self-test:", "OK" if ok else "FAILED", f"(max rel err {err:.2e})")
