function v = R1D_getf(m, k)
%R1D_GETF  Field k of the meta struct m, or '?' if it is missing.
if isfield(m, k), v = m.(k); else, v = '?'; end
end
