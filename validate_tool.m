function validate_tool(outDir)
%VALIDATE_TOOL  Test tcs56_assess against the manual classification of Appendix A.
%
%   validate_tool(outDir) runs tcs56_assess on the course list of each of the
%   19 programmes in Appendix A (titles, credits and course type; Appendix A
%   holds no synopses) and writes the tool's result next to the manual
%   classification. Three reference-data conditions are used:
%
%     full   all 19 programmes are in the reference data (the programme under
%            test included). This only checks that the tool reproduces
%            Appendix A when the answer is available to it.
%     loio   leave one institution out: every programme of the institution
%            under test is removed from the reference data first.
%     title  no reference data at all: title keywords only.
%
%   Output files (CSV): validation_items.csv, validation_programmes.csv and
%   validation_courses.csv in outDir (default ./validation_output).
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'code'));
if nargin < 1 || isempty(outDir), outDir = fullfile(here, 'validation_output'); end
if ~exist(outDir, 'dir'), mkdir(outDir); end
% work in the system temporary folder and copy the results at the end, so
% that a synchronised folder (OneDrive, Dropbox) cannot lock files in use
work = fullfile(tempdir, 'tcs56_validation'); if ~exist(work, 'dir'), mkdir(work); end
tmp = fullfile(work, 'tmp'); if ~exist(tmp, 'dir'), mkdir(tmp); end
md = fullfile(here, 'data', 'Appendix_A_Anonymized_v14_submission.md');
cfg = tcs56_config();
items = [cfg.physItems(:,1); cfg.profItems(:,1)]; nP = size(cfg.physItems,1); nI = numel(items);

R = tcs56_tool(md, 'Excel', false, 'Figures', false, 'Verbose', false, 'OutDir', tmp);
P = R.programmes; nProg = numel(P);

% ---- split the markdown into a preamble and one block per programme
txt = fileread(md); L = regexp(txt, '\r?\n', 'split');
hdr = zeros(1, 0); sec = {};
for n = 1:numel(L)
    s = strrep(strtrim(L{n}), '\*', '*');
    tok = regexp(s, '^\*\*\*([A-D]\.\d+)\s+(.*?)\*\*\*$', 'tokens', 'once');
    if ~isempty(tok), hdr(end+1) = n; sec{end+1} = tok{1}; end %#ok<AGROW>
end
assert(numel(hdr) == nProg, 'programme headers not found');
stop = [hdr(2:end) - 1, numel(L)];

fi = fopen(fullfile(work, 'validation_items.csv'), 'w');
fprintf(fi, 'condition,sec,level,item_no,scope,manual,tool,tool_confidence\n');
fp = fopen(fullfile(work, 'validation_programmes.csv'), 'w');
fprintf(fp, 'condition,sec,institution,degree,level,factor,manual_CU,tool_CU,manual_CorePM,tool_CorePM,manual_AchPM,tool_AchPM,manual_phys_items,tool_phys_items,manual_prof_items,tool_prof_items\n');
fc = fopen(fullfile(work, 'validation_courses.csv'), 'w');
fprintf(fc, 'condition,sec,course,manual_items,tool_items,route\n');

