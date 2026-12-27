// Terrain-only screen ray audit. No game renderer, shadows, foliage, actors or settlements.
// Rays intersect the exact 2m triangular local sample. Outside-sample rays are unknown.
#include <iostream>
#include <cmath>
#include <vector>
#include <array>
#include <string>
#include <iomanip>
using namespace std;
struct V {double x,y,z; V operator+(V b) const{return{x+b.x,y+b.y,z+b.z};} V operator-(V b) const{return{x-b.x,y-b.y,z-b.z};} V operator*(double s)const{return{x*s,y*s,z*s};}};
double dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
V unit(V a){return a*(1/sqrt(dot(a,a)));}
int nx,nz,xmin,zmin;
double height(const vector<double>&g,double x,double z){
  double u=(x-xmin)*.5,v=(z-zmin)*.5;int i=floor(u),j=floor(v);
  if(i<0||j<0||i>=nx-1||j>=nz-1)return NAN;
  u-=i;v-=j;
  double a=g[i*nz+j],b=g[(i+1)*nz+j],c=g[i*nz+j+1],d=g[(i+1)*nz+j+1];
  return u+v<=1?a*(1-u-v)+b*u+c*v:d*(u+v-1)+b*(1-v)+c*(1-u);
}
// March through grid, with 0.125m samples and bisect first crossing.
// Sample misses of grazing triangles are possible; not graphical evidence.
double hit(const vector<double>&g,V eye,V dir,double far){
  double prev=.05;
  for(double t=.05;t<=far;t+=.125){
    V q=eye+dir*t;double h=height(g,q.x,q.z);
    if(!isfinite(h))return -1;
    if(q.y<=h){double a=prev,b=t;for(int k=0;k<12;k++){double m=(a+b)*.5;V p=eye+dir*m;double h2=height(g,p.x,p.z);if(isfinite(h2)&&p.y<=h2)b=m;else a=m;}return (a+b)*.5;}
    prev=t;
  } return -1;
}
struct Cam{string name;V eye,focus;double fov,far;};
int main(){
 cin>>nx>>nz>>xmin>>zmin;vector<double> base(nx*nz);for(auto &h:base)cin>>h;
 int ncam;cin>>ncam;vector<Cam> cams(ncam);for(auto &c:cams)cin>>c.name>>c.eye.x>>c.eye.y>>c.eye.z>>c.focus.x>>c.focus.y>>c.focus.z>>c.fov>>c.far;
 int n;cin>>n;cout<<fixed<<setprecision(6)<<"[\n";
 const int w=640,h=360;
 vector<vector<double>> basehit(ncam,vector<double>(w*h,-1));
 vector<vector<V>> ray(ncam,vector<V>(w*h));
 for(int ci=0;ci<ncam;ci++){auto c=cams[ci];auto f=unit(c.focus-c.eye),r=unit(cross(f,{0,1,0})),u=cross(r,f);double tanv=tan(c.fov*3.141592653589793/360);
    for(int py=0;py<h;py++)for(int px=0;px<w;px++){double sx=((px+.5)/w*2-1)*tanv*w/h,sy=(1-(py+.5)/h*2)*tanv;
      V d=unit(f+r*sx+u*sy);ray[ci][py*w+px]=d;basehit[ci][py*w+px]=hit(base,c.eye,d,c.far);
    }
 }
 for(int k=0;k<n;++k){double x,z,rx,rz,amp;cin>>x>>z>>rx>>rz>>amp;vector<double> g=base,delta(nx*nz,0);
   for(int i=0;i<nx;i++)for(int j=0;j<nz;j++){double dx=(xmin+2*i-x)/rx,dz=(zmin+2*j-z)/rz,q=dx*dx+dz*dz;if(q<1){double d=amp*(1-q)*(1-q);g[i*nz+j]+=d;delta[i*nz+j]=d;}}
   if(k)cout<<",\n";cout<<"{\"center\":["<<x<<","<<z<<"],\"radii\":["<<rx<<","<<rz<<"],\"height\":"<<amp<<",\"views\":[";
   for(int ci=0;ci<ncam;ci++){auto c=cams[ci];
    int local=0,affected=0,changed=0,newhit=0,baseline=0;double maxDelta=0;
    for(int py=0;py<h;py++)for(int px=0;px<w;px++){
      V d=ray[ci][py*w+px];
      double a=basehit[ci][py*w+px];if(a>=0)baseline++;
      // Conservative rect ray test to avoid expensive repeat when profile not on ray.
      double t0=0,t1=a>=0?a+.125:c.far;bool in=true;
      for(int axis=0;axis<2;axis++){double o=axis?c.eye.z:c.eye.x,v=axis?d.z:d.x,lo=(axis?z-rz:x-rx)-3,hi=(axis?z+rz:x+rx)+3;if(abs(v)<1e-12){if(o<lo||o>hi)in=false;continue;}double tlo=(lo-o)/v,thi=(hi-o)/v;if(tlo>thi)swap(tlo,thi);t0=max(t0,tlo);t1=min(t1,thi);if(t0>t1)in=false;}
      if(!in)continue;
      double b=hit(g,c.eye,d,c.far);
      if(b<0)continue;
      V q=c.eye+d*b;double raised=height(delta,q.x,q.z);if(!isfinite(raised)||raised<.01)continue;
      local++;if(raised>=.10)affected++;if(a<0)newhit++;else if(a-b>=.25)changed++;
      if(a>=0)maxDelta=max(maxDelta,a-b);
    }
    if(ci)cout<<",";cout<<"{\"camera\":\""<<c.name<<"\",\"pixels\":"<<w*h<<",\"base_local_terrain\":"<<baseline<<",\"profile_visible_1cm\":"<<local<<",\"profile_visible_10cm\":"<<affected<<",\"nearer_25cm\":"<<changed<<",\"new_local_terrain_hit\":"<<newhit<<",\"max_ray_depth_change_m\":"<<maxDelta<<"}";
   }cout<<"]}";
 }cout<<"\n]\n";
}
