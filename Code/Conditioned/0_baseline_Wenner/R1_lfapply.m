function R1_lfapply(model, prep, k)
%R1_LFAPPLY  P(f) = P(10 Hz) + k*(P(f) - P(10 Hz)) below 10 Hz for every tissue conductivity
% and permittivity parameter. Always built from the original expressions in prep.X, so it
% can be called again on the same model with another k.
for i = 1:numel(prep.targets)
    n = prep.targets{i}; e = prep.X(n);
    e10 = regexprep(e, '(?<![A-Za-z0-9_])freq(?![A-Za-z0-9_])', '(10[Hz])');
    s = sprintf('(freq<9.999[Hz])*((%s)+%.6g*((%s)-(%s)))+(freq>=9.999[Hz])*(%s)', e10, k, e, e10, e);
    model.param().set(n, s);
end
end
