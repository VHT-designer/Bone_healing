function v = R1E_getf(m, k)
%R1E_GETF  Field k of the meta struct m, or '?' if it is missing.
if isfield(m, k), v = m.(k); else, v = '?'; end
end
