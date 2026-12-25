// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0
//
// Dynamic EGL + OpenGL ES 3.1 loader for headless software/hardware GLES.
// Loads libEGL.so.1 and libGLESv2.so.2 at run time on Unix; reports
// unavailable cleanly on platforms without EGL/GLESv2.

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char g_gl_error[512] = "";

static void set_gl_error(const char *msg) {
  if (!msg) {
    g_gl_error[0] = '\0';
    return;
  }
  snprintf(g_gl_error, sizeof(g_gl_error), "%s", msg);
}

int64_t mwg_gl_error_copy(uint8_t *dst, int32_t capacity) {
  if (!dst || capacity <= 0) return 0;
  size_t len = strlen(g_gl_error);
  if ((size_t)capacity - 1 < len) len = (size_t)capacity - 1;
  if (len > 0) memcpy(dst, g_gl_error, len);
  dst[len] = '\0';
  return (int64_t)len;
}

#if defined(__unix__) || defined(__linux__)
#include <dlfcn.h>

typedef void *EGLDisplay;
typedef void *EGLConfig;
typedef void *EGLContext;
typedef void *EGLSurface;
typedef unsigned int EGLBoolean;
typedef int32_t EGLint;
typedef unsigned int EGLenum;

typedef unsigned int GLenum;
typedef unsigned int GLuint;
typedef int32_t GLint;
typedef int32_t GLsizei;
typedef ptrdiff_t GLsizeiptr;
typedef ptrdiff_t GLintptr;
typedef unsigned int GLbitfield;
typedef char GLchar;

#define EGL_NO_DISPLAY ((EGLDisplay)0)
#define EGL_NO_CONTEXT ((EGLContext)0)
#define EGL_NO_SURFACE ((EGLSurface)0)
#define EGL_FALSE 0
#define EGL_TRUE 1
#define EGL_DEFAULT_DISPLAY ((void *)0)
#define EGL_NONE 0x3038
#define EGL_SURFACE_TYPE 0x3033
#define EGL_PBUFFER_BIT 0x0001
#define EGL_RENDERABLE_TYPE 0x3040
#define EGL_OPENGL_ES3_BIT 0x0040
#define EGL_RED_SIZE 0x3024
#define EGL_GREEN_SIZE 0x3023
#define EGL_BLUE_SIZE 0x3022
#define EGL_ALPHA_SIZE 0x3021
#define EGL_WIDTH 0x3057
#define EGL_HEIGHT 0x3056
#define EGL_OPENGL_ES_API 0x30A0
#define EGL_CONTEXT_MAJOR_VERSION 0x3098
#define EGL_CONTEXT_MINOR_VERSION 0x30FB
#define EGL_PLATFORM_SURFACELESS_MESA 0x31DD

#define GL_NO_ERROR 0
#define GL_RENDERER 0x1F01
#define GL_VERSION 0x1F02
#define GL_ARRAY_BUFFER 0x8892
#define GL_COPY_READ_BUFFER 0x8F36
#define GL_COPY_WRITE_BUFFER 0x8F37
#define GL_SHADER_STORAGE_BUFFER 0x90D2
#define GL_DYNAMIC_DRAW 0x88E8
#define GL_MAP_READ_BIT 0x0001
#define GL_TEXTURE_2D 0x0DE1
#define GL_RGBA8 0x8058
#define GL_RGBA 0x1908
#define GL_UNSIGNED_BYTE 0x1401
#define GL_FRAMEBUFFER 0x8D40
#define GL_COLOR_ATTACHMENT0 0x8CE0
#define GL_COLOR 0x1800
#define GL_COMPUTE_SHADER 0x91B9
#define GL_COMPILE_STATUS 0x8B81
#define GL_LINK_STATUS 0x8B82
#define GL_SHADER_STORAGE_BARRIER_BIT 0x00002000
#define GL_BUFFER_UPDATE_BARRIER_BIT 0x00000200

