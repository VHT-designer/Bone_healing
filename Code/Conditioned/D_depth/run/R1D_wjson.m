function fn = R1D_wjson(fn, s)
%R1D_WJSON  Writes a struct as JSON.
fid = fopen(fn, 'w');
assert(fid > 0, 'R1D: cannot write %s', fn);
fwrite(fid, jsonencode(s));
fclose(fid);
end
