function R = run_finance_study(c)
%RUN_FINANCE_STUDY Complete research pipeline; no manual extraction required.
if nargin==0, c=fin.config('D:\FinanceProject'); end
assert(isfolder(c.root),'Finance:Root','Project directory does not exist: %s',c.root);
if strcmpi(c.profile,'pilot')
 c.bootstrap=99; c.simReplications=30; c.simCalibration=20; c.simBootstrap=49;
 c.simHistory=300; c.degradeReplications=5; c.maxDegradePanels=8;
end
names={'metadata','cache','results','figures','tables','reports','logs','extracted'};
for k=1:numel(names), c.paths.(names{k})=fullfile(c.root,names{k}); if ~isfolder(c.paths.(names{k})),mkdir(c.paths.(names{k}));end,end
c.runID=char(datetime('now','Format','yyyyMMdd_HHmmss'));
diaryFile=fullfile(c.paths.logs,['run_' c.runID '.txt']); diary(diaryFile); cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
rng(c.seed,'twister'); fprintf('Finance study %s, %s profile\n',c.version,c.profile);
c=fin.environment(c); fin.selftest(c);
% Exact configuration/source identity controls all analysis caches.
c.codeHash=fin.util('codehash',fileparts(mfilename('fullpath')));
[c,manifest]=fin.ingest('extract',c);
override=fullfile(c.paths.metadata,'expiry_overrides.csv');c.expiryOverrideHash='none';
if isfile(override),c.expiryOverrideHash=fin.util('hashfile',override,'SHA-256');end
c.signature=fin.util('hashtext',jsonencode(orderfields(rmfield(c,'runID'))));
save(fullfile(c.paths.results,['configuration_' c.runID '.mat']),'c','manifest');
fin.util('json',fullfile(c.paths.results,['configuration_' c.runID '.json']),c);
[spot,files,expiry,quality]=fin.ingest('import',c,manifest);
D=fin.targets(spot,c);
[P,contracts]=fin.ingest('panels',c,files,expiry,D);
M=fin.cached('measurement',c,@()fin.measure('market',P,c));
F=fin.cached('forecasts',c,@()fin.forecast(D,M,c));
U=fin.cached('premium',c,@()fin.inference('market',M,F,D,c));
G=fin.cached('degradation',c,@()fin.degrade(P,M,F,c));
S=fin.cached('simulation',c,@()fin.simulate(c));
A=fin.inference('aggregate',U,F,G,D,c);
R=struct('config',c,'manifest',manifest,'files',files,'expiry',expiry, ...
 'quality',quality,'contracts',contracts,'daily',D,'panels',P,'measure',M, ...
 'forecasts',F,'premium',U,'degradation',G,'simulation',S,'aggregate',A);
fin.outputs(R,c);
save(fullfile(c.paths.results,['study_' c.runID '.mat']),'R','-v7.3');
fprintf('\nFinished. Read reports/STUDY_STATUS.md and tables/Paper_Tables.xlsx.\n');
end