typedef EGLDisplay (*PFN_eglGetDisplay)(void *);
typedef EGLDisplay (*PFN_eglGetPlatformDisplay)(EGLenum, void *, const EGLint *);
typedef EGLBoolean (*PFN_eglInitialize)(EGLDisplay, EGLint *, EGLint *);
typedef EGLBoolean (*PFN_eglTerminate)(EGLDisplay);
typedef EGLBoolean (*PFN_eglBindAPI)(EGLenum);
typedef EGLBoolean (*PFN_eglChooseConfig)(EGLDisplay, const EGLint *, EGLConfig *, EGLint, EGLint *);
typedef EGLSurface (*PFN_eglCreatePbufferSurface)(EGLDisplay, EGLConfig, const EGLint *);
typedef EGLBoolean (*PFN_eglDestroySurface)(EGLDisplay, EGLSurface);
typedef EGLContext (*PFN_eglCreateContext)(EGLDisplay, EGLConfig, EGLContext, const EGLint *);
typedef EGLBoolean (*PFN_eglDestroyContext)(EGLDisplay, EGLContext);
typedef EGLBoolean (*PFN_eglMakeCurrent)(EGLDisplay, EGLSurface, EGLSurface, EGLContext);
typedef void *(*PFN_eglGetProcAddress)(const char *);

typedef const uint8_t *(*PFN_glGetString)(GLenum);
typedef GLenum (*PFN_glGetError)(void);
typedef void (*PFN_glFinish)(void);
typedef void (*PFN_glGenBuffers)(GLsizei, GLuint *);
typedef void (*PFN_glDeleteBuffers)(GLsizei, const GLuint *);
typedef void (*PFN_glBindBuffer)(GLenum, GLuint);
typedef void (*PFN_glBufferData)(GLenum, GLsizeiptr, const void *, GLenum);
typedef void (*PFN_glBufferSubData)(GLenum, GLintptr, GLsizeiptr, const void *);
typedef void (*PFN_glCopyBufferSubData)(GLenum, GLenum, GLintptr, GLintptr, GLsizeiptr);
typedef void *(*PFN_glMapBufferRange)(GLenum, GLintptr, GLsizeiptr, GLbitfield);
typedef EGLBoolean (*PFN_glUnmapBuffer)(GLenum);
typedef void (*PFN_glBindBufferBase)(GLenum, GLuint, GLuint);
typedef void (*PFN_glGenTextures)(GLsizei, GLuint *);
typedef void (*PFN_glDeleteTextures)(GLsizei, const GLuint *);
typedef void (*PFN_glBindTexture)(GLenum, GLuint);
typedef void (*PFN_glTexStorage2D)(GLenum, GLsizei, GLenum, GLsizei, GLsizei);
typedef void (*PFN_glTexSubImage2D)(GLenum, GLint, GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, const void *);
typedef void (*PFN_glGenFramebuffers)(GLsizei, GLuint *);
typedef void (*PFN_glDeleteFramebuffers)(GLsizei, const GLuint *);
typedef void (*PFN_glBindFramebuffer)(GLenum, GLuint);
typedef void (*PFN_glFramebufferTexture2D)(GLenum, GLenum, GLenum, GLuint, GLint);
typedef void (*PFN_glClearBufferfv)(GLenum, GLint, const float *);
typedef void (*PFN_glReadPixels)(GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, void *);
typedef GLuint (*PFN_glCreateShader)(GLenum);
typedef void (*PFN_glDeleteShader)(GLuint);
typedef void (*PFN_glShaderSource)(GLuint, GLsizei, const GLchar *const *, const GLint *);
typedef void (*PFN_glCompileShader)(GLuint);
typedef void (*PFN_glGetShaderiv)(GLuint, GLenum, GLint *);
typedef void (*PFN_glGetShaderInfoLog)(GLuint, GLsizei, GLsizei *, GLchar *);
typedef GLuint (*PFN_glCreateProgram)(void);
typedef void (*PFN_glDeleteProgram)(GLuint);
typedef void (*PFN_glAttachShader)(GLuint, GLuint);
typedef void (*PFN_glLinkProgram)(GLuint);
typedef void (*PFN_glGetProgramiv)(GLuint, GLenum, GLint *);
typedef void (*PFN_glGetProgramInfoLog)(GLuint, GLsizei, GLsizei *, GLchar *);
typedef void (*PFN_glUseProgram)(GLuint);
typedef void (*PFN_glDispatchCompute)(GLuint, GLuint, GLuint);
typedef void (*PFN_glMemoryBarrier)(GLbitfield);

