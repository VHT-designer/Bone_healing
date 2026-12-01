"""Adjacent-state separability in the joint (R2, alpha2) plane.

Score       : Fisher linear discriminant with pooled covariance, s = w^T x, w = Sp^-1 (mu_b - mu_a)
AUC         : nonparametric Mann-Whitney probability P(s_b > s_a) (Hanley & McNeil 1982; Fawcett 2006)
Validation  : stratified k-fold cross-validation (direction fitted on k-1 folds of both classes,
              AUC computed on the held-out fold and averaged over folds) ; in-sample value reported
Gaussian    : AUC_G = Phi(Delta/sqrt(2)), Delta = Mahalanobis distance under Sp (consistency check)
Uncertainty : bootstrap resampling of the realizations of each class (DeLong-type interval)
Threshold   : eta_max = level at which AUC(eta) = 0.90, by linear interpolation of AUC against
              log10(eta) between the two bracketing simulated levels
Numerical   : discretisation uncertainty delta_num (per descriptor) enters as an independent
              uniform-distribution term, i.e. delta_num^2/3 is added to the diagonal of Sp.
"""
from __future__ import annotations
import numpy as np
from scipy.stats import rankdata, norm


# --------------------------------------------------------------------------------------
def lda_direction(Xa, Xb, ridge=1e-12):
    """Return (w, Delta, Sp). Xa, Xb: (n, d) arrays of the two classes."""
    mua, mub = Xa.mean(0), Xb.mean(0)
    Ca = np.cov(Xa, rowvar=False, ddof=1)
    Cb = np.cov(Xb, rowvar=False, ddof=1)
    na, nb = Xa.shape[0], Xb.shape[0]
    Sp = ((na - 1) * Ca + (nb - 1) * Cb) / (na + nb - 2)
    Sp = np.atleast_2d(Sp) + ridge * np.eye(Xa.shape[1]) * np.trace(np.atleast_2d(Sp))
    d = mub - mua
    w = np.linalg.solve(Sp, d)
    Delta = float(np.sqrt(max(d @ w, 0.0)))
    return w, Delta, Sp


def auc_mann_whitney(sa, sb):
    """P(s_b > s_a) + 0.5 P(s_b = s_a) via rank statistics (ties handled)."""
    sa = np.asarray(sa, float); sb = np.asarray(sb, float)
    na, nb = sa.size, sb.size
    r = rankdata(np.concatenate([sa, sb]))
    return (r[na:].sum() - nb * (nb + 1) / 2.0) / (na * nb)


def auc_lda_insample(Xa, Xb):
    w, Delta, _ = lda_direction(Xa, Xb)
    return auc_mann_whitney(Xa @ w, Xb @ w)


def auc_lda_cv(Xa, Xb, k=5, rng=None, return_folds=False):
    """Stratified k-fold cross-validated AUC of the LDA score.

    The discriminant direction is fitted on k-1 folds of BOTH classes and the held-out fold of
    both classes is scored; the AUC is computed on each held-out fold and AVERAGED over folds.
    (Scores must not be pooled across folds: the fitted direction differs slightly from fold to
    fold, so raw scores are not comparable between folds and pooling biases the AUC downward.)
    """
    rng = np.random.default_rng(0) if rng is None else rng
    ia = rng.permutation(Xa.shape[0]); ib = rng.permutation(Xb.shape[0])
    fa = np.array_split(ia, k); fb = np.array_split(ib, k)
    folds = np.empty(k)
    for i in range(k):
        tra = np.concatenate([fa[j] for j in range(k) if j != i])
        trb = np.concatenate([fb[j] for j in range(k) if j != i])
        w, _, _ = lda_direction(Xa[tra], Xb[trb])
        folds[i] = auc_mann_whitney(Xa[fa[i]] @ w, Xb[fb[i]] @ w)
    return (folds.mean(), folds) if return_folds else folds.mean()


