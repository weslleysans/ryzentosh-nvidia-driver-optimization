#import <AVFoundation/AVFoundation.h>
// Mantem um cliente na Camera de Continuidade enquanto o iPhone estiver disponivel (cabo ligado),
// para o iPhone entrar no modo "conectado" e o FaceTime/Photo Booth pegarem o video ja ativo.
static volatile int g_frames=0;
@interface O:NSObject<AVCaptureVideoDataOutputSampleBufferDelegate>@end
@implementation O -(void)captureOutput:(AVCaptureOutput*)o didOutputSampleBuffer:(CMSampleBufferRef)s fromConnection:(AVCaptureConnection*)c{g_frames++;}@end
static AVCaptureDevice* find(void){
 for(AVCaptureDevice*c in [AVCaptureDeviceDiscoverySession discoverySessionWithDeviceTypes:@[AVCaptureDeviceTypeExternal] mediaType:AVMediaTypeVideo position:AVCaptureDevicePositionUnspecified].devices)
  if([c.localizedName hasPrefix:@"Câmera do"]) return c; return nil; }
int main(void){@autoreleasepool{
 setvbuf(stdout,NULL,_IOLBF,0);
 AVAuthorizationStatus st=[AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo]; printf("autorizacao camera: %ld\n",(long)st);
 if(st==AVAuthorizationStatusNotDetermined){ dispatch_semaphore_t sem=dispatch_semaphore_create(0); [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL g){printf("permissao pedida: %d\n",g); dispatch_semaphore_signal(sem);}]; dispatch_semaphore_wait(sem,DISPATCH_TIME_FOREVER);} 
 if([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo]!=AVAuthorizationStatusAuthorized){ printf("sem permissao de camera - aguardando\n"); sleep(30); exit(4);} O*o=[O new]; AVCaptureSession*s=nil; NSString*cur=nil; NSDate*t0=nil;
 for(;;){ @autoreleasepool{
  AVCaptureDevice*d=find();
  if(d && !s){ NSError*e=nil; AVCaptureDeviceInput*in=[AVCaptureDeviceInput deviceInputWithDevice:d error:&e]; if(in){ s=[AVCaptureSession new]; [s addInput:in]; AVCaptureVideoDataOutput*out=[AVCaptureVideoDataOutput new]; [out setSampleBufferDelegate:o queue:dispatch_get_global_queue(0,0)]; [s addOutput:out]; [s startRunning]; cur=d.uniqueID; t0=[NSDate date]; g_frames=0; printf("iniciado %s\n",d.localizedName.UTF8String);} else { printf("sem input: %s - reiniciando processo\n",e.localizedDescription.UTF8String); exit(1);} }
  else if(s && (!d || ![d.uniqueID isEqual:cur])){ [s stopRunning]; printf("parado (camera sumiu) - reiniciando processo\n"); exit(0); }
  if(s && g_frames==0 && -[t0 timeIntervalSinceNow]>12){ printf("sem quadros ha 12 s - reiniciando processo\n"); exit(3);} 
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:2]]; }}}}
