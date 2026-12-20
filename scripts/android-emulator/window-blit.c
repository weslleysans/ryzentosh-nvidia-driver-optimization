/* Android emulator window shows black on the NullMoth NVIDIA driver (NVMTL): the gfxstream shader that draws the
 * guest screen into the window renders black, although the guest textures are correct. This hook replaces that
 * one draw (glDrawElements with 6 indices into the window framebuffer) by a glBlitFramebuffer of the bound texture.
 * Build: clang -dynamiclib -o window-blit.dylib window-blit.c -framework OpenGL -Wno-deprecated */
#define GL_SILENCE_DEPRECATION
#include <OpenGL/OpenGL.h>
#include <OpenGL/gl3.h>
static void my_drawElements(GLenum m,GLsizei c,GLenum t,const void*i){
  GLint fb0; glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING,&fb0);
  if(fb0==0 && c==6){
    GLint tx,vp[4],rf; glGetIntegerv(GL_TEXTURE_BINDING_2D,&tx); glGetIntegerv(GL_VIEWPORT,vp); glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING,&rf);
    GLint tw=0,th=0; glGetTexLevelParameteriv(GL_TEXTURE_2D,0,GL_TEXTURE_WIDTH,&tw); glGetTexLevelParameteriv(GL_TEXTURE_2D,0,GL_TEXTURE_HEIGHT,&th);
    static GLuint f=0; if(!f) glGenFramebuffers(1,&f);
    glBindFramebuffer(GL_READ_FRAMEBUFFER,f);
    glFramebufferTexture2D(GL_READ_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,tx,0);
    glBlitFramebuffer(0,0,tw,th,0,vp[3],vp[2],0,GL_COLOR_BUFFER_BIT,GL_LINEAR);
    glBindFramebuffer(GL_READ_FRAMEBUFFER,rf);
    return;
  }
  glDrawElements(m,c,t,i);
}
__attribute__((used)) static struct{const void*n;const void*o;} interposers[] __attribute__((section("__DATA,__interpose"))) = {{(const void*)my_drawElements,(const void*)glDrawElements}};
