function fn = R1C_wjson(fn, s)
%R1C_WJSON  Writes a struct as JSON.
fid = fopen(fn, 'w');
assert(fid > 0, 'R1C: cannot write %s', fn);
fwrite(fid, jsonencode(s));
fclose(fid);
end
