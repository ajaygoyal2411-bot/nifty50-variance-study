function c=config(base,s)
c=base;c.version='2.1.1';c.schemaVersion=3;c.profile=s.profile;c.workers=s.workers;c.seed=26120601;
c.bootstrap=999;c.newSimulationReplications=1000;c.newSimulationCalibration=200;
c.auditHistories=[650 2600];c.auditHorizons=[1 20];c.hacLags=[20 40 60];
c.ordinaryGapMinutes=10;c.maxPathBridge=15;c.eventWindowShift=0;
c.repairEnvelope=true;c.priceRepairGuard=1e-6;c.fixedVarianceFloor=1e-12;
c.lpTolerance=1e-8;c.requireCompleteScenarios=true;c.diagnosticLogBootstrap=false;
c.models={'Mean22','EWMA','HAR','Ridge','ElasticNet','Bag','Boost','GammaLog'};
c.degradeReplications=50;c.maxDegradePanels=60;c.pngDPI=600;
c.tuningFreeze=c.calibrationStart;c.checkOnly=false;
if isfield(s,'checkOnly'),c.checkOnly=logical(s.checkOnly);end
assert(ismember(string(c.profile),["pilot","full"]),'Finance:Profile','Use pilot or full.');
assert(isscalar(c.workers)&&c.workers>=0&&c.workers==floor(c.workers),'Finance:Workers','workers must be a nonnegative integer.');
c.parallel=c.workers>0;
c.events=table([datetime(2020,3,13);datetime(2020,3,23)],[562;599],[622;658], ...
 ["NSE circuit-breaker and reopening auction; vendor-aligned";"NSE circuit-breaker and reopening auction; vendor-aligned"], ...
 'VariableNames',{'Date','StartMinute','EndMinute','Basis'});
if strcmp(c.profile,'pilot')
 c.bootstrap=99;c.newSimulationReplications=30;c.newSimulationCalibration=30;
 c.auditHistories=650;c.degradeReplications=5;c.maxDegradePanels=8;
end
end
