function out = R1_lfcheck(model, prep, k, outD, label)
%R1_LFCHECK  Compares the tissue properties COMSOL used at the solved frequencies with the
% rule P(f) = P(10 Hz) + k*(P(f) - P(10 Hz)) below 10 Hz, evaluated independently in MATLAB
% from the original expressions. Appends one line to lf_selfcheck.txt.
f = mphglobal(model, 'freq', 'dataset', 'dset1'); f = f(:);
worst = 0; wn = ''; nchk = 0; neg = 0;
for i = 1:numel(prep.targets)
    n = prep.targets{i};
    v = mphglobal(model, n, 'dataset', 'dset1'); v = real(v(:));
    e = prep.X(n);
    p10 = lf_eval(e, 10);
    for a = 1:numel(f)
        pf = lf_eval(e, f(a));
        if f(a) < 9.999, ex = p10 + k * (pf - p10); else, ex = pf; end
        d = abs(v(a) - ex) / max(abs(ex), 1e-300);
        if d > worst
            worst = d;
            wn = sprintf('%s at %.4g Hz (COMSOL %.8g, rule %.8g)', n, f(a), v(a), ex);
        end
        nchk = nchk + 1;
        if v(a) <= 0, neg = neg + 1; end
    end
end
out = sprintf('%d values of %d parameters, max relative deviation %.3g, nonpositive %d', nchk, numel(prep.targets), worst, neg);
if worst > 1e-6 || neg > 0
    out = ['CHECK FAILED: ' out ', worst ' wn];
else
    out = ['ok: ' out];
end
fid = fopen(fullfile(outD, 'lf_selfcheck.txt'), 'a');
if fid > 0
    fprintf(fid, '%s  %s  %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'), label, out);
    fclose(fid);
end
end

function v = lf_eval(expr, f)
s = regexprep(expr, '\[[^\]]*\]', '');
s = regexprep(s, '(?<![A-Za-z0-9_])epsilon0_const(?![A-Za-z0-9_])', '8.8541878128e-12');
s = regexprep(s, '(?<![A-Za-z0-9_.])j(?![A-Za-z0-9_])', '1i');
s = regexprep(s, '(?<![A-Za-z0-9_])freq(?![A-Za-z0-9_])', sprintf('(%.15g)', f));
v = real(eval(s));
end
