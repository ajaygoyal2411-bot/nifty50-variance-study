function [C,P,err]=heston(K,S,tau,r,kappa,theta,xi,rho,v0,jump)
% Fourier pricing, stable little-Heston-trap CF; optional compensated jumps.
if nargin<10,jump=[0 0 0];end
C=price(512);P=C-exp(-r*tau)*(S*exp(r*tau)-K(:));
if nargout>2,ref=price(1024);err=max(abs(ref-C));else,err=NaN;end
 function calls=price(N)
  U=160;u=((1:N)'-.5)*U/N;phi=cf(u);phi1=cf(u-1i)/(S*exp(r*tau));
  e=exp(-1i*u*log(K(:))');P2=.5+sum(real(e.*(phi./(1i*u))),1)*(U/N)/pi;
  P1=.5+sum(real(e.*(phi1./(1i*u))),1)*(U/N)/pi;
  calls=(S*P1-exp(-r*tau)*K(:)'.*P2)';
 end
 function z=cf(u)
  a=kappa*theta;b=kappa-rho*xi*1i*u;d=sqrt(b.^2+xi^2*(u.^2+1i*u));
  g=(b-d)./(b+d);ed=exp(-d*tau);
  A=1i*u*(log(S)+r*tau)+a/xi^2*((b-d)*tau-2*log((1-g.*ed)./(1-g)));
  D=(b-d)/xi^2.*((1-ed)./(1-g.*ed));
  lam=jump(1);mu=jump(2);sig=jump(3);comp=exp(mu+.5*sig^2)-1;
  z=exp(A+D*v0+lam*tau*(exp(1i*u*mu-.5*sig^2*u.^2)-1-1i*u*comp));
 end
end
