"""Gaussian AUC of two descriptor clouds (R2, alpha2), optionally with the discretization uncertainty dnum."""
import numpy as np
from scipy.stats import norm
from bfh_common.auc import lda_direction


def gauss_auc(Xa,Xb,dnum=None,mode='uniform',rho_num=0.0,bias=False):
    mua,mub=Xa.mean(0),Xb.mean(0); _,_,Sp=lda_direction(Xa,Xb); d=mub-mua
    if dnum is not None:
        dn=np.asarray(dnum,float)
        if bias:
            d=np.sign(d)*np.maximum(np.abs(d)-dn,0)
        else:
            v = dn**2/3 if mode=='uniform' else dn**2
            Cn=np.diag(v); Cn[0,1]=Cn[1,0]=rho_num*np.sqrt(v[0]*v[1])
            Sp=Sp+Cn
    D=float(np.sqrt(max(d@np.linalg.solve(Sp,d),0)))
    return float(norm.cdf(D/np.sqrt(2))),D

