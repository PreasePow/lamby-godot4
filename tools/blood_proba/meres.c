#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#include "x86_64-unknown-linux-gnu.h"
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e3+t.tv_nsec/1e6;}
int main(void){FILE*f=fopen("/tmp/bl/adat.bin","rb");unsigned n;fread(&n,4,1,f);size_t k=(size_t)n*3;float*p=malloc(k*4),*m=malloc(k*4),*o=malloc(k*4),*g=malloc(k*4);fread(p,4,k,f);fread(m,4,k,f);fclose(f);
f=fopen("/tmp/bl/gd.bin","rb");fread(g,4,k,f);fclose(f);size_t t=1;while(t<n*2ul)t*=2;unsigned*h=malloc(n*4ul),*tb=malloc(t*4);double best=1e9;
for(int r=0;r<10;r++){double a=now();lh_simit(p,k,m,k,o,k,h,n,tb,t);a=now()-a;if(a<best)best=a;}
double e=0;size_t rossz=0;for(size_t i=0;i<k;i++){double d=fabs(o[i]-g[i]);if(d>e)e=d;if(d>1e-3)rossz++;}
printf("Blood: %u pont, %.2f ms, trap %d, legnagyobb elteres %g, rossz %zu\n",n,best,(int)blood_last_trap_code(),e,rossz);}
