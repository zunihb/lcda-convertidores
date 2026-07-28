repoRoot = fileparts(fileparts(mfilename("fullpath")));
unitSuite = testsuite(fullfile(repoRoot,"tests","matlab"), ...
    IncludeSubfolders=true);
pll8Suite = testsuite(fullfile(repoRoot,"modulos","pll","pll8", ...
    "matlab","tests"),IncludeSubfolders=true);
results = run([unitSuite;pll8Suite]);
disp(results);
assertSuccess(results);
