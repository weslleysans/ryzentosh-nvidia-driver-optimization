// When the iPhone (Continuity) microphone appears it becomes the default input. No polling: it only reacts to changes of the audio device list.
#include <CoreAudio/CoreAudio.h>
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
#include <string.h>
static AudioObjectPropertyAddress A(AudioObjectPropertySelector s,AudioObjectPropertyScope sc){AudioObjectPropertyAddress a={s,sc,kAudioObjectPropertyElementMain};return a;}
static int hasInput(AudioDeviceID d){AudioObjectPropertyAddress a=A(kAudioDevicePropertyStreamConfiguration,kAudioObjectPropertyScopeInput);UInt32 sz=0;if(AudioObjectGetPropertyDataSize(d,&a,0,0,&sz)||!sz)return 0;AudioBufferList*b=malloc(sz);AudioObjectGetPropertyData(d,&a,0,0,&sz,b);int n=0;for(UInt32 i=0;i<b->mNumberBuffers;i++)n+=b->mBuffers[i].mNumberChannels;free(b);return n>0;}
static void check(void){
  AudioObjectPropertyAddress a=A(kAudioHardwarePropertyDevices,kAudioObjectPropertyScopeGlobal);UInt32 sz=0;
  AudioObjectGetPropertyDataSize(kAudioObjectSystemObject,&a,0,0,&sz);int n=sz/sizeof(AudioDeviceID);AudioDeviceID*ids=malloc(sz);
  AudioObjectGetPropertyData(kAudioObjectSystemObject,&a,0,0,&sz,ids);
  for(int i=0;i<n;i++){ if(!hasInput(ids[i]))continue;
    CFStringRef nm=NULL;UInt32 s=sizeof nm;AudioObjectPropertyAddress an=A(kAudioObjectPropertyName,kAudioObjectPropertyScopeGlobal);
    AudioObjectGetPropertyData(ids[i],&an,0,0,&s,&nm); if(!nm)continue;
    UInt32 tr=0;s=sizeof tr;AudioObjectPropertyAddress at=A(kAudioDevicePropertyTransportType,kAudioObjectPropertyScopeGlobal);AudioObjectGetPropertyData(ids[i],&at,0,0,&s,&tr);
    char b[256]={0};CFStringGetCString(nm,b,sizeof b,kCFStringEncodingUTF8);CFRelease(nm);
    CFStringRef mf=NULL;s=sizeof mf;AudioObjectPropertyAddress am=A(kAudioObjectPropertyManufacturer,kAudioObjectPropertyScopeGlobal);AudioObjectGetPropertyData(ids[i],&am,0,0,&s,&mf);
    char mb[64]={0};if(mf){CFStringGetCString(mf,mb,sizeof mb,kCFStringEncodingUTF8);CFRelease(mf);}
    // Continuity microphone: made by Apple and named "Microfone do <nome>" (pt) or containing "iPhone". Other mics (USB, built-in) are left alone.
    if(!strcmp(mb,"Apple Inc.") && (strstr(b,"Microfone do ")==b || strstr(b,"iPhone"))){
      AudioDeviceID cur=0;s=sizeof cur;AudioObjectPropertyAddress ad=A(kAudioHardwarePropertyDefaultInputDevice,kAudioObjectPropertyScopeGlobal);AudioObjectGetPropertyData(kAudioObjectSystemObject,&ad,0,0,&s,&cur);
      if(cur!=ids[i]){AudioDeviceID d=ids[i];OSStatus r=AudioObjectSetPropertyData(kAudioObjectSystemObject,&ad,0,0,sizeof d,&d);printf("entrada padrao -> %s (status %d)\n",b,(int)r);fflush(stdout);}
      break; } }
  free(ids);}
static OSStatus cb(AudioObjectID o,UInt32 n,const AudioObjectPropertyAddress*a,void*c){ dispatch_after(dispatch_time(DISPATCH_TIME_NOW,20*NSEC_PER_MSEC),dispatch_get_main_queue(),^{check();}); return 0;}
int main(){AudioObjectPropertyAddress a=A(kAudioHardwarePropertyDevices,kAudioObjectPropertyScopeGlobal);
  AudioObjectAddPropertyListener(kAudioObjectSystemObject,&a,cb,0);check();CFRunLoopRun();return 0;}
