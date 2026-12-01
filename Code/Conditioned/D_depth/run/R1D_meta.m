function m = R1D_meta(csv)
%R1D_META  Reads <csv>.meta.txt into a struct (keys made valid MATLAB names).
m = struct();
fn = [csv '.meta.txt'];
if ~isfile(fn), return; end
t = splitlines(fileread(fn));
for i = 1:numel(t)
    k = strfind(t{i}, ':');
    if ~isempty(k) && ~startsWith(t{i}, '#')
        key = matlab.lang.makeValidName(strtrim(t{i}(1:k(1) - 1)));
        m.(key) = strtrim(t{i}(k(1) + 1:end));
    end
end
end
