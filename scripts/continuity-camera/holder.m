#import <AVFoundation/AVFoundation.h>
// Mantem um cliente na Camera de Continuidade enquanto o iPhone estiver disponivel (cabo ligado),
// para o iPhone entrar no modo "conectado" e o FaceTime/Photo Booth pegarem o video ja ativo.
@interface O:NSObject<AVCaptureVideoDataOutputSampleBufferDelegate>@end
@implementation O -(void)captureOutput:(AVCaptureOutput*)o didOutputSampleBuffer:(CMSampleBufferRef)s fromConnection:(AVCaptureConnection*)c{}@end
static AVCaptureDevice* find(void){
 for(AVCaptureDevice*c in [AVCaptureDeviceDiscoverySession discoverySessionWithDeviceTypes:@[AVCaptureDeviceTypeExternal] mediaType:AVMediaTypeVideo position:AVCaptureDevicePositionUnspecified].devices)
  if([c.localizedName hasPrefix:@"Câmera do"]) return c; return nil; }
int main(void){@autoreleasepool{
 setvbuf(stdout,NULL,_IOLBF,0); O*o=[O new]; AVCaptureSession*s=nil; NSString*cur=nil;
 for(;;){ @autoreleasepool{
  AVCaptureDevice*d=find();
  if(d && !s){ NSError*e=nil; AVCaptureDeviceInput*in=[AVCaptureDeviceInput deviceInputWithDevice:d error:&e]; if(in){ s=[AVCaptureSession new]; [s addInput:in]; AVCaptureVideoDataOutput*out=[AVCaptureVideoDataOutput new]; [out setSampleBufferDelegate:o queue:dispatch_get_global_queue(0,0)]; [s addOutput:out]; [s startRunning]; cur=d.uniqueID; printf("iniciado %s\n",d.localizedName.UTF8String);} else { printf("sem input: %s - reiniciando processo\n",e.localizedDescription.UTF8String); exit(1);} }
  else if(s && (!d || ![d.uniqueID isEqual:cur])){ [s stopRunning]; printf("parado (camera sumiu) - reiniciando processo\n"); exit(0); }
  [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:2]]; }}}}
