function fn = R1B_wjson(fn, s)
%R1B_WJSON  Writes a struct as JSON.
fid = fopen(fn, 'w');
assert(fid > 0, 'R1B: cannot write %s', fn);
fwrite(fid, jsonencode(s));
fclose(fid);
end