typedef struct {
  void *egl_lib;
  void *gl_lib;
  EGLDisplay display;
  EGLSurface surface;
  EGLContext context;
  char renderer[256];
  char version[256];
  PFN_eglTerminate eglTerminate;
  PFN_eglDestroySurface eglDestroySurface;
  PFN_eglDestroyContext eglDestroyContext;
  PFN_eglMakeCurrent eglMakeCurrent;
  PFN_glGetString glGetString;
  PFN_glGetError glGetError;
  PFN_glFinish glFinish;
  PFN_glGenBuffers glGenBuffers;
  PFN_glDeleteBuffers glDeleteBuffers;
  PFN_glBindBuffer glBindBuffer;
  PFN_glBufferData glBufferData;
  PFN_glBufferSubData glBufferSubData;
  PFN_glCopyBufferSubData glCopyBufferSubData;
  PFN_glMapBufferRange glMapBufferRange;
  PFN_glUnmapBuffer glUnmapBuffer;
  PFN_glBindBufferBase glBindBufferBase;
  PFN_glGenTextures glGenTextures;
  PFN_glDeleteTextures glDeleteTextures;
  PFN_glBindTexture glBindTexture;
  PFN_glTexStorage2D glTexStorage2D;
  PFN_glTexSubImage2D glTexSubImage2D;
  PFN_glGenFramebuffers glGenFramebuffers;
  PFN_glDeleteFramebuffers glDeleteFramebuffers;
  PFN_glBindFramebuffer glBindFramebuffer;
  PFN_glFramebufferTexture2D glFramebufferTexture2D;
  PFN_glClearBufferfv glClearBufferfv;
  PFN_glReadPixels glReadPixels;
  PFN_glCreateShader glCreateShader;
  PFN_glDeleteShader glDeleteShader;
  PFN_glShaderSource glShaderSource;
  PFN_glCompileShader glCompileShader;
  PFN_glGetShaderiv glGetShaderiv;
  PFN_glGetShaderInfoLog glGetShaderInfoLog;
  PFN_glCreateProgram glCreateProgram;
  PFN_glDeleteProgram glDeleteProgram;
  PFN_glAttachShader glAttachShader;
  PFN_glLinkProgram glLinkProgram;
  PFN_glGetProgramiv glGetProgramiv;
  PFN_glGetProgramInfoLog glGetProgramInfoLog;
  PFN_glUseProgram glUseProgram;
  PFN_glDispatchCompute glDispatchCompute;
  PFN_glMemoryBarrier glMemoryBarrier;
} GlContext;

static void *load_gl_sym(void *gl_lib, PFN_eglGetProcAddress gpa, const char *name) {
  void *p = dlsym(gl_lib, name);
  if (!p && gpa) p = gpa(name);
  return p;
}

int64_t mwg_gl_available(void) {
  void *egl = dlopen("libEGL.so.1", RTLD_LAZY | RTLD_LOCAL);
  if (!egl) return 0;
  void *gl = dlopen("libGLESv2.so.2", RTLD_LAZY | RTLD_LOCAL);
  if (!gl) {
    dlclose(egl);
    return 0;
  }
  dlclose(gl);
  dlclose(egl);
  return 1;
}

