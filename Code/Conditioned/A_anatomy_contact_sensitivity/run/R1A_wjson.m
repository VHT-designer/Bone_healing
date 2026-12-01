function fn = R1A_wjson(fn, s)
%R1A_WJSON  Writes a struct as JSON.
fid = fopen(fn, 'w');
assert(fid > 0, 'R1A: cannot write %s', fn);
fwrite(fid, jsonencode(s));
fclose(fid);
end
