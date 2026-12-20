/* Cria os vCPUs na ordem de criacao das threads do QEMU (que e a ordem do cpu_index), em vez da ordem de
 * arrival em hv_vcpu_create (corrida). Junta as N arrivals, ordena pelo endereco do pthread_t e cria em fila. */
#include <Hypervisor/hv.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#define MAXN 16
static pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
static pthread_t arr[MAXN]; static int narr=0, nexp=0, turn=0; static int desc=1, sorted=0;
static int cmp(const void*a,const void*b){ unsigned long x=(unsigned long)*(pthread_t*)a,y=(unsigned long)*(pthread_t*)b; return x<y?-1:x>y; }
static hv_return_t my_create(hv_vcpuid_t *vcpu, uint64_t flags){
  const char*e=getenv("VCPUORDER_N"); nexp=e?atoi(e):0; if(getenv("VCPUORDER_ASC")) desc=0;
  if(nexp<2||nexp>MAXN) return hv_vcpu_create(vcpu,flags);
  pthread_t me=pthread_self(); 
  pthread_mutex_lock(&mu);
  arr[narr++]=me;
  struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=5;
  if(narr==nexp){ qsort(arr,narr,sizeof arr[0],cmp); if(desc) for(int i=0;i<narr/2;i++){pthread_t t=arr[i];arr[i]=arr[narr-1-i];arr[narr-1-i]=t;} sorted=1; pthread_cond_broadcast(&cv); }
  while(narr<nexp && !pthread_equal(me,me)) ;
  while(!sorted){ if(pthread_cond_timedwait(&cv,&mu,&ts)){ if(!sorted){ qsort(arr,narr,sizeof arr[0],cmp); if(desc) for(int i=0;i<narr/2;i++){pthread_t t=arr[i];arr[i]=arr[narr-1-i];arr[narr-1-i]=t;} sorted=1; nexp=narr; } break; } }
  int pos=-1; for(int i=0;i<narr;i++) if(pthread_equal(arr[i],me)) pos=i;
  while(turn!=pos){ if(pthread_cond_timedwait(&cv,&mu,&ts)) break; }
  hv_return_t r=hv_vcpu_create(vcpu,flags);
  turn++; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
  return r;
}
__attribute__((used)) static struct{const void*n;const void*o;} ip[] __attribute__((section("__DATA,__interpose"))) = {{(const void*)my_create,(const void*)hv_vcpu_create}};