int64_t mwg_gl_context_create(void) {
  set_gl_error("");
  void *egl_lib = dlopen("libEGL.so.1", RTLD_LAZY | RTLD_LOCAL);
  void *gl_lib = dlopen("libGLESv2.so.2", RTLD_LAZY | RTLD_LOCAL);
  if (!egl_lib || !gl_lib) {
    if (egl_lib) dlclose(egl_lib);
    if (gl_lib) dlclose(gl_lib);
    set_gl_error("gles: libEGL.so.1 or libGLESv2.so.2 not found");
    return 0;
  }
  PFN_eglGetDisplay p_get_disp = (PFN_eglGetDisplay)dlsym(egl_lib, "eglGetDisplay");
  PFN_eglGetPlatformDisplay p_get_plat = (PFN_eglGetPlatformDisplay)dlsym(egl_lib, "eglGetPlatformDisplay");
  PFN_eglInitialize p_init = (PFN_eglInitialize)dlsym(egl_lib, "eglInitialize");
  PFN_eglBindAPI p_bind_api = (PFN_eglBindAPI)dlsym(egl_lib, "eglBindAPI");
  PFN_eglChooseConfig p_choose = (PFN_eglChooseConfig)dlsym(egl_lib, "eglChooseConfig");
  PFN_eglCreatePbufferSurface p_pbuf = (PFN_eglCreatePbufferSurface)dlsym(egl_lib, "eglCreatePbufferSurface");
  PFN_eglCreateContext p_ctx = (PFN_eglCreateContext)dlsym(egl_lib, "eglCreateContext");
  PFN_eglGetProcAddress p_gpa = (PFN_eglGetProcAddress)dlsym(egl_lib, "eglGetProcAddress");

  GlContext *c = (GlContext *)calloc(1, sizeof(GlContext));
  if (!c) {
    dlclose(gl_lib);
    dlclose(egl_lib);
    return 0;
  }
  c->egl_lib = egl_lib;
  c->gl_lib = gl_lib;
  c->eglTerminate = (PFN_eglTerminate)dlsym(egl_lib, "eglTerminate");
  c->eglDestroySurface = (PFN_eglDestroySurface)dlsym(egl_lib, "eglDestroySurface");
  c->eglDestroyContext = (PFN_eglDestroyContext)dlsym(egl_lib, "eglDestroyContext");
  c->eglMakeCurrent = (PFN_eglMakeCurrent)dlsym(egl_lib, "eglMakeCurrent");

  EGLDisplay dpy = EGL_NO_DISPLAY;
  if (p_get_plat) {
    dpy = p_get_plat(EGL_PLATFORM_SURFACELESS_MESA, EGL_DEFAULT_DISPLAY, NULL);
  }
  if (dpy == EGL_NO_DISPLAY && p_get_disp) {
    dpy = p_get_disp(EGL_DEFAULT_DISPLAY);
  }
  EGLint maj = 0, min = 0;
  if (dpy == EGL_NO_DISPLAY || !p_init || !p_init(dpy, &maj, &min)) {
    free(c);
    dlclose(gl_lib);
    dlclose(egl_lib);
    set_gl_error("gles: eglInitialize failed");
    return 0;
  }
  if (p_bind_api) p_bind_api(EGL_OPENGL_ES_API);

  EGLint cfg_attrs[] = {
      EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT,
      EGL_SURFACE_TYPE, EGL_PBUFFER_BIT,
      EGL_RED_SIZE, 8,
      EGL_GREEN_SIZE, 8,
      EGL_BLUE_SIZE, 8,
      EGL_ALPHA_SIZE, 8,
      EGL_NONE,
  };
  EGLConfig cfg = NULL;
  EGLint ncfg = 0;
  if (!p_choose || !p_choose(dpy, cfg_attrs, &cfg, 1, &ncfg) || ncfg == 0) {
    EGLint min_attrs[] = {EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_NONE};
    if (p_choose) p_choose(dpy, min_attrs, &cfg, 1, &ncfg);
  }
  if (ncfg == 0) {
    // Allow EGL_KHR_no_config_context on Mesa surfaceless displays.
    cfg = NULL;
  }

  EGLint ctx_attrs[] = {EGL_CONTEXT_MAJOR_VERSION, 3, EGL_CONTEXT_MINOR_VERSION, 1, EGL_NONE};
  EGLContext ctx = p_ctx ? p_ctx(dpy, cfg, EGL_NO_CONTEXT, ctx_attrs) : EGL_NO_CONTEXT;
  if (ctx == EGL_NO_CONTEXT) {
    c->eglTerminate(dpy);
    free(c);
    dlclose(gl_lib);
    dlclose(egl_lib);
    set_gl_error("gles: eglCreateContext (ES 3.1) failed");
    return 0;
  }

  EGLSurface surf = EGL_NO_SURFACE;
  if (!c->eglMakeCurrent(dpy, EGL_NO_SURFACE, EGL_NO_SURFACE, ctx)) {
    EGLint pbuf_attrs[] = {EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE};
    surf = p_pbuf ? p_pbuf(dpy, cfg, pbuf_attrs) : EGL_NO_SURFACE;
    if (surf == EGL_NO_SURFACE || !c->eglMakeCurrent(dpy, surf, surf, ctx)) {
      if (surf != EGL_NO_SURFACE && c->eglDestroySurface) c->eglDestroySurface(dpy, surf);
      c->eglDestroyContext(dpy, ctx);
      c->eglTerminate(dpy);
      free(c);
      dlclose(gl_lib);
      dlclose(egl_lib);
      set_gl_error("gles: eglMakeCurrent failed");
      return 0;
    }
  }

  c->display = dpy;
  c->surface = surf;
  c->context = ctx;

#define GL_SYM(fn) c->fn = (PFN_##fn)load_gl_sym(gl_lib, p_gpa, #fn)
  GL_SYM(glGetString);
  GL_SYM(glGetError);
  GL_SYM(glFinish);
  GL_SYM(glGenBuffers);
  GL_SYM(glDeleteBuffers);
  GL_SYM(glBindBuffer);
  GL_SYM(glBufferData);
  GL_SYM(glBufferSubData);
  GL_SYM(glCopyBufferSubData);
  GL_SYM(glMapBufferRange);
  GL_SYM(glUnmapBuffer);
  GL_SYM(glBindBufferBase);
  GL_SYM(glGenTextures);
  GL_SYM(glDeleteTextures);
  GL_SYM(glBindTexture);
  GL_SYM(glTexStorage2D);
  GL_SYM(glTexSubImage2D);
  GL_SYM(glGenFramebuffers);
  GL_SYM(glDeleteFramebuffers);
  GL_SYM(glBindFramebuffer);
  GL_SYM(glFramebufferTexture2D);
  GL_SYM(glClearBufferfv);
  GL_SYM(glReadPixels);
  GL_SYM(glCreateShader);
  GL_SYM(glDeleteShader);
  GL_SYM(glShaderSource);
  GL_SYM(glCompileShader);
  GL_SYM(glGetShaderiv);
  GL_SYM(glGetShaderInfoLog);
  GL_SYM(glCreateProgram);
  GL_SYM(glDeleteProgram);
  GL_SYM(glAttachShader);
  GL_SYM(glLinkProgram);
  GL_SYM(glGetProgramiv);
  GL_SYM(glGetProgramInfoLog);
  GL_SYM(glUseProgram);
  GL_SYM(glDispatchCompute);
  GL_SYM(glMemoryBarrier);
#undef GL_SYM

  if (c->glGetString) {
    const char *r = (const char *)c->glGetString(GL_RENDERER);
    const char *v = (const char *)c->glGetString(GL_VERSION);
    snprintf(c->renderer, sizeof(c->renderer), "%s", r ? r : "OpenGL ES");
    snprintf(c->version, sizeof(c->version), "%s", v ? v : "OpenGL ES 3.1");
  }
  return (int64_t)(intptr_t)c;
}

