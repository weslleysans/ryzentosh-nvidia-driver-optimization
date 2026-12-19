// Continuity Camera fix for a Hackintosh (AMD CPU spoofed as Penryn + NVIDIA NVDEC HEVC).
// Injected ONLY into /usr/libexec/ContinuityCaptureAgent with DYLD_INSERT_LIBRARIES (see install.sh).
//  1. hw.cpufamily: report a Skylake family to this process. AVConference's canDoHEVC() is false for the
//     Penryn family set by the kernel patch, so the Mac advertised no codec and the iPhone sent no video.
//  2. VideoToolbox: do not require a hardware HEVC decoder. NVDEC HEVC decodes key frames but fails every
//     P frame (-12909) in this stream, so the picture froze. The software decoder is fine for 640x480.
// Build: clang -dynamiclib -arch x86_64 -arch x86_64h -framework VideoToolbox -framework CoreMedia \
//        -framework CoreFoundation -o continuity-fix.dylib continuity-fix.c && codesign -f -s - continuity-fix.dylib
#include <sys/sysctl.h>
#include <string.h>
#include <stdint.h>
#include <VideoToolbox/VideoToolbox.h>

#define FAMILY_SKYLAKE 0x37fc219fu

int my_sysctlbyname(const char *n, void *o, size_t *ol, void *nw, size_t nl) {
    if (!strcmp(n, "hw.cpufamily") && o && ol && *ol >= 4) { *(uint32_t *)o = FAMILY_SKYLAKE; *ol = 4; return 0; }
    return sysctlbyname(n, o, ol, nw, nl);
}

extern OSStatus VTDecompressionSessionCreateWithOptions(CFAllocatorRef, CMVideoFormatDescriptionRef, CFDictionaryRef,
    CFDictionaryRef, const VTDecompressionOutputCallbackRecord *, CFDictionaryRef, VTDecompressionSessionRef *);

OSStatus my_create(CFAllocatorRef al, CMVideoFormatDescriptionRef fd, CFDictionaryRef spec, CFDictionaryRef attrs,
                   const VTDecompressionOutputCallbackRecord *cb, CFDictionaryRef opt, VTDecompressionSessionRef *out) {
    CFDictionaryRef use = spec; CFMutableDictionaryRef m = NULL;
    if (spec && CFDictionaryContainsKey(spec, kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder)) {
        m = CFDictionaryCreateMutableCopy(NULL, 0, spec);
        CFDictionaryRemoveValue(m, kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder);
        CFDictionarySetValue(m, kVTVideoDecoderSpecification_EnableHardwareAcceleratedVideoDecoder, kCFBooleanFalse);
        use = m;
    }
    OSStatus r = VTDecompressionSessionCreateWithOptions(al, fd, use, attrs, cb, opt, out);
    if (m) CFRelease(m);
    return r;
}

#define IP(n, o) {(void *)n, (void *)o}
__attribute__((used)) static struct { const void *r; const void *o; } interp[]
    __attribute__((section("__DATA,__interpose"))) = {
    IP(my_sysctlbyname, sysctlbyname), IP(my_create, VTDecompressionSessionCreateWithOptions)};
