function result=cached(stage,c,fn)
file=fullfile(c.paths.cache,[stage '_' c.signature '.mat']);
if c.resume&&isfile(file),s=load(file,'result');result=s.result;fprintf('Reused checked stage: %s\n',stage);return;end
fprintf('\nStage: %s\n',stage);result=fn();temp=[file '.tmp.mat'];save(temp,'result','-v7.3');movefile(temp,file,'f');
end