void mwg_gl_context_destroy(int64_t handle) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c) return;
  if (c->eglMakeCurrent) c->eglMakeCurrent(c->display, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
  if (c->surface && c->eglDestroySurface) c->eglDestroySurface(c->display, c->surface);
  if (c->context && c->eglDestroyContext) c->eglDestroyContext(c->display, c->context);
  if (c->display && c->eglTerminate) c->eglTerminate(c->display);
  if (c->gl_lib) dlclose(c->gl_lib);
  if (c->egl_lib) dlclose(c->egl_lib);
  free(c);
}

int32_t mwg_gl_renderer_copy(int64_t handle, uint8_t *dst, int32_t cap) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !dst || cap <= 0) return 0;
  size_t len = strlen(c->renderer);
  if ((size_t)cap - 1 < len) len = (size_t)cap - 1;
  memcpy(dst, c->renderer, len);
  dst[len] = '\0';
  return (int32_t)len;
}

int32_t mwg_gl_version_copy(int64_t handle, uint8_t *dst, int32_t cap) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !dst || cap <= 0) return 0;
  size_t len = strlen(c->version);
  if ((size_t)cap - 1 < len) len = (size_t)cap - 1;
  memcpy(dst, c->version, len);
  dst[len] = '\0';
  return (int32_t)len;
}