def auc_gaussian(Xa, Xb, delta_num=None):
    """Closed-form AUC for two Gaussians with pooled covariance; optional numerical uncertainty
    vector delta_num (same units as the columns of X) added as diag(delta_num^2/3)."""
    mua, mub = Xa.mean(0), Xb.mean(0)
    _, _, Sp = lda_direction(Xa, Xb)
    if delta_num is not None:
        Sp = Sp + np.diag(np.asarray(delta_num, float) ** 2 / 3.0)
    d = mub - mua
    Delta = float(np.sqrt(max(d @ np.linalg.solve(Sp, d), 0.0)))
    return float(norm.cdf(Delta / np.sqrt(2.0))), Delta


def auc_numerical_only(mua, mub, delta_num):
    """AUC that would be obtained with NO measurement noise, from the numerical uncertainty alone."""
    d = np.asarray(mub, float) - np.asarray(mua, float)
    var = np.asarray(delta_num, float) ** 2 / 3.0
    if np.all(var == 0):
        return 1.0, np.inf
    Delta = float(np.sqrt(np.sum(d ** 2 / np.where(var > 0, var, np.inf))))
    return float(norm.cdf(Delta / np.sqrt(2.0))), Delta


def bootstrap_auc(Xa, Xb, B=1000, rng=None, k=5, method="cv"):
    """B bootstrap replicates of the AUC (resampling realizations with replacement, per class)."""
    rng = np.random.default_rng(0) if rng is None else rng
    na, nb = Xa.shape[0], Xb.shape[0]
    out = np.empty(B)
    for b in range(B):
        A = Xa[rng.integers(0, na, na)]
        Bb = Xb[rng.integers(0, nb, nb)]
        out[b] = auc_lda_cv(A, Bb, k=k, rng=rng) if method == "cv" else auc_lda_insample(A, Bb)
    return out


# --------------------------------------------------------------------------------------
def eta_max_loglinear(etas, aucs, target=0.90):
    """Maximum tolerable noise: first downward crossing of `target` scanning increasing eta,
    linear interpolation of AUC against log10(eta) between the bracketing simulated levels.

    Returns (eta_max, (eta_lo, eta_hi), status) with status in
      'ok' | 'below_lowest' (AUC < target already at the lowest level; eta_max < eta[0])
           | 'above_highest' (AUC >= target at all levels; eta_max > eta[-1])
    """
    e = np.asarray(etas, float); a = np.asarray(aucs, float)
    order = np.argsort(e); e, a = e[order], a[order]
    if a[0] < target:
        return np.nan, (np.nan, e[0]), "below_lowest"
    for i in range(e.size - 1):
        if a[i] >= target > a[i + 1]:
            t = (a[i] - target) / (a[i] - a[i + 1])
            le = np.log10(e[i]) + t * (np.log10(e[i + 1]) - np.log10(e[i]))
            return 10 ** le, (e[i], e[i + 1]), "ok"
    return np.nan, (e[-1], np.nan), "above_highest"


def eta_max_bootstrap(etas, auc_reps, target=0.90):
    """auc_reps: (B, L) bootstrap replicates per level -> per-replicate eta_max.
    Returns dict with percentiles (2.5, 50, 97.5) over uncensored replicates and censoring fractions."""
    B = auc_reps.shape[0]
    vals = np.full(B, np.nan); below = 0; above = 0
    for b in range(B):
        v, _, st = eta_max_loglinear(etas, auc_reps[b], target)
        if st == "ok":
            vals[b] = v
        elif st == "below_lowest":
            below += 1
        else:
            above += 1
    ok = vals[np.isfinite(vals)]
    pct = np.percentile(ok, [2.5, 50, 97.5]) if ok.size else [np.nan] * 3
    return dict(p2_5=pct[0], p50=pct[1], p97_5=pct[2], n_ok=int(ok.size),
                frac_below_lowest=below / B, frac_above_highest=above / B)
