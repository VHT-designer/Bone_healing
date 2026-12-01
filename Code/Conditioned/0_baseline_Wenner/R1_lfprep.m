function prep = R1_lfprep(model)
%R1_LFPREP  Collects every parameter that depends on freq, its fully expanded expression,
% and the tissue-property parameters (names ending in _sigma, _epsilonr, optional _<n>).
p = model.param();
nm = cellstr(string(p.varnames()));
E = containers.Map('KeyType', 'char', 'ValueType', 'char');
for i = 1:numel(nm), E(nm{i}) = char(p.get(nm{i})); end
names = keys(E);
D = {};
for i = 1:numel(names)
    if any(strcmp(idtok(E(names{i})), 'freq')), D{end + 1} = names{i}; end %#ok<AGROW>
end
grew = true;
while grew
    grew = false;
    for i = 1:numel(names)
        n = names{i};
        if any(strcmp(D, n)), continue; end
        tk = idtok(E(n)); hit = false;
        for q = 1:numel(tk)
            if any(strcmp(D, tk{q})), hit = true; end
        end
        if hit, D{end + 1} = n; grew = true; end %#ok<AGROW>
    end
end
X = containers.Map('KeyType', 'char', 'ValueType', 'char');
for i = 1:numel(D), X(D{i}) = lf_expand(D{i}, E, D, 0); end
targets = {}; other = {};
for i = 1:numel(D)
    if ~isempty(regexp(D{i}, '(_sigma|_epsilonr)(_\d+)?$', 'once'))
        targets{end + 1} = D{i}; %#ok<AGROW>
    else
        other{end + 1} = D{i}; %#ok<AGROW>
    end
end
prep = struct('targets', {targets}, 'other', {other}, 'X', X);
fprintf('[lfprep] %d parameters, %d depend on freq, %d tissue-property targets, %d other\n', numel(names), numel(D), numel(targets), numel(other));
assert(numel(targets) >= 10, 'only %d frequency-dependent tissue-property parameters found', numel(targets));
end

function t = idtok(s)
t = regexp(s, '[A-Za-z_][A-Za-z0-9_]*', 'match');
end

function s = lf_expand(n, E, D, depth)
assert(depth < 12, 'parameter recursion too deep at %s', n);
s0 = E(n);
[tk, a, b] = regexp(s0, '[A-Za-z_][A-Za-z0-9_]*', 'match', 'start', 'end');
out = ''; pos = 1;
for i = 1:numel(tk)
    out = [out s0(pos:a(i) - 1)]; %#ok<AGROW>
    if any(strcmp(D, tk{i})) && ~strcmp(tk{i}, n)
        out = [out '(' lf_expand(tk{i}, E, D, depth + 1) ')']; %#ok<AGROW>
    else
        out = [out tk{i}]; %#ok<AGROW>
    end
    pos = b(i) + 1;
end
s = [out s0(pos:end)];
end