int64_t mwg_gl_buffer_create(int64_t handle, int32_t size) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !c->glGenBuffers) return 0;
  GLuint buf = 0;
  c->glGenBuffers(1, &buf);
  c->glBindBuffer(GL_ARRAY_BUFFER, buf);
  c->glBufferData(GL_ARRAY_BUFFER, (GLsizeiptr)size, NULL, GL_DYNAMIC_DRAW);
  c->glBindBuffer(GL_ARRAY_BUFFER, 0);
  return (int64_t)buf;
}

void mwg_gl_buffer_destroy(int64_t handle, int64_t buf) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !buf || !c->glDeleteBuffers) return;
  GLuint b = (GLuint)buf;
  c->glDeleteBuffers(1, &b);
}

int32_t mwg_gl_buffer_write(int64_t handle, int64_t buf, int32_t offset, const uint8_t *data, int32_t size) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !buf || !c->glBufferSubData) return 0;
  c->glBindBuffer(GL_ARRAY_BUFFER, (GLuint)buf);
  if (size > 0 && data) c->glBufferSubData(GL_ARRAY_BUFFER, (GLintptr)offset, (GLsizeiptr)size, data);
  c->glBindBuffer(GL_ARRAY_BUFFER, 0);
  return 1;
}

int32_t mwg_gl_buffer_read(int64_t handle, int64_t buf, int32_t offset, int32_t size, uint8_t *dst) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !buf || !c->glMapBufferRange) return 0;
  c->glFinish();
  c->glBindBuffer(GL_ARRAY_BUFFER, (GLuint)buf);
  void *ptr = c->glMapBufferRange(GL_ARRAY_BUFFER, (GLintptr)offset, (GLsizeiptr)size, GL_MAP_READ_BIT);
  if (!ptr) {
    c->glBindBuffer(GL_ARRAY_BUFFER, 0);
    set_gl_error("gles: glMapBufferRange failed");
    return 0;
  }
  if (size > 0 && dst) memcpy(dst, ptr, (size_t)size);
  c->glUnmapBuffer(GL_ARRAY_BUFFER);
  c->glBindBuffer(GL_ARRAY_BUFFER, 0);
  return 1;
}

int32_t mwg_gl_buffer_copy(int64_t handle, int64_t src, int32_t src_off, int64_t dst, int32_t dst_off, int32_t size) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !src || !dst || !c->glCopyBufferSubData) return 0;
  c->glBindBuffer(GL_COPY_READ_BUFFER, (GLuint)src);
  c->glBindBuffer(GL_COPY_WRITE_BUFFER, (GLuint)dst);
  c->glCopyBufferSubData(GL_COPY_READ_BUFFER, GL_COPY_WRITE_BUFFER, (GLintptr)src_off, (GLintptr)dst_off, (GLsizeiptr)size);
  c->glBindBuffer(GL_COPY_READ_BUFFER, 0);
  c->glBindBuffer(GL_COPY_WRITE_BUFFER, 0);
  return 1;
}

int32_t mwg_gl_finish(int64_t handle) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !c->glFinish) return 0;
  c->glFinish();
  return 1;
}

