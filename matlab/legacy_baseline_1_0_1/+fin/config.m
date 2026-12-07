function c = config(root)
% All inferential choices are saved before final evaluation.
c.version='1.0.1'; c.root=char(root); c.profile='full'; c.seed=730241;
c.parallel=true; c.workers=2; c.resume=true; c.strictToolboxes=true;
c.minimumTraining=200; c.refitEvery=5; c.bootstrap=999;
c.simReplications=1000; c.simBootstrap=199; c.simHistory=650;
c.simStepsPerDay=75; c.simCalibration=200; c.simMaturities=20; % Add 10 only for an explicitly extended horizon analysis.
c.degradeReplications=50; c.maxDegradePanels=120;
c.frequencies=[1 5 10 15]; c.cutoff=15*60+20; c.open=9*60+15; c.close=15*60+30;
% Timing assumptions are NOT claimed to be verified vendor metadata.
c.optionLabelShift=1; c.spotLabelShift=0; c.timingShifts=[0 1];
c.barAges=[0 1 5]; c.primaryAge=1; c.indexAge=1;
c.minDTE=7; c.maxDTE=35; c.stressDTE=[1 6];
c.minStrikes=5; c.maxLogGap=.04; c.rates=[0 .04 .06 .08 .10]; c.referenceRate=.06;
c.priceRelative=[0 .01 .03]; c.priceAbsolute=.05;
c.tailFractions=[.25 .75]; c.forwardRelative=[-.001 0 .001];
c.blockLengths=[25 40 60]; c.blockLength=40; c.alpha=.05;
c.calibrationStart=datetime(2019,1,1); c.testStart=datetime(2020,1,1);
c.endDate=datetime(2020,12,31); c.autoExpiryMetadata=true;
c.models={'Mean22','EWMA','HAR','Ridge','ElasticNet','Bag','Boost'};
c.font='Times New Roman'; c.fontSize=12; c.figureWidth=7.2; c.figureHeight=8.8;
c.paperFigureLimit=10; c.paperTableLimit=10;
c.daysPerYear=365; c.numericFloor=1e-12; c.solverTolerance=1e-8;
c.maxExtractionDepth=8; c.maxUncompressedGB=15;
end
