function T=path_audit(root)
manifest=rev.source_manifest(root);name=strings(height(manifest),1);resolved=name;
for j=1:height(manifest)
 rel=manifest.RelativePath(j);[folder,stem]=fileparts(rel);
 if startsWith(folder,"+"),name(j)=replace(folder,"+","")+"."+stem;name(j)=replace(name(j),"/",".");
 elseif folder=="",name(j)=stem;
 else,continue;end
 resolved(j)=string(which(char(name(j))));expected=string(fullfile(root,char(rel)));
 assert(strcmpi(replace(resolved(j),'\','/'),replace(expected,'\','/')),'Finance:ShadowedFunction','%s resolves to %s; expected %s. Start from the new package folder.',name(j),resolved(j),expected);
end
keep=name~="";T=table(name(keep),resolved(keep),'VariableNames',{'Function','ResolvedPath'});
end