int64_t mwg_gl_texture_create(int64_t handle, int32_t width, int32_t height) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !c->glGenTextures) return 0;
  GLuint tex = 0;
  c->glGenTextures(1, &tex);
  c->glBindTexture(GL_TEXTURE_2D, tex);
  c->glTexStorage2D(GL_TEXTURE_2D, 1, GL_RGBA8, (GLsizei)width, (GLsizei)height);
  c->glBindTexture(GL_TEXTURE_2D, 0);
  return (int64_t)tex;
}

void mwg_gl_texture_destroy(int64_t handle, int64_t tex) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !tex || !c->glDeleteTextures) return;
  GLuint t = (GLuint)tex;
  c->glDeleteTextures(1, &t);
}

int32_t mwg_gl_texture_write(int64_t handle, int64_t tex, int32_t x, int32_t y, int32_t w, int32_t h, const uint8_t *src) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !tex || !c->glTexSubImage2D) return 0;
  c->glBindTexture(GL_TEXTURE_2D, (GLuint)tex);
  c->glTexSubImage2D(GL_TEXTURE_2D, 0, x, y, w, h, GL_RGBA, GL_UNSIGNED_BYTE, src);
  c->glBindTexture(GL_TEXTURE_2D, 0);
  return 1;
}

int32_t mwg_gl_texture_clear_rgba(int64_t handle, int64_t tex, float r, float g, float b, float a) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !tex || !c->glGenFramebuffers) return 0;
  GLuint fbo = 0;
  c->glGenFramebuffers(1, &fbo);
  c->glBindFramebuffer(GL_FRAMEBUFFER, fbo);
  c->glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, (GLuint)tex, 0);
  float rgba[4] = {r, g, b, a};
  c->glClearBufferfv(GL_COLOR, 0, rgba);
  c->glBindFramebuffer(GL_FRAMEBUFFER, 0);
  c->glDeleteFramebuffers(1, &fbo);
  return 1;
}

int32_t mwg_gl_texture_read(int64_t handle, int64_t tex, int32_t x, int32_t y, int32_t w, int32_t h, uint8_t *dst) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !tex || !c->glReadPixels) return 0;
  c->glFinish();
  GLuint fbo = 0;
  c->glGenFramebuffers(1, &fbo);
  c->glBindFramebuffer(GL_FRAMEBUFFER, fbo);
  c->glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, (GLuint)tex, 0);
  c->glReadPixels(x, y, w, h, GL_RGBA, GL_UNSIGNED_BYTE, dst);
  c->glBindFramebuffer(GL_FRAMEBUFFER, 0);
  c->glDeleteFramebuffers(1, &fbo);
  return 1;
}

int64_t mwg_gl_compute_program_create(int64_t handle, const uint8_t *src, int32_t len) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !src || len <= 0 || !c->glCreateShader) return 0;
  GLuint sh = c->glCreateShader(GL_COMPUTE_SHADER);
  const GLchar *p = (const GLchar *)src;
  GLint glen = (GLint)len;
  c->glShaderSource(sh, 1, &p, &glen);
  c->glCompileShader(sh);
  GLint ok = 0;
  c->glGetShaderiv(sh, GL_COMPILE_STATUS, &ok);
  if (!ok) {
    char log[480];
    GLsizei n = 0;
    c->glGetShaderInfoLog(sh, (GLsizei)sizeof(log), &n, log);
    set_gl_error(n > 0 ? log : "gles: compute shader compile failed");
    c->glDeleteShader(sh);
    return 0;
  }
  GLuint prog = c->glCreateProgram();
  c->glAttachShader(prog, sh);
  c->glLinkProgram(prog);
  c->glDeleteShader(sh);
  GLint linked = 0;
  c->glGetProgramiv(prog, GL_LINK_STATUS, &linked);
  if (!linked) {
    char log[480];
    GLsizei n = 0;
    c->glGetProgramInfoLog(prog, (GLsizei)sizeof(log), &n, log);
    set_gl_error(n > 0 ? log : "gles: program link failed");
    c->glDeleteProgram(prog);
    return 0;
  }
  return (int64_t)prog;
}

void mwg_gl_program_destroy(int64_t handle, int64_t prog) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !prog || !c->glDeleteProgram) return;
  c->glDeleteProgram((GLuint)prog);
}

