function T=source_manifest(root)
f=dir(fullfile(root,'**','*.m'));relative=strings(numel(f),1);hash=relative;bytes=zeros(numel(f),1);
for j=1:numel(f)
 p=fullfile(f(j).folder,f(j).name);relative(j)=replace(string(p(numel(root)+2:end)),filesep,'/');
 hash(j)=fin.util('hashfile',p,'SHA-256');bytes(j)=f(j).bytes;
end
T=sortrows(table(relative,hash,bytes,'VariableNames',{'RelativePath','SHA256','Bytes'}),'RelativePath');
end