conds = {'full', 'loio', 'title'};
for ci = 1:numel(conds)
    cond = conds{ci};
    for i = 1:nProg
        p = P(i);
        % reference data for this condition
        switch cond
            case 'full',  keep = true(1, nProg);
            case 'loio',  keep = ~strcmp({P.institution}, p.institution);
            case 'title', keep = false(1, nProg);
        end
        ref = fullfile(tmp, sprintf('ref_%s_%s.md', cond, strrep(p.sec, '.', '_')));
        out = L(1:hdr(1) - 1);
        for k = 1:nProg
            if keep(k), out = [out, L(hdr(k):stop(k))]; end %#ok<AGROW>
        end
        if ~any(keep)   % the parser needs one programme: a dummy with no TCS-56 course
            out = [out, {'***A.1 Dummy: None***', '', '***Other courses***', '', ...
                '  1    Zzzzzz placeholder    1    (none)    ---', ''}]; %#ok<AGROW>
        end
        f = fopen(ref, 'w'); fprintf(f, '%s\n', out{:}); fclose(f);
        % input course list: title, credits, course type
        c = p.courses; n = numel(c.Course);
        csv = fullfile(tmp, sprintf('in_%s.csv', strrep(p.sec, '.', '_')));
        f = fopen(csv, 'w'); fprintf(f, 'Course,CU,Type\n');
        for k = 1:n
            fprintf(f, '"%s",%g,%s\n', strrep(c.Course{k}, '"', ''''), c.CU(k), c.CourseType{k});
        end
        fclose(f);
        fac = p.cuFactor; if isempty(fac) || any(isnan(fac)), fac = 1; end
        fac = mean(fac);
        args = {'Programme', p.sec, 'Level', R.metrics.Level{i}, 'CreditFactor', fac, ...
            'AppendixFile', ref, 'OutDir', tmp, 'Excel', false, 'Figure', false, 'Report', false, 'Verbose', false};
        Creq = R.metrics.CreditRequirement_C(i); if ~isnan(Creq), args = [args, {'CreditRequirement', Creq}]; end %#ok<AGROW>
        Kof = R.metrics.Compulsory_K_official(i); if ~isnan(Kof), args = [args, {'CompulsoryCredit', Kof}]; end %#ok<AGROW>
        A = tcs56_assess(csv, args{:});
        % items
        for j = 1:nI
            man = regexprep(p.cov{j}, '\s*\(elective only\)', '');
            fprintf(fi, '%s,%s,%s,%d,%s,%s,%s,%s\n', cond, p.sec, R.metrics.Level{i}, j, ...
                ternary_(j <= nP, 'PM', 'PC'), man, A.items.Coverage{j}, A.items.Confidence{j});
        end
        % programme measures
        mm = A.metrics;
        fprintf(fp, '%s,%s,%s,"%s",%s,%g,%s,%g,%g,%g,%g,%g,%g,%g,%g,%g\n', cond, p.sec, p.institution, p.degree, ...
            R.metrics.Level{i}, fac, numstr(R.metrics.PhysMathsCU_MYequiv, i), mm.physCU, ...
            R.metrics.CorePM_pct(i), mm.CorePM, R.metrics.AchPM_pct(i), mm.AchPM, ...
            R.metrics.PhysMathsItemsCovered_of15(i), mm.physCovered, R.metrics.ProfClinicalItemsCovered_of12(i), mm.profCovered);
        % courses
        for k = 1:n
            mi = regexp(c.TCS56_Items{k}, ';\s*', 'split'); mj = [];
            for q = 1:numel(mi)
                w = find(strcmp(items, strtrim(mi{q})));
                if isempty(w) && ~isempty(strtrim(mi{q}))
                    w = find(cellfun(@(s) ~isempty(strfind(mi{q}, s)), items))';
                end
                mj = [mj, w(:)']; %#ok<AGROW>
            end
            fprintf(fc, '%s,%s,"%s",%s,%s,%s\n', cond, p.sec, strrep(c.Course{k}, '"', ''''), ...
                strjoin(arrayfun(@num2str, unique(mj), 'UniformOutput', false), ' '), ...
                strjoin(arrayfun(@num2str, A.raw(k).idx, 'UniformOutput', false), ' '), ...
                strjoin(A.raw(k).route, '|'));
        end
    end
    fprintf('condition %s done\n', cond);
end
fclose(fi); fclose(fp); fclose(fc);
nm = {'validation_items.csv', 'validation_programmes.csv', 'validation_courses.csv'};
for k = 1:numel(nm), copyfile(fullfile(work, nm{k}), fullfile(outDir, nm{k})); end
fprintf('Results written to %s\n', outDir);
end

function out = ternary_(c, a, b)
if c, out = a; else, out = b; end
end

function s = numstr(v, i)
if iscell(v), v = v{i}; else, v = v(i); end
if ischar(v), s = ['"' v '"']; else, s = sprintf('%g', v); end
end