int32_t mwg_gl_compute_dispatch(
    int64_t handle,
    int64_t prog,
    const int32_t *bindings,
    const int64_t *buffers,
    int32_t count,
    int32_t gx,
    int32_t gy,
    int32_t gz) {
  GlContext *c = (GlContext *)(intptr_t)handle;
  if (!c || !prog || !c->glDispatchCompute) return 0;
  c->glUseProgram((GLuint)prog);
  for (int32_t i = 0; i < count; i++) {
    c->glBindBufferBase(GL_SHADER_STORAGE_BUFFER, (GLuint)bindings[i], (GLuint)buffers[i]);
  }
  c->glDispatchCompute((GLuint)gx, (GLuint)gy, (GLuint)gz);
  c->glMemoryBarrier(GL_SHADER_STORAGE_BARRIER_BIT | GL_BUFFER_UPDATE_BARRIER_BIT);
  c->glFinish();
  c->glUseProgram(0);
  return 1;
}

#else
int64_t mwg_gl_available(void) { return 0; }
int64_t mwg_gl_context_create(void) { set_gl_error("gles: EGL/GLESv2 requires Unix/Mesa"); return 0; }
void mwg_gl_context_destroy(int64_t h) { (void)h; }
int32_t mwg_gl_renderer_copy(int64_t h, uint8_t *d, int32_t c) { (void)h; (void)d; (void)c; return 0; }
int32_t mwg_gl_version_copy(int64_t h, uint8_t *d, int32_t c) { (void)h; (void)d; (void)c; return 0; }
int64_t mwg_gl_buffer_create(int64_t h, int32_t s) { (void)h; (void)s; return 0; }
void mwg_gl_buffer_destroy(int64_t h, int64_t b) { (void)h; (void)b; }
int32_t mwg_gl_buffer_write(int64_t h, int64_t b, int32_t o, const uint8_t *d, int32_t s) { (void)h; (void)b; (void)o; (void)d; (void)s; return 0; }
int32_t mwg_gl_buffer_read(int64_t h, int64_t b, int32_t o, int32_t s, uint8_t *d) { (void)h; (void)b; (void)o; (void)s; (void)d; return 0; }
int32_t mwg_gl_buffer_copy(int64_t h, int64_t s, int32_t so, int64_t d, int32_t doff, int32_t sz) { (void)h; (void)s; (void)so; (void)d; (void)doff; (void)sz; return 0; }
int32_t mwg_gl_finish(int64_t h) { (void)h; return 0; }
int64_t mwg_gl_texture_create(int64_t h, int32_t w, int32_t ht) { (void)h; (void)w; (void)ht; return 0; }
void mwg_gl_texture_destroy(int64_t h, int64_t t) { (void)h; (void)t; }
int32_t mwg_gl_texture_write(int64_t h, int64_t t, int32_t x, int32_t y, int32_t w, int32_t ht, const uint8_t *s) { (void)h; (void)t; (void)x; (void)y; (void)w; (void)ht; (void)s; return 0; }
int32_t mwg_gl_texture_clear_rgba(int64_t h, int64_t t, float r, float g, float b, float a) { (void)h; (void)t; (void)r; (void)g; (void)b; (void)a; return 0; }
int32_t mwg_gl_texture_read(int64_t h, int64_t t, int32_t x, int32_t y, int32_t w, int32_t ht, uint8_t *d) { (void)h; (void)t; (void)x; (void)y; (void)w; (void)ht; (void)d; return 0; }
int64_t mwg_gl_compute_program_create(int64_t h, const uint8_t *s, int32_t l) { (void)h; (void)s; (void)l; return 0; }
void mwg_gl_program_destroy(int64_t h, int64_t p) { (void)h; (void)p; }
int32_t mwg_gl_compute_dispatch(int64_t h, int64_t p, const int32_t *b, const int64_t *buf, int32_t c, int32_t gx, int32_t gy, int32_t gz) { (void)h; (void)p; (void)b; (void)buf; (void)c; (void)gx; (void)gy; (void)gz; return 0; }
#endif
