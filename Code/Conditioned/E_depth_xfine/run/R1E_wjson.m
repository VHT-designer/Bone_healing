function fn = R1E_wjson(fn, s)
%R1E_WJSON  Writes a struct as JSON.
fid = fopen(fn, 'w');
assert(fid > 0, 'R1E: cannot write %s', fn);
fwrite(fid, jsonencode(s));
fclose(fid);
end
