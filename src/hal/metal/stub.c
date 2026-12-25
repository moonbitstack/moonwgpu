// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0
//
// Minimal Metal bridge. The file stays plain C so every native target can
// compile it; only the Apple branch loads Metal and the Objective-C runtime.

#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char g_mtl_error[512] = "";

static void mtl_error(const char *message) {
  if (!message) {
    g_mtl_error[0] = '\0';
    return;
  }
  snprintf(g_mtl_error, sizeof(g_mtl_error), "%s", message);
}

int64_t mwg_mtl_error_copy(uint8_t *destination, int32_t capacity) {
  if (!destination || capacity <= 0) return 0;
  size_t length = strlen(g_mtl_error);
  if ((size_t)capacity - 1 < length) length = (size_t)capacity - 1;
  if (length > 0) memcpy(destination, g_mtl_error, length);
  destination[length] = '\0';
  return (int64_t)length;
}

#if defined(__APPLE__)

#include <dlfcn.h>
#include <TargetConditionals.h>

typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef signed char BOOL;
typedef void *ObjectiveCObject;
typedef void *Selector;
typedef void *AutoreleasePoolToken;

typedef struct {
  NSUInteger width;
  NSUInteger height;
  NSUInteger depth;
} MTLSize;

typedef struct {
  NSUInteger x;
  NSUInteger y;
  NSUInteger z;
} MTLOrigin;

typedef struct {
  MTLOrigin origin;
  MTLSize size;
} MTLRegion;

typedef struct {
  double red;
  double green;
  double blue;
  double alpha;
} MTLClearColor;

typedef struct {
  NSUInteger x;
  NSUInteger y;
  NSUInteger width;
  NSUInteger height;
} MTLScissorRect;

typedef struct {
  double originX;
  double originY;
  double width;
  double height;
  double znear;
  double zfar;
} MTLViewport;

typedef ObjectiveCObject (*MsgSendObject0)(ObjectiveCObject, Selector);
typedef ObjectiveCObject (*MsgSendObject2U)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendObject3U)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef void *(*MsgSendPointer0)(ObjectiveCObject, Selector);
typedef void (*MsgSendVoid0)(ObjectiveCObject, Selector);
typedef void (*MsgSendVoid1)(ObjectiveCObject, Selector, ObjectiveCObject);
typedef void (*MsgSendSetClearColor)(
  ObjectiveCObject,
  Selector,
  MTLClearColor
);
typedef void (*MsgSendVoid2U)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoid4U)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef NSUInteger (*MsgSendUU1)(ObjectiveCObject, Selector);
typedef uint64_t (*MsgSendU64_0)(ObjectiveCObject, Selector);
typedef void (*MsgSendSignalEvent)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  uint64_t
);
typedef signed char (*MsgSendWaitEvent)(
  ObjectiveCObject,
  Selector,
  uint64_t,
  uint64_t
);
typedef ObjectiveCObject (*MsgSendSetObject)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject
);
typedef ObjectiveCObject (*MsgSendSetU1)(
  ObjectiveCObject,
  Selector,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendSetU2)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendSetU3)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendSetU4)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendSetObject1)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject
);
typedef void (*MsgSendVoidBuffer)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidSizes)(
  ObjectiveCObject,
  Selector,
  MTLSize,
  MTLSize
);
typedef ObjectiveCObject (*MsgSendSetSize)(
  ObjectiveCObject,
  Selector,
  MTLSize
);
typedef void (*MsgSendVoidOriginSize)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger,
  MTLOrigin,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger,
  MTLOrigin
);
typedef void (*MsgSendVoidBufferCopy)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidFill)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger,
  uint8_t
);
typedef void (*MsgSendVoidBytes)(
  ObjectiveCObject,
  Selector,
  const void *,
  NSUInteger,
  NSUInteger,
  MTLOrigin,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidRegionBytes)(
  ObjectiveCObject,
  Selector,
  MTLOrigin,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  const void *,
  NSUInteger,
  NSUInteger
);

typedef void (*MsgSendVoidU0)(ObjectiveCObject, Selector, NSUInteger);
typedef void (*MsgSendVoidBool)(ObjectiveCObject, Selector, BOOL);
typedef void (*MsgSendVoidDouble)(ObjectiveCObject, Selector, double);
typedef void (*MsgSendVoidFloat)(ObjectiveCObject, Selector, float);
typedef void (*MsgSendVoidUInt2)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidUInt3)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidUInt4)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidObjectUInt2)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidObjectU0)(
  ObjectiveCObject,
  Selector,
  ObjectiveCObject,
  NSUInteger
);
typedef void (*MsgSendVoidViewport)(ObjectiveCObject, Selector, MTLViewport);
typedef void (*MsgSendVoidScissor)(ObjectiveCObject, Selector, MTLScissorRect);
typedef void (*MsgSendVoidBlendColor)(
  ObjectiveCObject,
  Selector,
  float,
  float,
  float,
  float
);
typedef void (*MsgSendVoidDepthBias)(
  ObjectiveCObject,
  Selector,
  float,
  float,
  float
);
typedef void (*MsgSendVoidDraw)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  NSUInteger
);
typedef void (*MsgSendVoidDrawIndexed)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger,
  NSUInteger,
  NSInteger,
  NSUInteger
);
typedef void (*MsgSendVoidDrawIndirect)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger
);
typedef void (*MsgSendVoidDrawIndexedIndirect)(
  ObjectiveCObject,
  Selector,
  NSUInteger,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger,
  ObjectiveCObject,
  NSUInteger
);
typedef ObjectiveCObject (*MsgSendSubscript)(
  ObjectiveCObject,
  Selector,
  NSUInteger
);

typedef void (*SetImageBytes)(
  ObjectiveCObject,
  Selector,
  void *,
  NSUInteger,
  NSUInteger,
  MTLOrigin,
  NSUInteger,
  NSUInteger
);

static void *g_objc = NULL;
static void *g_metal = NULL;
static void *g_quartz = NULL;
static void *g_coregraphics = NULL;
static void *g_appkit = NULL;
static void *g_foundation = NULL;
static void *g_msg_send = NULL;
static void *g_msg_send_fpret = NULL;
static void *g_msg_send_stret = NULL;
static Selector (*g_selector)(const char *) = NULL;
static ObjectiveCObject (*g_object_class)(const char *) = NULL;
static AutoreleasePoolToken (*g_pool_push)(void) = NULL;
static void (*g_pool_pop)(AutoreleasePoolToken) = NULL;

static int mtl_init(void) {
  if (g_objc) return 1;
  g_objc = dlopen("/usr/lib/libobjc.A.dylib", RTLD_LAZY | RTLD_LOCAL);
  if (!g_objc) {
    mtl_error("metal: failed to load the Objective-C runtime");
    return 0;
  }
  g_msg_send = dlsym(g_objc, "objc_msgSend");
#if defined(__x86_64__)
  g_msg_send_fpret = dlsym(g_objc, "objc_msgSend_fpret");
  g_msg_send_stret = dlsym(g_objc, "objc_msgSend_stret");
#else
  g_msg_send_fpret = g_msg_send;
  g_msg_send_stret = g_msg_send;
#endif
  g_selector = (Selector (*)(const char *))dlsym(g_objc, "sel_registerName");
  g_object_class = (ObjectiveCObject (*)(const char *))dlsym(
    g_objc,
    "objc_getClass"
  );
  g_pool_push = dlsym(g_objc, "objc_autoreleasePoolPush");
  g_pool_pop = dlsym(g_objc, "objc_autoreleasePoolPop");
  g_metal = dlopen(
    "/System/Library/Frameworks/Metal.framework/Metal",
    RTLD_LAZY | RTLD_GLOBAL
  );
  if (!g_metal) {
    mtl_error("metal: Metal.framework is not available");
    return 0;
  }
  if (!g_msg_send || !g_selector || !g_object_class || !g_pool_push || !g_pool_pop) {
    mtl_error("metal: the Objective-C runtime is incomplete");
    return 0;
  }
  return 1;
}

static int mtl_init_surface_frameworks(void) {
  if (!mtl_init()) return 0;
#if !TARGET_OS_IPHONE
  if (!g_appkit) {
    g_appkit = dlopen(
      "/System/Library/Frameworks/AppKit.framework/AppKit",
      RTLD_NOW | RTLD_GLOBAL
    );
  }
#endif
  if (!g_quartz) {
    g_quartz = dlopen(
      "/System/Library/Frameworks/QuartzCore.framework/QuartzCore",
      RTLD_NOW | RTLD_GLOBAL
    );
  }
  if (!g_coregraphics) {
    g_coregraphics = dlopen(
      "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics",
      RTLD_NOW | RTLD_GLOBAL
    );
  }
  if (!g_foundation) {
    g_foundation = dlopen(
      "/System/Library/Frameworks/Foundation.framework/Foundation",
      RTLD_NOW | RTLD_GLOBAL
    );
  }
  if (!g_quartz) {
    mtl_error("metal: QuartzCore.framework is not available");
    return 0;
  }
  return 1;
}

static Selector sel(const char *name) {
  return g_selector(name);
}

static ObjectiveCObject msg0(ObjectiveCObject object, const char *name) {
  return ((MsgSendObject0)g_msg_send)(object, sel(name));
}

static void msg_void0(ObjectiveCObject object, const char *name) {
  ((MsgSendVoid0)g_msg_send)(object, sel(name));
}

static ObjectiveCObject msg1object(
  ObjectiveCObject object,
  const char *name,
  ObjectiveCObject argument
) {
  return ((MsgSendSetObject1)g_msg_send)(object, sel(name), argument);
}

typedef struct MtlBuffer {
  ObjectiveCObject object;
  NSUInteger length;
  struct MtlBuffer *next;
  int live;
  int from_heap;
  int in_residency;
} MtlBuffer;

typedef struct MtlTexture {
  ObjectiveCObject object;
  NSUInteger width;
  NSUInteger height;
  NSUInteger depth;
  struct MtlTexture *next;
  int live;
  int in_residency;
} MtlTexture;

typedef struct MtlLibrary {
  ObjectiveCObject object;
  struct MtlLibrary *next;
  int live;
} MtlLibrary;

typedef struct MtlComputePipeline {
  ObjectiveCObject object;
  struct MtlComputePipeline *next;
  int live;
} MtlComputePipeline;

typedef struct MtlSampler {
  ObjectiveCObject object;
  struct MtlSampler *next;
  int live;
} MtlSampler;

typedef struct MtlRenderPipeline {
  ObjectiveCObject object;
  ObjectiveCObject depth_stencil;
  NSUInteger primitive_type;
  NSUInteger front_face;
  NSUInteger cull_mode;
  NSUInteger unclipped_depth;
  struct MtlRenderPipeline *next;
  int live;
} MtlRenderPipeline;

typedef struct MtlRenderPass {
  ObjectiveCObject descriptor;
  struct MtlRenderPass *next;
  int live;
} MtlRenderPass;

typedef struct MtlQuerySet {
  int32_t kind; /* 0 = occlusion, 1 = timestamp */
  NSUInteger count;
  ObjectiveCObject object; /* MTLBuffer (occlusion) or MTLCounterSampleBuffer (timestamp) */
  struct MtlQuerySet *next;
  int live;
} MtlQuerySet;

typedef struct MtlDeferred {
  ObjectiveCObject object;
  uint64_t retire_seq;
  int in_residency;
  struct MtlDeferred *next;
} MtlDeferred;

typedef struct MtlQueue {
  ObjectiveCObject queue;
  ObjectiveCObject device;
  ObjectiveCObject command_buffer;
  ObjectiveCObject blit;
  ObjectiveCObject compute;
  ObjectiveCObject render;
  struct MtlRenderPipeline *render_pipeline;
  struct MtlPending *pending_head;
  struct MtlPending *pending_tail;
  NSUInteger pending_count;
  struct MtlDeferred *deferred_head;
  struct MtlDeferred *deferred_tail;
  ObjectiveCObject shared_event;
  ObjectiveCObject heap;
  ObjectiveCObject residency_set;
  int residency_dirty;
  ObjectiveCObject staging_buffer;
  NSUInteger staging_capacity;
  int staging_in_residency;
  uint64_t submit_seq;
  uint64_t completed_seq;
  uint64_t heap_allocations;
  uint64_t staging_reuses;
  int has_error;
  char last_error[256];
  struct MtlRetained *retained;
  struct MtlBuffer *temp_buffers;
  void *pool;
  struct MtlQueue *next;
  int live;
} MtlQueue;

typedef struct MtlPending {
  ObjectiveCObject command_buffer;
  uint64_t seq;
  struct MtlPending *next;
} MtlPending;

typedef struct MtlRetained {
  ObjectiveCObject object;
  struct MtlRetained *next;
} MtlRetained;

static MtlBuffer *g_buffers = NULL;
static MtlTexture *g_textures = NULL;
static MtlLibrary *g_libraries = NULL;
static MtlComputePipeline *g_compute_pipelines = NULL;
static MtlSampler *g_samplers = NULL;
static MtlRenderPipeline *g_render_pipelines = NULL;
static MtlRenderPass *g_render_passes = NULL;
static MtlQuerySet *g_query_sets = NULL;
static MtlQueue *g_queues = NULL;

static MtlBuffer *find_buffer(int64_t handle) {
  for (MtlBuffer *buffer = g_buffers; buffer; buffer = buffer->next) {
    if ((int64_t)(intptr_t)buffer == handle) return buffer;
  }
  return NULL;
}

static MtlQueue *find_queue(int64_t handle) {
  for (MtlQueue *queue = g_queues; queue; queue = queue->next) {
    if ((int64_t)(intptr_t)queue == handle) return queue;
  }
  return NULL;
}

static MtlTexture *find_texture(int64_t handle) {
  for (MtlTexture *texture = g_textures; texture; texture = texture->next) {
    if ((int64_t)(intptr_t)texture == handle) return texture;
  }
  return NULL;
}

static MtlLibrary *find_library(int64_t handle) {
  for (MtlLibrary *library = g_libraries; library; library = library->next) {
    if ((int64_t)(intptr_t)library == handle) return library;
  }
  return NULL;
}

static MtlComputePipeline *find_compute_pipeline(int64_t handle) {
  for (
    MtlComputePipeline *pipeline = g_compute_pipelines;
    pipeline;
    pipeline = pipeline->next
  ) {
    if ((int64_t)(intptr_t)pipeline == handle) return pipeline;
  }
  return NULL;
}

static MtlSampler *find_sampler(int64_t handle) {
  for (MtlSampler *sampler = g_samplers; sampler; sampler = sampler->next) {
    if ((int64_t)(intptr_t)sampler == handle) return sampler;
  }
  return NULL;
}

static MtlRenderPipeline *find_render_pipeline(int64_t handle) {
  for (
    MtlRenderPipeline *pipeline = g_render_pipelines;
    pipeline;
    pipeline = pipeline->next
  ) {
    if ((int64_t)(intptr_t)pipeline == handle) return pipeline;
  }
  return NULL;
}

static MtlRenderPass *find_render_pass(int64_t handle) {
  for (MtlRenderPass *pass = g_render_passes; pass; pass = pass->next) {
    if ((int64_t)(intptr_t)pass == handle) return pass;
  }
  return NULL;
}

static MtlQuerySet *find_query_set(int64_t handle) {
  for (MtlQuerySet *qs = g_query_sets; qs; qs = qs->next) {
    if ((int64_t)(intptr_t)qs == handle) return qs;
  }
  return NULL;
}

static char *copy_error_description(ObjectiveCObject error) {
  if (!error) return NULL;
  ObjectiveCObject description = msg0(error, "localizedDescription");
  if (!description) return NULL;
  const char *utf8 = ((MsgSendPointer0)g_msg_send)(
    description,
    sel("UTF8String")
  );
  if (!utf8) return NULL;
  return strdup(utf8);
}

static ObjectiveCObject string_from_bytes(
  const uint8_t *bytes,
  NSUInteger length
) {
  ObjectiveCObject string_class = g_object_class("NSString");
  if (!string_class) return NULL;
  typedef ObjectiveCObject (*MsgSendInitBytes)(
    ObjectiveCObject,
    Selector,
    const void *,
    NSUInteger,
    NSUInteger
  );
  ObjectiveCObject string = msg0(string_class, "alloc");
  if (!string) return NULL;
  string = ((MsgSendInitBytes)g_msg_send)(
    string,
    sel("initWithBytes:length:encoding:"),
    bytes,
    length,
    4UL
  );
  if (!string) return NULL;
  return string;
}

static void release_string(ObjectiveCObject string) {
  if (string) msg_void0(string, "release");
}

static ObjectiveCObject buffer_object(int64_t handle) {
  MtlBuffer *buffer = find_buffer(handle);
  if (!buffer) {
    for (MtlQueue *queue = g_queues; queue; queue = queue->next) {
      for (MtlBuffer *temp = queue->temp_buffers; temp; temp = temp->next) {
        if ((int64_t)(intptr_t)temp == handle) {
          buffer = temp;
          break;
        }
      }
      if (buffer) break;
    }
  }
  if (!buffer || !buffer->live) {
    mtl_error("metal: buffer handle is not live");
    return NULL;
  }
  return buffer->object;
}

int32_t mwg_mtl_queue_wait(int64_t queue_handle);
int32_t mwg_mtl_command_end(int64_t queue_handle);

int64_t mwg_mtl_device_create(void) {
  if (!mtl_init()) return 0;
  ObjectiveCObject (*create_device)(void) = dlsym(
    g_metal,
    "MTLCreateSystemDefaultDevice"
  );
  if (!create_device) {
    mtl_error("metal: MTLCreateSystemDefaultDevice is missing");
    return 0;
  }
  ObjectiveCObject device = create_device();
  if (!device) {
    mtl_error("metal: no default Metal device is available");
    return 0;
  }
  return (int64_t)(intptr_t)device;
}

void mwg_mtl_device_destroy(int64_t handle) {
  if (!handle || !mtl_init()) return;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)handle;
  msg_void0(device, "release");
}

int64_t mwg_mtl_device_name(
  int64_t device_handle,
  uint8_t *destination,
  int32_t capacity
) {
  if (!device_handle || !destination || capacity <= 0 || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject name = msg0(device, "name");
  if (!name) return 0;
  const char *utf8 = ((MsgSendPointer0)g_msg_send)(name, sel("UTF8String"));
  if (!utf8) return 0;
  size_t length = strlen(utf8);
  if ((size_t)capacity - 1 < length) length = (size_t)capacity - 1;
  if (length > 0) memcpy(destination, utf8, length);
  destination[length] = '\0';
  return (int64_t)length;
}

static BOOL device_responds(ObjectiveCObject device, const char *selector_name) {
  typedef BOOL (*MsgSendResponds)(ObjectiveCObject, Selector, Selector);
  return ((MsgSendResponds)g_msg_send)(
    device,
    sel("respondsToSelector:"),
    sel(selector_name)
  );
}

static BOOL device_supports_family(ObjectiveCObject device, NSInteger family) {
  if (!device_responds(device, "supportsFamily:")) return 0;
  typedef BOOL (*MsgSendFamily)(ObjectiveCObject, Selector, NSInteger);
  return ((MsgSendFamily)g_msg_send)(device, sel("supportsFamily:"), family);
}

static ObjectiveCObject find_timestamp_counter_set(ObjectiveCObject device) {
  if (!device_responds(device, "counterSets")) return NULL;
  ObjectiveCObject sets = msg0(device, "counterSets");
  if (!sets) return NULL;
  NSUInteger count = ((MsgSendUU1)g_msg_send)(sets, sel("count"));
  for (NSUInteger i = 0; i < count; i++) {
    ObjectiveCObject set = ((MsgSendSubscript)g_msg_send)(
      sets,
      sel("objectAtIndex:"),
      i
    );
    if (!set) continue;
    ObjectiveCObject name = msg0(set, "name");
    if (!name) continue;
    const char *utf8 = ((MsgSendPointer0)g_msg_send)(name, sel("UTF8String"));
    if (utf8 && strcmp(utf8, "timestamp") == 0) {
      return set;
    }
  }
  return NULL;
}

int32_t mwg_mtl_probe_metal4(int64_t device_handle);

static ObjectiveCObject create_residency_set(
  ObjectiveCObject device,
  NSUInteger initial_capacity
) {
  ObjectiveCObject rs_desc_cls = g_object_class("MTLResidencySetDescriptor");
  if (
    !rs_desc_cls ||
    !device_responds(device, "newResidencySetWithDescriptor:error:")
  ) {
    return NULL;
  }
  ObjectiveCObject rsd = msg0(msg0(rs_desc_cls, "alloc"), "init");
  if (!rsd) return NULL;
  ((MsgSendVoidU0)g_msg_send)(rsd, sel("setInitialCapacity:"), initial_capacity);
  ObjectiveCObject err = NULL;
  typedef ObjectiveCObject (*MsgSendCreateWithError)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    ObjectiveCObject *
  );
  ObjectiveCObject rs = ((MsgSendCreateWithError)g_msg_send)(
    device,
    sel("newResidencySetWithDescriptor:error:"),
    rsd,
    &err
  );
  msg_void0(rsd, "release");
  return rs;
}

int32_t mwg_mtl_device_caps(int64_t device_handle, int64_t *out_caps) {
  if (!device_handle || !out_caps || !mtl_init()) return 0;
  for (int i = 0; i < 16; i++) out_caps[i] = 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  typedef BOOL (*MsgSendBool0)(ObjectiveCObject, Selector);
  typedef BOOL (*MsgSendBoolU)(ObjectiveCObject, Selector, NSUInteger);
  typedef uint64_t (*MsgSendU64_0)(ObjectiveCObject, Selector);

  if (device_responds(device, "supportsBCTextureCompression")) {
    out_caps[0] = ((MsgSendBool0)g_msg_send)(
      device,
      sel("supportsBCTextureCompression")
    ) ? 1 : 0;
  }
  out_caps[1] = device_supports_family(device, 1002L) ? 1 : 0; /* Apple2 */
  out_caps[2] = device_supports_family(device, 1003L) ? 1 : 0; /* Apple3 */
  out_caps[3] = device_supports_family(device, 1006L) ? 1 : 0; /* Apple6 */
  out_caps[4] = device_supports_family(device, 2002L) ? 1 : 0; /* Mac2 */
  if (device_responds(device, "supports32BitFloatFiltering")) {
    out_caps[5] = ((MsgSendBool0)g_msg_send)(
      device,
      sel("supports32BitFloatFiltering")
    ) ? 1 : 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject ts_set = find_timestamp_counter_set(device);
  if (ts_set && device_responds(device, "supportsCounterSampling:")) {
    BOOL stage = ((MsgSendBoolU)g_msg_send)(
      device,
      sel("supportsCounterSampling:"),
      0UL
    );
    BOOL draw = ((MsgSendBoolU)g_msg_send)(
      device,
      sel("supportsCounterSampling:"),
      1UL
    );
    BOOL dispatch = ((MsgSendBoolU)g_msg_send)(
      device,
      sel("supportsCounterSampling:"),
      2UL
    );
    out_caps[6] = stage ? 1 : 0;
    out_caps[7] = draw ? 1 : 0;
    out_caps[8] = dispatch ? 1 : 0;
  }
  g_pool_pop(pool);
  if (device_responds(device, "hasUnifiedMemory")) {
    out_caps[9] = ((MsgSendBool0)g_msg_send)(
      device,
      sel("hasUnifiedMemory")
    ) ? 1 : 0;
  }
  if (device_responds(device, "maxBufferLength")) {
    out_caps[10] = (int64_t)((MsgSendU64_0)g_msg_send)(
      device,
      sel("maxBufferLength")
    );
  }
  if (device_responds(device, "maxThreadsPerThreadgroup")) {
    MTLSize sz;
#if defined(__x86_64__)
    typedef void (*MsgSendSizeStret)(MTLSize *, ObjectiveCObject, Selector);
    ((MsgSendSizeStret)g_msg_send_stret)(&sz, device, sel("maxThreadsPerThreadgroup"));
#else
    typedef MTLSize (*MsgSendSize0)(ObjectiveCObject, Selector);
    sz = ((MsgSendSize0)g_msg_send)(device, sel("maxThreadsPerThreadgroup"));
#endif
    out_caps[11] = (int64_t)sz.width;
  }
  if (device_responds(device, "recommendedMaxWorkingSetSize")) {
    out_caps[12] = (int64_t)((MsgSendU64_0)g_msg_send)(
      device,
      sel("recommendedMaxWorkingSetSize")
    );
  }
  out_caps[13] = device_supports_family(device, 5001L) ? 1 : 0; /* Metal3 */
  out_caps[14] = (mwg_mtl_probe_metal4(device_handle) == 31) ? 1 : 0;
  AutoreleasePoolToken rs_pool = g_pool_push();
  ObjectiveCObject probe_rs = create_residency_set(device, 64UL);
  int rs_ok = 0;
  if (probe_rs) {
    ObjectiveCObject probe_q = msg0(device, "newCommandQueue");
    if (probe_q) {
      if (device_responds(probe_q, "addResidencySet:")) {
        rs_ok = 1;
      }
      msg_void0(probe_q, "release");
    }
    msg_void0(probe_rs, "release");
  }
  g_pool_pop(rs_pool);
  out_caps[15] = rs_ok ? 1 : 0;
  return 1;
}

static void reap_completed(MtlQueue *queue, int wait_for_one);
static void queue_residency_commit(MtlQueue *queue);
static void queue_residency_add(MtlQueue *queue, ObjectiveCObject obj);

int64_t mwg_mtl_queue_create(int64_t device_handle) {
  if (!device_handle || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject queue = msg0(device, "newCommandQueue");
  if (!queue) {
    mtl_error("metal: failed to create a command queue");
    return 0;
  }
  MtlQueue *record = calloc(1, sizeof(MtlQueue));
  if (!record) {
    msg_void0(queue, "release");
    mtl_error("metal: out of host memory for the queue record");
    return 0;
  }
  record->queue = queue;
  record->device = device;
  record->live = 1;

  AutoreleasePoolToken pool = g_pool_push();
  if (device_responds(device, "newSharedEvent")) {
    record->shared_event = msg0(device, "newSharedEvent");
  }
  ObjectiveCObject heap_desc_cls = g_object_class("MTLHeapDescriptor");
  if (heap_desc_cls && device_responds(device, "newHeapWithDescriptor:")) {
    ObjectiveCObject hd = msg0(msg0(heap_desc_cls, "alloc"), "init");
    if (hd) {
      ((MsgSendVoidU0)g_msg_send)(hd, sel("setSize:"), 4UL * 1024UL * 1024UL);
      ((MsgSendVoidU0)g_msg_send)(hd, sel("setStorageMode:"), 0UL); /* Shared */
      ((MsgSendVoidU0)g_msg_send)(hd, sel("setType:"), 0UL); /* Automatic */
      ((MsgSendVoidU0)g_msg_send)(hd, sel("setHazardTrackingMode:"), 2UL); /* Tracked */
      record->heap = ((MsgSendSetObject)g_msg_send)(
        device,
        sel("newHeapWithDescriptor:"),
        hd
      );
      msg_void0(hd, "release");
    }
  }
  ObjectiveCObject rs = create_residency_set(device, 64UL);
  if (rs) {
    if (device_responds(queue, "addResidencySet:")) {
      if (record->heap) {
        ((MsgSendVoid1)g_msg_send)(rs, sel("addAllocation:"), record->heap);
      }
      msg_void0(rs, "commit");
      msg_void0(rs, "requestResidency");
      ((MsgSendVoid1)g_msg_send)(queue, sel("addResidencySet:"), rs);
      record->residency_set = rs;
    } else {
      msg_void0(rs, "release");
    }
  }
  g_pool_pop(pool);

  record->next = g_queues;
  g_queues = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_queue_destroy(int64_t handle) {
  MtlQueue *record = find_queue(handle);
  if (!record || !record->live) return;
  if (record->command_buffer || record->pending_head || record->deferred_head) {
    mwg_mtl_queue_wait(handle);
  } else {
    if (record->blit) {
      msg_void0(record->blit, "endEncoding");
      record->blit = NULL;
    }
    if (record->compute) {
      msg_void0(record->compute, "endEncoding");
      record->compute = NULL;
    }
    if (record->render) {
      msg_void0(record->render, "endEncoding");
      record->render = NULL;
      record->render_pipeline = NULL;
    }
  }
  if (record->residency_set) {
    if (record->queue) {
      ((MsgSendVoid1)g_msg_send)(
        record->queue,
        sel("removeResidencySet:"),
        record->residency_set
      );
    }
    msg_void0(record->residency_set, "removeAllAllocations");
    msg_void0(record->residency_set, "commit");
    msg_void0(record->residency_set, "endResidency");
    msg_void0(record->residency_set, "release");
    record->residency_set = NULL;
  }
  if (record->staging_buffer) {
    msg_void0(record->staging_buffer, "release");
    record->staging_buffer = NULL;
    record->staging_capacity = 0;
    record->staging_in_residency = 0;
  }
  if (record->heap) {
    msg_void0(record->heap, "release");
    record->heap = NULL;
  }
  if (record->shared_event) {
    msg_void0(record->shared_event, "release");
    record->shared_event = NULL;
  }
  if (record->queue) {
    msg_void0(record->queue, "release");
    record->queue = NULL;
  }
  record->live = 0;
}

int64_t mwg_mtl_buffer_create_pooled(
  int64_t queue_handle,
  NSUInteger length,
  NSUInteger options
) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live || !queue->device) {
    mtl_error("metal: invalid queue for buffer creation");
    return 0;
  }
  reap_completed(queue, 0);
  NSUInteger alloc_len = (length == 0) ? 4UL : length;
  ObjectiveCObject object = NULL;
  int from_heap = 0;
  NSUInteger storage_mode = (options >> 4) & 0xfUL;
  if (
    queue->heap &&
    storage_mode == 0UL &&
    alloc_len <= 262144UL
  ) {
    NSUInteger heap_opts = (options & ~(0x3UL << 8)) | (2UL << 8);
    object = ((MsgSendObject2U)g_msg_send)(
      queue->heap,
      sel("newBufferWithLength:options:"),
      alloc_len,
      heap_opts
    );
    if (object) {
      from_heap = 1;
      queue->heap_allocations += 1;
    }
  }
  if (!object) {
    object = ((MsgSendObject2U)g_msg_send)(
      queue->device,
      sel("newBufferWithLength:options:"),
      alloc_len,
      options
    );
  }
  if (!object) {
    mtl_error("metal: failed to create a buffer");
    return 0;
  }
  MtlBuffer *record = calloc(1, sizeof(MtlBuffer));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the buffer record");
    return 0;
  }
  record->object = object;
  record->length = length;
  record->live = 1;
  record->from_heap = from_heap;
  if (!from_heap && queue->residency_set) {
    queue_residency_add(queue, object);
    record->in_residency = 1;
  }
  record->next = g_buffers;
  g_buffers = record;
  return (int64_t)(intptr_t)record;
}

static void queue_defer_object(
  MtlQueue *queue,
  ObjectiveCObject object,
  int in_residency
) {
  if (!object) return;
  if (!queue || !queue->live) {
    msg_void0(object, "release");
    return;
  }
  reap_completed(queue, 0);
  uint64_t retire_seq = queue->command_buffer
    ? (queue->submit_seq + 1ULL)
    : queue->submit_seq;
  if (retire_seq <= queue->completed_seq) {
    if (in_residency && queue->residency_set) {
      ((MsgSendVoid1)g_msg_send)(
        queue->residency_set,
        sel("removeAllocation:"),
        object
      );
      msg_void0(queue->residency_set, "commit");
      queue->residency_dirty = 0;
    }
    msg_void0(object, "release");
    return;
  }
  MtlDeferred *node = calloc(1, sizeof(MtlDeferred));
  if (!node) {
    /* Fallback: drain queue so immediate release is safe. */
    mwg_mtl_queue_wait((int64_t)(intptr_t)queue);
    if (in_residency && queue->residency_set) {
      ((MsgSendVoid1)g_msg_send)(
        queue->residency_set,
        sel("removeAllocation:"),
        object
      );
      msg_void0(queue->residency_set, "commit");
      queue->residency_dirty = 0;
    }
    msg_void0(object, "release");
    return;
  }
  node->object = object;
  node->retire_seq = retire_seq;
  node->in_residency = in_residency;
  if (queue->deferred_tail) {
    queue->deferred_tail->next = node;
    queue->deferred_tail = node;
  } else {
    queue->deferred_head = node;
    queue->deferred_tail = node;
  }
}

void mwg_mtl_buffer_destroy_deferred(int64_t queue_handle, int64_t handle) {
  MtlBuffer *record = find_buffer(handle);
  if (!record || !record->live) return;
  record->live = 0;
  ObjectiveCObject obj = record->object;
  int in_res = record->in_residency;
  record->object = NULL;
  record->in_residency = 0;
  queue_defer_object(find_queue(queue_handle), obj, in_res);
}

void mwg_mtl_texture_destroy_deferred(int64_t queue_handle, int64_t handle) {
  MtlTexture *record = find_texture(handle);
  if (!record || !record->live) return;
  record->live = 0;
  ObjectiveCObject obj = record->object;
  int in_res = record->in_residency;
  record->object = NULL;
  record->in_residency = 0;
  queue_defer_object(find_queue(queue_handle), obj, in_res);
}

int32_t mwg_mtl_queue_stats(int64_t queue_handle, int64_t *out_stats) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live || !out_stats) return 0;
  reap_completed(queue, 0);
  out_stats[0] = (int64_t)queue->submit_seq;
  out_stats[1] = (int64_t)queue->completed_seq;
  out_stats[2] = (int64_t)queue->pending_count;
  out_stats[3] = (int64_t)queue->heap_allocations;
  out_stats[4] = (int64_t)queue->staging_reuses;
  out_stats[5] = queue->residency_set ? 1 : 0;
  return 1;
}

int32_t mwg_mtl_probe_metal4(int64_t device_handle) {
  if (!device_handle || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  if (
    !device_supports_family(device, 5002L) ||
    !device_responds(device, "newMTL4CommandQueue")
  ) {
    return 0;
  }
  int32_t mask = 0;
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject m4q = msg0(device, "newMTL4CommandQueue");
  if (!m4q) {
    g_pool_pop(pool);
    return 0;
  }
  mask |= 1;
  msg_void0(m4q, "release");
  if (device_responds(device, "newCommandAllocator")) {
    ObjectiveCObject alloc = msg0(device, "newCommandAllocator");
    if (alloc) {
      mask |= 2;
      msg_void0(alloc, "release");
    }
  }
  if (device_responds(device, "newCommandBuffer")) {
    ObjectiveCObject cb = msg0(device, "newCommandBuffer");
    if (cb) {
      mask |= 4;
      msg_void0(cb, "release");
    }
  }
  typedef ObjectiveCObject (*MsgSendCreateWithError)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    ObjectiveCObject *
  );
  ObjectiveCObject comp_desc_cls = g_object_class("MTL4CompilerDescriptor");
  if (
    comp_desc_cls &&
    device_responds(device, "newCompilerWithDescriptor:error:")
  ) {
    ObjectiveCObject desc = msg0(msg0(comp_desc_cls, "alloc"), "init");
    if (desc) {
      ObjectiveCObject err = NULL;
      ObjectiveCObject comp = ((MsgSendCreateWithError)g_msg_send)(
        device,
        sel("newCompilerWithDescriptor:error:"),
        desc,
        &err
      );
      msg_void0(desc, "release");
      if (comp) {
        mask |= 8;
        msg_void0(comp, "release");
      }
    }
  }
  ObjectiveCObject arg_desc_cls = g_object_class("MTL4ArgumentTableDescriptor");
  if (
    arg_desc_cls &&
    device_responds(device, "newArgumentTableWithDescriptor:error:")
  ) {
    ObjectiveCObject desc = msg0(msg0(arg_desc_cls, "alloc"), "init");
    if (desc) {
      ((MsgSendVoidU0)g_msg_send)(desc, sel("setMaxBufferBindCount:"), 8UL);
      ObjectiveCObject err = NULL;
      ObjectiveCObject tbl = ((MsgSendCreateWithError)g_msg_send)(
        device,
        sel("newArgumentTableWithDescriptor:error:"),
        desc,
        &err
      );
      msg_void0(desc, "release");
      if (tbl) {
        mask |= 16;
        msg_void0(tbl, "release");
      }
    }
  }
  g_pool_pop(pool);
  return mask;
}

int64_t mwg_mtl_buffer_create(
  int64_t device_handle,
  NSUInteger length,
  NSUInteger options
) {
  if (!device_handle || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject object = ((MsgSendObject2U)g_msg_send)(
    device,
    sel("newBufferWithLength:options:"),
    length,
    options
  );
  if (!object) {
    mtl_error("metal: failed to create a buffer");
    return 0;
  }
  MtlBuffer *record = calloc(1, sizeof(MtlBuffer));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the buffer record");
    return 0;
  }
  record->object = object;
  record->length = length;
  record->live = 1;
  record->next = g_buffers;
  g_buffers = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_buffer_destroy(int64_t handle) {
  MtlBuffer *record = find_buffer(handle);
  if (!record || !record->live) return;
  msg_void0(record->object, "release");
  record->live = 0;
}

int32_t mwg_mtl_buffer_write(
  int64_t handle,
  NSUInteger offset,
  const uint8_t *data,
  NSUInteger length
) {
  MtlBuffer *record = find_buffer(handle);
  if (!record || !record->live || !data) {
    mtl_error("metal: write to a stale buffer");
    return 0;
  }
  if (offset + length > record->length) {
    mtl_error("metal: buffer write is out of range");
    return 0;
  }
  void *contents = ((MsgSendPointer0)g_msg_send)(
    record->object,
    sel("contents")
  );
  if (!contents) {
    mtl_error("metal: the buffer has no CPU-visible storage");
    return 0;
  }
  memcpy((uint8_t *)contents + offset, data, length);
  return 1;
}

int32_t mwg_mtl_buffer_read(
  int64_t handle,
  NSUInteger offset,
  uint8_t *data,
  NSUInteger length
) {
  MtlBuffer *record = find_buffer(handle);
  if (!record || !record->live || !data) {
    mtl_error("metal: read from a stale buffer");
    return 0;
  }
  if (offset + length > record->length) {
    mtl_error("metal: buffer read is out of range");
    return 0;
  }
  void *contents = ((MsgSendPointer0)g_msg_send)(
    record->object,
    sel("contents")
  );
  if (!contents) {
    mtl_error("metal: the buffer has no CPU-visible storage");
    return 0;
  }
  memcpy(data, (uint8_t *)contents + offset, length);
  return 1;
}

int32_t mwg_mtl_command_begin(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live) {
    mtl_error("metal: the command queue is not live");
    return 0;
  }
  if (queue->command_buffer) {
    mtl_error("metal: a command buffer is already open");
    return 0;
  }
  queue->pool = g_pool_push();
  ObjectiveCObject buffer = msg0(queue->queue, "commandBuffer");
  if (!buffer) {
    g_pool_pop(queue->pool);
    queue->pool = NULL;
    mtl_error("metal: failed to create a command buffer");
    return 0;
  }
  msg0(buffer, "retain");
  queue->command_buffer = buffer;
  return 1;
}

static void end_blit(MtlQueue *queue) {
  if (queue->blit) {
    msg_void0(queue->blit, "endEncoding");
    queue->blit = NULL;
  }
}

static void end_compute(MtlQueue *queue) {
  if (queue->compute) {
    msg_void0(queue->compute, "endEncoding");
    queue->compute = NULL;
  }
}

static void end_render(MtlQueue *queue) {
  if (queue->render) {
    msg_void0(queue->render, "endEncoding");
    queue->render = NULL;
    queue->render_pipeline = NULL;
  }
}

static void end_encoders(MtlQueue *queue) {
  end_blit(queue);
  end_compute(queue);
  end_render(queue);
}

static ObjectiveCObject ensure_blit(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->command_buffer) {
    mtl_error("metal: no command buffer is open");
    return NULL;
  }
  end_compute(queue);
  end_render(queue);
  if (!queue->blit) {
    queue->blit = msg0(queue->command_buffer, "blitCommandEncoder");
    if (!queue->blit) {
      mtl_error("metal: failed to create a blit encoder");
    }
  }
  return queue->blit;
}

static ObjectiveCObject ensure_compute(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->command_buffer) {
    mtl_error("metal: no command buffer is open");
    return NULL;
  }
  end_blit(queue);
  end_render(queue);
  if (!queue->compute) {
    queue->compute = msg0(queue->command_buffer, "computeCommandEncoder");
    if (!queue->compute) {
      mtl_error("metal: failed to create a compute encoder");
    }
  }
  return queue->compute;
}

static void release_retained(MtlQueue *queue) {
  while (queue->retained) {
    MtlRetained *retained = queue->retained;
    queue->retained = retained->next;
    msg_void0(retained->object, "release");
    free(retained);
  }
}

static void release_temp_buffers(MtlQueue *queue) {
  while (queue->temp_buffers) {
    MtlBuffer *buffer = queue->temp_buffers;
    queue->temp_buffers = buffer->next;
    if (buffer->live) {
      msg_void0(buffer->object, "release");
      buffer->live = 0;
    }
    free(buffer);
  }
}

int32_t mwg_mtl_blit_copy_buffer(
  int64_t queue_handle,
  int64_t source_handle,
  NSUInteger source_offset,
  int64_t destination_handle,
  NSUInteger destination_offset,
  NSUInteger length
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  ObjectiveCObject source = buffer_object(source_handle);
  ObjectiveCObject destination = buffer_object(destination_handle);
  if (!blit || !source || !destination) return 0;
  ((MsgSendVoidBufferCopy)g_msg_send)(
    blit,
    sel("copyFromBuffer:sourceOffset:toBuffer:destinationOffset:size:"),
    source,
    source_offset,
    destination,
    destination_offset,
    length
  );
  return 1;
}

int32_t mwg_mtl_blit_fill_buffer(
  int64_t queue_handle,
  int64_t buffer_handle,
  NSUInteger offset,
  NSUInteger length,
  uint8_t value
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!blit || !buffer) return 0;
  ((MsgSendVoidFill)g_msg_send)(
    blit,
    sel("fillBuffer:range:value:"),
    buffer,
    offset,
    length,
    value
  );
  return 1;
}

int32_t mwg_mtl_blit_copy_buffer_to_texture(
  int64_t queue_handle,
  int64_t buffer_handle,
  NSUInteger source_offset,
  NSUInteger source_bytes_per_row,
  NSUInteger source_bytes_per_image,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  int64_t texture_handle,
  NSUInteger destination_slice,
  NSUInteger destination_level,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!blit || !buffer || !texture || !texture->live) return 0;
  MTLSize size = { width, height, depth };
  MTLOrigin origin = { origin_x, origin_y, origin_z };
  typedef void (*MsgSendCopyToTexture)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    NSUInteger,
    MTLSize,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin
  );
  ((MsgSendCopyToTexture)g_msg_send)(
    blit,
    sel("copyFromBuffer:sourceOffset:sourceBytesPerRow:sourceBytesPerImage:sourceSize:toTexture:destinationSlice:destinationLevel:destinationOrigin:"),
    buffer,
    source_offset,
    source_bytes_per_row,
    source_bytes_per_image,
    size,
    texture->object,
    destination_slice,
    destination_level,
    origin
  );
  return 1;
}

int32_t mwg_mtl_blit_copy_texture_to_buffer(
  int64_t queue_handle,
  int64_t texture_handle,
  NSUInteger source_slice,
  NSUInteger source_level,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  int64_t buffer_handle,
  NSUInteger destination_offset,
  NSUInteger destination_bytes_per_row,
  NSUInteger destination_bytes_per_image
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!blit || !buffer || !texture || !texture->live) return 0;
  MTLOrigin origin = { origin_x, origin_y, origin_z };
  MTLSize size = { width, height, depth };
  typedef void (*MsgSendCopyFromTexture)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin,
    MTLSize,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    NSUInteger
  );
  ((MsgSendCopyFromTexture)g_msg_send)(
    blit,
    sel("copyFromTexture:sourceSlice:sourceLevel:sourceOrigin:sourceSize:toBuffer:destinationOffset:destinationBytesPerRow:destinationBytesPerImage:"),
    texture->object,
    source_slice,
    source_level,
    origin,
    size,
    buffer,
    destination_offset,
    destination_bytes_per_row,
    destination_bytes_per_image
  );
  return 1;
}

int32_t mwg_mtl_blit_copy_texture_to_texture(
  int64_t queue_handle,
  int64_t source_handle,
  NSUInteger source_slice,
  NSUInteger source_level,
  NSUInteger source_x,
  NSUInteger source_y,
  NSUInteger source_z,
  int64_t destination_handle,
  NSUInteger destination_slice,
  NSUInteger destination_level,
  NSUInteger destination_x,
  NSUInteger destination_y,
  NSUInteger destination_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  MtlTexture *source = find_texture(source_handle);
  MtlTexture *destination = find_texture(destination_handle);
  if (!blit || !source || !destination || !source->live || !destination->live) {
    return 0;
  }
  MTLOrigin source_origin = { source_x, source_y, source_z };
  MTLOrigin destination_origin = { destination_x, destination_y, destination_z };
  MTLSize size = { width, height, depth };
  typedef void (*MsgSendCopyTextureToTexture)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin,
    MTLSize,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin
  );
  ((MsgSendCopyTextureToTexture)g_msg_send)(
    blit,
    sel("copyFromTexture:sourceSlice:sourceLevel:sourceOrigin:sourceSize:toTexture:destinationSlice:destinationLevel:destinationOrigin:"),
    source->object,
    source_slice,
    source_level,
    source_origin,
    size,
    destination->object,
    destination_slice,
    destination_level,
    destination_origin
  );
  return 1;
}

int32_t mwg_mtl_blit_clear_texture(
  int64_t queue_handle,
  int64_t texture_handle,
  NSUInteger mip,
  NSUInteger slice,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  NSUInteger row_bytes
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!queue || !texture || !texture->live) return 0;
  NSUInteger image_bytes = row_bytes * height;
  NSUInteger total = image_bytes * depth;
  ObjectiveCObject buffer = ((MsgSendObject2U)g_msg_send)(
    queue->device,
    sel("newBufferWithLength:options:"),
    total,
    0
  );
  if (!buffer) {
    mtl_error("metal: failed to create a clear staging buffer");
    return 0;
  }
  void *contents = ((MsgSendPointer0)g_msg_send)(
    buffer,
    sel("contents")
  );
  if (contents) memset(contents, 0, total);
  MtlBuffer *temporary = calloc(1, sizeof(MtlBuffer));
  if (!temporary) {
    msg_void0(buffer, "release");
    mtl_error("metal: out of host memory for the clear staging buffer");
    return 0;
  }
  temporary->object = buffer;
  temporary->length = total;
  temporary->live = 1;
  temporary->next = queue->temp_buffers;
  queue->temp_buffers = temporary;
  return mwg_mtl_blit_copy_buffer_to_texture(
    queue_handle,
    (int64_t)(intptr_t)temporary,
    0,
    row_bytes,
    image_bytes,
    width,
    height,
    depth,
    texture_handle,
    slice,
    mip,
    origin_x,
    origin_y,
    origin_z
  );
}

int64_t mwg_mtl_library_create(
  int64_t device_handle,
  const uint8_t *source,
  NSUInteger length
) {
  if (!device_handle || !source || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject source_string = string_from_bytes(source, length);
  if (!source_string) {
    mtl_error("metal: failed to create the shader source string");
    return 0;
  }
  ObjectiveCObject error = NULL;
  typedef ObjectiveCObject (*MsgSendNewLibrary)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    ObjectiveCObject,
    ObjectiveCObject *
  );
  ObjectiveCObject object = ((MsgSendNewLibrary)g_msg_send)(
    device,
    sel("newLibraryWithSource:options:error:"),
    source_string,
    NULL,
    &error
  );
  release_string(source_string);
  if (!object) {
    char *description = copy_error_description(error);
    if (description) {
      mtl_error(description);
      free(description);
    } else {
      mtl_error("metal: failed to compile the shader library");
    }
    return 0;
  }
  MtlLibrary *record = calloc(1, sizeof(MtlLibrary));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the library record");
    return 0;
  }
  record->object = object;
  record->live = 1;
  record->next = g_libraries;
  g_libraries = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_library_destroy(int64_t handle) {
  MtlLibrary *record = find_library(handle);
  if (!record || !record->live) return;
  msg_void0(record->object, "release");
  record->live = 0;
}

int64_t mwg_mtl_compute_pipeline_create(
  int64_t device_handle,
  int64_t library_handle,
  const uint8_t *entry,
  NSUInteger length
) {
  if (!device_handle || !entry || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  MtlLibrary *library = find_library(library_handle);
  if (!library || !library->live) {
    mtl_error("metal: compute pipeline library is not live");
    return 0;
  }
  ObjectiveCObject entry_string = string_from_bytes(entry, length);
  if (!entry_string) {
    mtl_error("metal: failed to create the compute entry string");
    return 0;
  }
  ObjectiveCObject function = ((MsgSendSetObject1)g_msg_send)(
    library->object,
    sel("newFunctionWithName:"),
    entry_string
  );
  release_string(entry_string);
  if (!function) {
    mtl_error("metal: the compute entry point was not found");
    return 0;
  }
  ObjectiveCObject error = NULL;
  typedef ObjectiveCObject (*MsgSendNewPipeline)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    ObjectiveCObject *
  );
  ObjectiveCObject object = ((MsgSendNewPipeline)g_msg_send)(
    device,
    sel("newComputePipelineStateWithFunction:error:"),
    function,
    &error
  );
  msg_void0(function, "release");
  if (!object) {
    char *description = copy_error_description(error);
    if (description) {
      mtl_error(description);
      free(description);
    } else {
      mtl_error("metal: failed to create the compute pipeline");
    }
    return 0;
  }
  MtlComputePipeline *record = calloc(1, sizeof(MtlComputePipeline));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the compute pipeline record");
    return 0;
  }
  record->object = object;
  record->live = 1;
  record->next = g_compute_pipelines;
  g_compute_pipelines = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_compute_pipeline_destroy(int64_t handle) {
  MtlComputePipeline *record = find_compute_pipeline(handle);
  if (!record || !record->live) return;
  msg_void0(record->object, "release");
  record->live = 0;
}

int64_t mwg_mtl_sampler_create(
  int64_t device_handle,
  int32_t address_u,
  int32_t address_v,
  int32_t address_w,
  int32_t mag_filter,
  int32_t min_filter,
  int32_t mip_filter,
  double lod_min,
  double lod_max,
  int32_t max_anisotropy,
  int32_t compare
) {
  if (!device_handle || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject cls = g_object_class("MTLSamplerDescriptor");
  if (!cls) {
    mtl_error("metal: MTLSamplerDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject desc = msg0(msg0(cls, "alloc"), "init");
  if (!desc) {
    mtl_error("metal: failed to create a sampler descriptor");
    return 0;
  }
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setSAddressMode:"), address_u);
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setTAddressMode:"), address_v);
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setRAddressMode:"), address_w);
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setMinFilter:"), min_filter);
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setMagFilter:"), mag_filter);
  ((MsgSendVoidU0)g_msg_send)(desc, sel("setMipFilter:"), mip_filter);
  ((MsgSendVoidFloat)g_msg_send)(desc, sel("setLodMinClamp:"), (float)lod_min);
  ((MsgSendVoidFloat)g_msg_send)(desc, sel("setLodMaxClamp:"), (float)lod_max);
  if (max_anisotropy > 1) {
    ((MsgSendVoidU0)g_msg_send)(
      desc,
      sel("setMaxAnisotropy:"),
      (NSUInteger)max_anisotropy
    );
  }
  if (compare >= 0) {
    ((MsgSendVoidU0)g_msg_send)(desc, sel("setCompareFunction:"), compare);
  }
  ObjectiveCObject object = ((MsgSendSetObject)g_msg_send)(
    device,
    sel("newSamplerStateWithDescriptor:"),
    desc
  );
  msg_void0(desc, "release");
  if (!object) {
    mtl_error("metal: failed to create a sampler state");
    return 0;
  }
  MtlSampler *record = calloc(1, sizeof(MtlSampler));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the sampler record");
    return 0;
  }
  record->object = object;
  record->live = 1;
  record->next = g_samplers;
  g_samplers = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_sampler_destroy(int64_t handle) {
  MtlSampler *record = find_sampler(handle);
  if (!record || !record->live) return;
  msg_void0(record->object, "release");
  record->live = 0;
}

static ObjectiveCObject library_function(
  MtlLibrary *library,
  const uint8_t *entry,
  NSUInteger length
) {
  if (!library || !library->live || !entry || length == 0) return NULL;
  ObjectiveCObject entry_string = string_from_bytes(entry, length);
  if (!entry_string) return NULL;
  ObjectiveCObject function = ((MsgSendSetObject1)g_msg_send)(
    library->object,
    sel("newFunctionWithName:"),
    entry_string
  );
  release_string(entry_string);
  return function;
}

int64_t mwg_mtl_render_pipeline_create(
  int64_t device_handle,
  int64_t vertex_library_handle,
  const uint8_t *vertex_entry,
  NSUInteger vertex_length,
  int64_t fragment_library_handle,
  const uint8_t *fragment_entry,
  NSUInteger fragment_length,
  const int32_t *stream,
  int32_t count
) {
  if (!device_handle || !stream || count <= 0 || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  MtlLibrary *vertex_library = find_library(vertex_library_handle);
  if (!vertex_library || !vertex_library->live) {
    mtl_error("metal: the vertex shader library is not live");
    return 0;
  }
  ObjectiveCObject vertex_function = library_function(
    vertex_library,
    vertex_entry,
    vertex_length
  );
  if (!vertex_function) {
    mtl_error("metal: the vertex entry point was not found");
    return 0;
  }
  ObjectiveCObject fragment_function = NULL;
  if (fragment_library_handle != 0 && fragment_entry && fragment_length > 0) {
    MtlLibrary *fragment_library = find_library(fragment_library_handle);
    if (!fragment_library || !fragment_library->live) {
      msg_void0(vertex_function, "release");
      mtl_error("metal: the fragment shader library is not live");
      return 0;
    }
    fragment_function = library_function(
      fragment_library,
      fragment_entry,
      fragment_length
    );
    if (!fragment_function) {
      msg_void0(vertex_function, "release");
      mtl_error("metal: the fragment entry point was not found");
      return 0;
    }
  }

  int32_t *cursor = (int32_t *)stream;
#define MTL_NEXT() (*cursor++)
  int32_t topology = MTL_NEXT();
  int32_t front_face = MTL_NEXT();
  int32_t cull_mode = MTL_NEXT();
  int32_t unclipped_depth = MTL_NEXT();

  ObjectiveCObject vertex_descriptor = NULL;
  int32_t buffer_count = MTL_NEXT();
  if (buffer_count > 0) {
    ObjectiveCObject vertex_descriptor_class = g_object_class(
      "MTLVertexDescriptor"
    );
    if (!vertex_descriptor_class) {
      msg_void0(vertex_function, "release");
      if (fragment_function) msg_void0(fragment_function, "release");
      mtl_error("metal: MTLVertexDescriptor is unavailable");
      return 0;
    }
    vertex_descriptor = msg0(msg0(vertex_descriptor_class, "alloc"), "init");
    ObjectiveCObject layouts = msg0(vertex_descriptor, "layouts");
    ObjectiveCObject attributes = msg0(vertex_descriptor, "attributes");
    for (int32_t i = 0; i < buffer_count; i++) {
      int32_t stride = MTL_NEXT();
      int32_t step_mode = MTL_NEXT();
      int32_t attribute_count = MTL_NEXT();
      NSUInteger buffer_index = (NSUInteger)(20 + i);
      ObjectiveCObject layout = ((MsgSendSubscript)g_msg_send)(
        layouts,
        sel("objectAtIndexedSubscript:"),
        buffer_index
      );
      ((MsgSendVoidU0)g_msg_send)(layout, sel("setStride:"), (NSUInteger)stride);
      if (stride == 0) {
        ((MsgSendVoidU0)g_msg_send)(layout, sel("setStepFunction:"), 0UL);
        ((MsgSendVoidU0)g_msg_send)(layout, sel("setStepRate:"), 0UL);
      } else {
        ((MsgSendVoidU0)g_msg_send)(
          layout,
          sel("setStepFunction:"),
          step_mode == 1 ? 2UL : 1UL
        );
        ((MsgSendVoidU0)g_msg_send)(layout, sel("setStepRate:"), 1UL);
      }
      for (int32_t j = 0; j < attribute_count; j++) {
        int32_t location = MTL_NEXT();
        int32_t format = MTL_NEXT();
        int32_t offset = MTL_NEXT();
        ObjectiveCObject attribute = ((MsgSendSubscript)g_msg_send)(
          attributes,
          sel("objectAtIndexedSubscript:"),
          (NSUInteger)location
        );
        ((MsgSendVoidU0)g_msg_send)(
          attribute,
          sel("setFormat:"),
          (NSUInteger)format
        );
        ((MsgSendVoidU0)g_msg_send)(
          attribute,
          sel("setOffset:"),
          (NSUInteger)offset
        );
        ((MsgSendVoidU0)g_msg_send)(
          attribute,
          sel("setBufferIndex:"),
          buffer_index
        );
      }
    }
  }

  ObjectiveCObject descriptor_class = g_object_class("MTLRenderPipelineDescriptor");
  if (!descriptor_class) {
    msg_void0(vertex_function, "release");
    if (fragment_function) msg_void0(fragment_function, "release");
    if (vertex_descriptor) msg_void0(vertex_descriptor, "release");
    mtl_error("metal: MTLRenderPipelineDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject descriptor = msg0(msg0(descriptor_class, "alloc"), "init");
  ((MsgSendVoid1)g_msg_send)(
    descriptor,
    sel("setVertexFunction:"),
    vertex_function
  );
  if (fragment_function) {
    ((MsgSendVoid1)g_msg_send)(
      descriptor,
      sel("setFragmentFunction:"),
      fragment_function
    );
  }
  if (vertex_descriptor) {
    ((MsgSendVoid1)g_msg_send)(
      descriptor,
      sel("setVertexDescriptor:"),
      vertex_descriptor
    );
  }

  ObjectiveCObject color_attachments = msg0(descriptor, "colorAttachments");
  int32_t color_count = MTL_NEXT();
  for (int32_t i = 0; i < color_count; i++) {
    int32_t pixel_format = MTL_NEXT();
    int32_t blend_enabled = MTL_NEXT();
    int32_t src_rgb = MTL_NEXT();
    int32_t dst_rgb = MTL_NEXT();
    int32_t op_rgb = MTL_NEXT();
    int32_t src_alpha = MTL_NEXT();
    int32_t dst_alpha = MTL_NEXT();
    int32_t op_alpha = MTL_NEXT();
    int32_t write_mask = MTL_NEXT();
    ObjectiveCObject attachment = ((MsgSendSubscript)g_msg_send)(
      color_attachments,
      sel("objectAtIndexedSubscript:"),
      (NSUInteger)i
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setPixelFormat:"),
      (NSUInteger)pixel_format
    );
    ((MsgSendVoidBool)g_msg_send)(
      attachment,
      sel("setBlendingEnabled:"),
      blend_enabled ? 1 : 0
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setSourceRGBBlendFactor:"),
      (NSUInteger)src_rgb
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setDestinationRGBBlendFactor:"),
      (NSUInteger)dst_rgb
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setRgbBlendOperation:"),
      (NSUInteger)op_rgb
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setSourceAlphaBlendFactor:"),
      (NSUInteger)src_alpha
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setDestinationAlphaBlendFactor:"),
      (NSUInteger)dst_alpha
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setAlphaBlendOperation:"),
      (NSUInteger)op_alpha
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setWriteMask:"),
      (NSUInteger)write_mask
    );
  }

  int32_t has_depth = MTL_NEXT();
  int32_t depth_pixel_format = MTL_NEXT();
  int32_t stencil_pixel_format = MTL_NEXT();
  int32_t depth_write = MTL_NEXT();
  int32_t depth_compare = MTL_NEXT();
  int32_t front_compare = MTL_NEXT();
  int32_t front_fail = MTL_NEXT();
  int32_t front_depth_fail = MTL_NEXT();
  int32_t front_pass = MTL_NEXT();
  int32_t back_compare = MTL_NEXT();
  int32_t back_fail = MTL_NEXT();
  int32_t back_depth_fail = MTL_NEXT();
  int32_t back_pass = MTL_NEXT();
  int32_t stencil_read_mask = MTL_NEXT();
  int32_t stencil_write_mask = MTL_NEXT();
  int32_t sample_count = MTL_NEXT();
  int32_t alpha_to_coverage = MTL_NEXT();
#undef MTL_NEXT

  if (depth_pixel_format > 0) {
    ((MsgSendVoidU0)g_msg_send)(
      descriptor,
      sel("setDepthAttachmentPixelFormat:"),
      (NSUInteger)depth_pixel_format
    );
  }
  if (stencil_pixel_format > 0) {
    ((MsgSendVoidU0)g_msg_send)(
      descriptor,
      sel("setStencilAttachmentPixelFormat:"),
      (NSUInteger)stencil_pixel_format
    );
  }
  ((MsgSendVoidU0)g_msg_send)(
    descriptor,
    sel("setRasterSampleCount:"),
    (NSUInteger)(sample_count > 0 ? sample_count : 1)
  );
  ((MsgSendVoidBool)g_msg_send)(
    descriptor,
    sel("setAlphaToCoverageEnabled:"),
    alpha_to_coverage ? 1 : 0
  );

  ObjectiveCObject depth_state = NULL;
  if (has_depth) {
    ObjectiveCObject depth_descriptor_class = g_object_class(
      "MTLDepthStencilDescriptor"
    );
    ObjectiveCObject stencil_descriptor_class = g_object_class(
      "MTLStencilDescriptor"
    );
    if (!depth_descriptor_class || !stencil_descriptor_class) {
      msg_void0(descriptor, "release");
      msg_void0(vertex_function, "release");
      if (fragment_function) msg_void0(fragment_function, "release");
      if (vertex_descriptor) msg_void0(vertex_descriptor, "release");
      mtl_error("metal: depth-stencil descriptors are unavailable");
      return 0;
    }
    ObjectiveCObject depth_descriptor = msg0(
      msg0(depth_descriptor_class, "alloc"),
      "init"
    );
    ((MsgSendVoidU0)g_msg_send)(
      depth_descriptor,
      sel("setDepthCompareFunction:"),
      (NSUInteger)depth_compare
    );
    ((MsgSendVoidBool)g_msg_send)(
      depth_descriptor,
      sel("setDepthWriteEnabled:"),
      depth_write ? 1 : 0
    );
    if (stencil_pixel_format > 0) {
      ObjectiveCObject front = msg0(
        msg0(stencil_descriptor_class, "alloc"),
        "init"
      );
      ObjectiveCObject back = msg0(
        msg0(stencil_descriptor_class, "alloc"),
        "init"
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setStencilCompareFunction:"),
        (NSUInteger)front_compare
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setStencilFailureOperation:"),
        (NSUInteger)front_fail
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setDepthFailureOperation:"),
        (NSUInteger)front_depth_fail
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setDepthStencilPassOperation:"),
        (NSUInteger)front_pass
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setReadMask:"),
        (NSUInteger)(stencil_read_mask & 0xff)
      );
      ((MsgSendVoidU0)g_msg_send)(
        front,
        sel("setWriteMask:"),
        (NSUInteger)(stencil_write_mask & 0xff)
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setStencilCompareFunction:"),
        (NSUInteger)back_compare
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setStencilFailureOperation:"),
        (NSUInteger)back_fail
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setDepthFailureOperation:"),
        (NSUInteger)back_depth_fail
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setDepthStencilPassOperation:"),
        (NSUInteger)back_pass
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setReadMask:"),
        (NSUInteger)(stencil_read_mask & 0xff)
      );
      ((MsgSendVoidU0)g_msg_send)(
        back,
        sel("setWriteMask:"),
        (NSUInteger)(stencil_write_mask & 0xff)
      );
      ((MsgSendVoid1)g_msg_send)(
        depth_descriptor,
        sel("setFrontFaceStencil:"),
        front
      );
      ((MsgSendVoid1)g_msg_send)(
        depth_descriptor,
        sel("setBackFaceStencil:"),
        back
      );
      msg_void0(front, "release");
      msg_void0(back, "release");
    }
    depth_state = ((MsgSendSetObject)g_msg_send)(
      device,
      sel("newDepthStencilStateWithDescriptor:"),
      depth_descriptor
    );
    msg_void0(depth_descriptor, "release");
    if (!depth_state) {
      msg_void0(descriptor, "release");
      msg_void0(vertex_function, "release");
      if (fragment_function) msg_void0(fragment_function, "release");
      if (vertex_descriptor) msg_void0(vertex_descriptor, "release");
      mtl_error("metal: failed to create the depth-stencil state");
      return 0;
    }
  }

  ObjectiveCObject error = NULL;
  typedef ObjectiveCObject (*MsgSendNewRenderPipeline)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    ObjectiveCObject *
  );
  ObjectiveCObject object = ((MsgSendNewRenderPipeline)g_msg_send)(
    device,
    sel("newRenderPipelineStateWithDescriptor:error:"),
    descriptor,
    &error
  );
  msg_void0(descriptor, "release");
  msg_void0(vertex_function, "release");
  if (fragment_function) msg_void0(fragment_function, "release");
  if (vertex_descriptor) msg_void0(vertex_descriptor, "release");
  if (!object) {
    if (depth_state) msg_void0(depth_state, "release");
    char *description = copy_error_description(error);
    if (description) {
      mtl_error(description);
      free(description);
    } else {
      mtl_error("metal: failed to create the render pipeline");
    }
    return 0;
  }
  MtlRenderPipeline *record = calloc(1, sizeof(MtlRenderPipeline));
  if (!record) {
    msg_void0(object, "release");
    if (depth_state) msg_void0(depth_state, "release");
    mtl_error("metal: out of host memory for the render pipeline record");
    return 0;
  }
  record->object = object;
  record->depth_stencil = depth_state;
  record->primitive_type = (NSUInteger)topology;
  record->front_face = (NSUInteger)front_face;
  record->cull_mode = (NSUInteger)cull_mode;
  record->unclipped_depth = (NSUInteger)unclipped_depth;
  record->live = 1;
  record->next = g_render_pipelines;
  g_render_pipelines = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_render_pipeline_destroy(int64_t handle) {
  MtlRenderPipeline *record = find_render_pipeline(handle);
  if (!record || !record->live) return;
  if (record->depth_stencil) {
    msg_void0(record->depth_stencil, "release");
    record->depth_stencil = NULL;
  }
  msg_void0(record->object, "release");
  record->live = 0;
}

static ObjectiveCObject ensure_render(int64_t queue_handle);

int64_t mwg_mtl_query_set_create(
  int64_t device_handle,
  int32_t kind,
  NSUInteger count
) {
  if (!device_handle || count == 0 || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject obj = NULL;
  if (kind == 0) {
    NSUInteger bytes = count * 8UL;
    obj = ((MsgSendObject2U)g_msg_send)(
      device,
      sel("newBufferWithLength:options:"),
      bytes,
      0UL
    );
    if (!obj) {
      mtl_error("metal: failed to allocate occlusion query visibility buffer");
      return 0;
    }
    void *ptr = ((MsgSendPointer0)g_msg_send)(obj, sel("contents"));
    if (ptr) memset(ptr, 0, bytes);
  } else {
    AutoreleasePoolToken pool = g_pool_push();
    ObjectiveCObject ts_set = find_timestamp_counter_set(device);
    ObjectiveCObject desc_cls = g_object_class(
      "MTLCounterSampleBufferDescriptor"
    );
    if (!ts_set || !desc_cls) {
      g_pool_pop(pool);
      mtl_error("metal: timestamp counter set is not supported on this device");
      return 0;
    }
    ObjectiveCObject desc = msg0(msg0(desc_cls, "alloc"), "init");
    if (!desc) {
      g_pool_pop(pool);
      mtl_error("metal: failed to allocate MTLCounterSampleBufferDescriptor");
      return 0;
    }
    ((MsgSendVoid1)g_msg_send)(desc, sel("setCounterSet:"), ts_set);
    ((MsgSendVoidU0)g_msg_send)(desc, sel("setStorageMode:"), 0UL);
    ((MsgSendVoidU0)g_msg_send)(desc, sel("setSampleCount:"), count);
    ObjectiveCObject err = NULL;
    typedef ObjectiveCObject (*MsgSendNewCSB)(
      ObjectiveCObject,
      Selector,
      ObjectiveCObject,
      ObjectiveCObject *
    );
    obj = ((MsgSendNewCSB)g_msg_send)(
      device,
      sel("newCounterSampleBufferWithDescriptor:error:"),
      desc,
      &err
    );
    msg_void0(desc, "release");
    if (!obj) {
      char *msg = copy_error_description(err);
      if (msg) {
        mtl_error(msg);
        free(msg);
      } else {
        mtl_error("metal: failed to create timestamp counter sample buffer");
      }
      g_pool_pop(pool);
      return 0;
    }
    g_pool_pop(pool);
  }
  MtlQuerySet *qs = calloc(1, sizeof(MtlQuerySet));
  if (!qs) {
    msg_void0(obj, "release");
    mtl_error("metal: out of host memory for query set");
    return 0;
  }
  qs->kind = kind;
  qs->count = count;
  qs->object = obj;
  qs->live = 1;
  qs->next = g_query_sets;
  g_query_sets = qs;
  return (int64_t)(intptr_t)qs;
}

void mwg_mtl_query_set_destroy(int64_t handle) {
  MtlQuerySet *qs = find_query_set(handle);
  if (!qs || !qs->live) return;
  if (qs->object) {
    msg_void0(qs->object, "release");
    qs->object = NULL;
  }
  qs->live = 0;
}

int32_t mwg_mtl_render_pass_set_occlusion(
  int64_t pass_handle,
  int64_t query_set_handle
) {
  MtlRenderPass *pass = find_render_pass(pass_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  if (!pass || !pass->live || !qs || !qs->live || qs->kind != 0) {
    mtl_error("metal: invalid occlusion query set for render pass");
    return 0;
  }
  ((MsgSendVoid1)g_msg_send)(
    pass->descriptor,
    sel("setVisibilityResultBuffer:"),
    qs->object
  );
  return 1;
}

int32_t mwg_mtl_render_pass_set_timestamps(
  int64_t pass_handle,
  int64_t query_set_handle,
  int32_t begin_index,
  int32_t end_index
) {
  MtlRenderPass *pass = find_render_pass(pass_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  if (!pass || !pass->live || !qs || !qs->live || qs->kind != 1) {
    mtl_error("metal: invalid timestamp query set for render pass");
    return 0;
  }
  ObjectiveCObject attachments = msg0(
    pass->descriptor,
    "sampleBufferAttachments"
  );
  if (!attachments) {
    mtl_error("metal: render pass sampleBufferAttachments unavailable");
    return 0;
  }
  ObjectiveCObject att = ((MsgSendSubscript)g_msg_send)(
    attachments,
    sel("objectAtIndexedSubscript:"),
    0UL
  );
  if (!att) {
    mtl_error("metal: failed to fetch render sample buffer attachment 0");
    return 0;
  }
  NSUInteger dont_sample = (NSUInteger)-1;
  ((MsgSendVoid1)g_msg_send)(att, sel("setSampleBuffer:"), qs->object);
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setStartOfVertexSampleIndex:"),
    begin_index >= 0 ? (NSUInteger)begin_index : dont_sample
  );
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setEndOfVertexSampleIndex:"),
    dont_sample
  );
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setStartOfFragmentSampleIndex:"),
    dont_sample
  );
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setEndOfFragmentSampleIndex:"),
    end_index >= 0 ? (NSUInteger)end_index : dont_sample
  );
  return 1;
}

int32_t mwg_mtl_render_set_visibility_mode(
  int64_t queue_handle,
  int32_t mode,
  NSUInteger offset
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  ((MsgSendVoidUInt2)g_msg_send)(
    render,
    sel("setVisibilityResultMode:offset:"),
    (NSUInteger)mode,
    offset
  );
  return 1;
}

int32_t mwg_mtl_render_write_timestamp(
  int64_t queue_handle,
  int64_t query_set_handle,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  if (!render || !qs || !qs->live || qs->kind != 1) {
    mtl_error("metal: invalid render timestamp write");
    return 0;
  }
  typedef void (*MsgSendSampleCounters)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    BOOL
  );
  ((MsgSendSampleCounters)g_msg_send)(
    render,
    sel("sampleCountersInBuffer:atSampleIndex:withBarrier:"),
    qs->object,
    index,
    1
  );
  return 1;
}

int32_t mwg_mtl_compute_begin_with_timestamps(
  int64_t queue_handle,
  int64_t query_set_handle,
  int32_t begin_index,
  int32_t end_index
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  if (!queue || !queue->live || !queue->command_buffer || !qs || !qs->live ||
      qs->kind != 1) {
    mtl_error("metal: invalid compute pass timestamp descriptor");
    return 0;
  }
  end_encoders(queue);
  ObjectiveCObject cls = g_object_class("MTLComputePassDescriptor");
  if (!cls) {
    mtl_error("metal: MTLComputePassDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject desc = msg0(cls, "computePassDescriptor");
  if (!desc) {
    mtl_error("metal: failed to allocate MTLComputePassDescriptor");
    return 0;
  }
  ObjectiveCObject attachments = msg0(desc, "sampleBufferAttachments");
  ObjectiveCObject att = ((MsgSendSubscript)g_msg_send)(
    attachments,
    sel("objectAtIndexedSubscript:"),
    0UL
  );
  NSUInteger dont_sample = (NSUInteger)-1;
  ((MsgSendVoid1)g_msg_send)(att, sel("setSampleBuffer:"), qs->object);
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setStartOfEncoderSampleIndex:"),
    begin_index >= 0 ? (NSUInteger)begin_index : dont_sample
  );
  ((MsgSendVoidU0)g_msg_send)(
    att,
    sel("setEndOfEncoderSampleIndex:"),
    end_index >= 0 ? (NSUInteger)end_index : dont_sample
  );
  ObjectiveCObject encoder = msg1object(
    queue->command_buffer,
    "computeCommandEncoderWithDescriptor:",
    desc
  );
  if (!encoder) {
    mtl_error("metal: failed to create compute encoder with timestamps");
    return 0;
  }
  queue->compute = encoder;
  return 1;
}

int32_t mwg_mtl_compute_write_timestamp(
  int64_t queue_handle,
  int64_t query_set_handle,
  NSUInteger index
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  if (!compute || !qs || !qs->live || qs->kind != 1) {
    mtl_error("metal: invalid compute timestamp write");
    return 0;
  }
  typedef void (*MsgSendSampleCounters)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    BOOL
  );
  ((MsgSendSampleCounters)g_msg_send)(
    compute,
    sel("sampleCountersInBuffer:atSampleIndex:withBarrier:"),
    qs->object,
    index,
    1
  );
  return 1;
}

int32_t mwg_mtl_blit_resolve_query_set(
  int64_t queue_handle,
  int64_t query_set_handle,
  NSUInteger first_query,
  NSUInteger query_count,
  int64_t dst_buffer_handle,
  NSUInteger dst_offset
) {
  ObjectiveCObject blit = ensure_blit(queue_handle);
  MtlQuerySet *qs = find_query_set(query_set_handle);
  ObjectiveCObject dst = buffer_object(dst_buffer_handle);
  if (!blit || !qs || !qs->live || !dst) {
    mtl_error("metal: invalid resolveQuerySet arguments");
    return 0;
  }
  if (qs->kind == 0) {
    ((MsgSendVoidBufferCopy)g_msg_send)(
      blit,
      sel("copyFromBuffer:sourceOffset:toBuffer:destinationOffset:size:"),
      qs->object,
      first_query * 8UL,
      dst,
      dst_offset,
      query_count * 8UL
    );
  } else {
    /* On Apple Silicon (including M4), MTLBlitCommandEncoder.resolveCounters
     * can read zero before hardware counter writeback finishes; resolving via
     * MTLCounterSampleBuffer.resolveCounterRange: after completing prior work
     * yields the exact hardware timestamps and keeps subsequent GPU commands
     * in the same submission coherent. */
    MtlBuffer *dst_rec = find_buffer(dst_buffer_handle);
    if (!dst_rec || !dst_rec->live) {
      mtl_error("metal: resolveQuerySet destination buffer is not live");
      return 0;
    }
    if (dst_offset + query_count * 8UL > dst_rec->length) {
      mtl_error("metal: resolveQuerySet destination range out of bounds");
      return 0;
    }
    if (!mwg_mtl_command_end(queue_handle)) return 0;
    if (!mwg_mtl_queue_wait(queue_handle)) return 0;
    AutoreleasePoolToken pool = g_pool_push();
    typedef struct {
      NSUInteger location;
      NSUInteger length;
    } MtlRange;
    MtlRange range = { first_query, query_count };
    typedef ObjectiveCObject (*MsgSendResolveRange)(
      ObjectiveCObject,
      Selector,
      MtlRange
    );
    ObjectiveCObject data = ((MsgSendResolveRange)g_msg_send)(
      qs->object,
      sel("resolveCounterRange:"),
      range
    );
    if (!data) {
      g_pool_pop(pool);
      mtl_error("metal: resolveCounterRange returned nil");
      return 0;
    }
    const void *src_bytes = ((MsgSendPointer0)g_msg_send)(data, sel("bytes"));
    NSUInteger data_len = ((MsgSendUU1)g_msg_send)(data, sel("length"));
    void *dst_ptr = ((MsgSendPointer0)g_msg_send)(dst, sel("contents"));
    if (!src_bytes || !dst_ptr || data_len < query_count * 8UL) {
      g_pool_pop(pool);
      mtl_error("metal: failed to copy resolved counter data");
      return 0;
    }
    memcpy((uint8_t *)dst_ptr + dst_offset, src_bytes, query_count * 8UL);
    g_pool_pop(pool);
    if (!mwg_mtl_command_begin(queue_handle)) return 0;
  }
  return 1;
}

int32_t mwg_mtl_compute_begin(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live) {
    mtl_error("metal: the command queue is not live");
    return 0;
  }
  return ensure_compute(queue_handle) ? 1 : 0;
}

int32_t mwg_mtl_compute_set_pipeline(
  int64_t queue_handle,
  int64_t pipeline_handle
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  MtlComputePipeline *pipeline = find_compute_pipeline(pipeline_handle);
  if (!compute || !pipeline || !pipeline->live) {
    mtl_error("metal: compute pipeline is not live");
    return 0;
  }
  ((MsgSendSetObject1)g_msg_send)(
    compute,
    sel("setComputePipelineState:"),
    pipeline->object
  );
  return 1;
}

int32_t mwg_mtl_compute_set_buffer(
  int64_t queue_handle,
  int64_t buffer_handle,
  NSUInteger offset,
  NSUInteger index
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!compute || !buffer) return 0;
  ((MsgSendVoidBuffer)g_msg_send)(
    compute,
    sel("setBuffer:offset:atIndex:"),
    buffer,
    offset,
    index
  );
  return 1;
}

int32_t mwg_mtl_compute_dispatch(
  int64_t queue_handle,
  NSUInteger groups_x,
  NSUInteger groups_y,
  NSUInteger groups_z,
  NSUInteger threads_x,
  NSUInteger threads_y,
  NSUInteger threads_z
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  if (!compute) return 0;
  MTLSize groups = { groups_x, groups_y, groups_z };
  MTLSize threads = { threads_x, threads_y, threads_z };
  ((MsgSendVoidSizes)g_msg_send)(
    compute,
    sel("dispatchThreadgroups:threadsPerThreadgroup:"),
    groups,
    threads
  );
  return 1;
}

int32_t mwg_mtl_compute_end(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live) {
    mtl_error("metal: the command queue is not live");
    return 0;
  }
  end_compute(queue);
  return 1;
}

int32_t mwg_mtl_compute_set_texture(
  int64_t queue_handle,
  int64_t texture_handle,
  NSUInteger index
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!compute || !texture || !texture->live) {
    mtl_error("metal: compute texture is not live");
    return 0;
  }
  ((MsgSendVoidObjectU0)g_msg_send)(
    compute,
    sel("setTexture:atIndex:"),
    texture->object,
    index
  );
  return 1;
}

int32_t mwg_mtl_compute_set_sampler(
  int64_t queue_handle,
  int64_t sampler_handle,
  NSUInteger index
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  MtlSampler *sampler = find_sampler(sampler_handle);
  if (!compute || !sampler || !sampler->live) {
    mtl_error("metal: compute sampler is not live");
    return 0;
  }
  ((MsgSendVoidObjectU0)g_msg_send)(
    compute,
    sel("setSamplerState:atIndex:"),
    sampler->object,
    index
  );
  return 1;
}

int32_t mwg_mtl_compute_set_bytes(
  int64_t queue_handle,
  const uint8_t *data,
  NSUInteger length,
  NSUInteger index
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  if (!compute || !data || length == 0) return 0;
  typedef void (*MsgSendSetBytes)(
    ObjectiveCObject,
    Selector,
    const void *,
    NSUInteger,
    NSUInteger
  );
  ((MsgSendSetBytes)g_msg_send)(
    compute,
    sel("setBytes:length:atIndex:"),
    data,
    length,
    index
  );
  return 1;
}

int32_t mwg_mtl_compute_dispatch_indirect(
  int64_t queue_handle,
  int64_t buffer_handle,
  NSUInteger offset,
  NSUInteger threads_x,
  NSUInteger threads_y,
  NSUInteger threads_z
) {
  ObjectiveCObject compute = ensure_compute(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!compute || !buffer) return 0;
  MTLSize threads = { threads_x, threads_y, threads_z };
  typedef void (*MsgSendDispatchIndirect)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    MTLSize
  );
  ((MsgSendDispatchIndirect)g_msg_send)(
    compute,
    sel("dispatchThreadgroupsWithIndirectBuffer:indirectBufferOffset:threadsPerThreadgroup:"),
    buffer,
    offset,
    threads
  );
  return 1;
}

int64_t mwg_mtl_render_pass_create(void) {
  if (!mtl_init()) return 0;
  ObjectiveCObject cls = g_object_class("MTLRenderPassDescriptor");
  if (!cls) {
    mtl_error("metal: MTLRenderPassDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject descriptor = ((MsgSendObject0)g_msg_send)(
    cls,
    sel("renderPassDescriptor")
  );
  if (!descriptor) {
    mtl_error("metal: failed to create a render pass descriptor");
    return 0;
  }
  msg0(descriptor, "retain");
  MtlRenderPass *pass = calloc(1, sizeof(MtlRenderPass));
  if (!pass) {
    mtl_error("metal: out of host memory for the render pass");
    return 0;
  }
  pass->descriptor = descriptor;
  pass->live = 1;
  pass->next = g_render_passes;
  g_render_passes = pass;
  return (int64_t)(intptr_t)pass;
}

void mwg_mtl_render_pass_destroy(int64_t handle) {
  MtlRenderPass *pass = find_render_pass(handle);
  if (!pass || !pass->live) return;
  if (pass->descriptor) {
    msg_void0(pass->descriptor, "release");
    pass->descriptor = NULL;
  }
  pass->live = 0;
}

int32_t mwg_mtl_render_pass_set_color(
  int64_t pass_handle,
  int32_t index,
  int64_t texture_handle,
  NSUInteger level,
  NSUInteger slice,
  int32_t load_action,
  int32_t store_action,
  double red,
  double green,
  double blue,
  double alpha,
  int64_t resolve_handle,
  NSUInteger resolve_level,
  NSUInteger resolve_slice
) {
  MtlRenderPass *pass = find_render_pass(pass_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!pass || !pass->live || !texture || !texture->live) {
    mtl_error("metal: invalid color attachment");
    return 0;
  }
  ObjectiveCObject attachments = msg0(pass->descriptor, "colorAttachments");
  ObjectiveCObject attachment = ((MsgSendSubscript)g_msg_send)(
    attachments,
    sel("objectAtIndexedSubscript:"),
    (NSUInteger)index
  );
  if (!attachment) {
    mtl_error("metal: failed to read a color attachment");
    return 0;
  }
  ((MsgSendVoid1)g_msg_send)(
    attachment,
    sel("setTexture:"),
    texture->object
  );
  ((MsgSendVoidU0)g_msg_send)(attachment, sel("setLevel:"), level);
  ((MsgSendVoidU0)g_msg_send)(attachment, sel("setSlice:"), slice);
  ((MsgSendVoidU0)g_msg_send)(
    attachment,
    sel("setLoadAction:"),
    (NSUInteger)load_action
  );
  MTLClearColor color = { red, green, blue, alpha };
  ((MsgSendSetClearColor)g_msg_send)(
    attachment,
    sel("setClearColor:"),
    color
  );
  if (resolve_handle != 0) {
    MtlTexture *resolve = find_texture(resolve_handle);
    if (!resolve || !resolve->live) {
      mtl_error("metal: invalid resolve target");
      return 0;
    }
    ((MsgSendVoid1)g_msg_send)(
      attachment,
      sel("setResolveTexture:"),
      resolve->object
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setResolveLevel:"),
      resolve_level
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setResolveSlice:"),
      resolve_slice
    );
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setStoreAction:"),
      store_action == 1 ? 3UL : 2UL
    );
  } else {
    ((MsgSendVoidU0)g_msg_send)(
      attachment,
      sel("setStoreAction:"),
      store_action == 1 ? 1UL : 0UL
    );
  }
  return 1;
}

int32_t mwg_mtl_render_pass_set_depth(
  int64_t pass_handle,
  int64_t texture_handle,
  NSUInteger level,
  NSUInteger slice,
  int32_t has_depth,
  int32_t has_stencil,
  int32_t depth_load,
  int32_t depth_store,
  double depth_clear,
  int32_t stencil_load,
  int32_t stencil_store,
  int32_t stencil_clear
) {
  MtlRenderPass *pass = find_render_pass(pass_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!pass || !pass->live || !texture || !texture->live) {
    mtl_error("metal: invalid depth-stencil attachment");
    return 0;
  }
  if (has_depth) {
    ObjectiveCObject depth = msg0(pass->descriptor, "depthAttachment");
    if (!depth) {
      ObjectiveCObject cls = g_object_class(
        "MTLRenderPassDepthAttachmentDescriptor"
      );
      depth = msg0(msg0(cls, "alloc"), "init");
      ((MsgSendVoid1)g_msg_send)(
        pass->descriptor,
        sel("setDepthAttachment:"),
        depth
      );
      msg_void0(depth, "release");
    }
    ((MsgSendVoid1)g_msg_send)(depth, sel("setTexture:"), texture->object);
    ((MsgSendVoidU0)g_msg_send)(depth, sel("setLevel:"), level);
    ((MsgSendVoidU0)g_msg_send)(depth, sel("setSlice:"), slice);
    ((MsgSendVoidU0)g_msg_send)(
      depth,
      sel("setLoadAction:"),
      (NSUInteger)depth_load
    );
    ((MsgSendVoidU0)g_msg_send)(
      depth,
      sel("setStoreAction:"),
      depth_store == 1 ? 1UL : 0UL
    );
    ((MsgSendVoidDouble)g_msg_send)(
      depth,
      sel("setClearDepth:"),
      depth_clear
    );
  }
  if (has_stencil) {
    ObjectiveCObject stencil = msg0(pass->descriptor, "stencilAttachment");
    if (!stencil) {
      ObjectiveCObject cls = g_object_class(
        "MTLRenderPassStencilAttachmentDescriptor"
      );
      stencil = msg0(msg0(cls, "alloc"), "init");
      ((MsgSendVoid1)g_msg_send)(
        pass->descriptor,
        sel("setStencilAttachment:"),
        stencil
      );
      msg_void0(stencil, "release");
    }
    ((MsgSendVoid1)g_msg_send)(stencil, sel("setTexture:"), texture->object);
    ((MsgSendVoidU0)g_msg_send)(stencil, sel("setLevel:"), level);
    ((MsgSendVoidU0)g_msg_send)(stencil, sel("setSlice:"), slice);
    ((MsgSendVoidU0)g_msg_send)(
      stencil,
      sel("setLoadAction:"),
      (NSUInteger)stencil_load
    );
    ((MsgSendVoidU0)g_msg_send)(
      stencil,
      sel("setStoreAction:"),
      stencil_store == 1 ? 1UL : 0UL
    );
    ((MsgSendVoidU0)g_msg_send)(
      stencil,
      sel("setClearStencil:"),
      (NSUInteger)(stencil_clear & 0xff)
    );
  }
  return 1;
}

static ObjectiveCObject ensure_render(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->render) {
    mtl_error("metal: no render pass is open");
    return NULL;
  }
  return queue->render;
}

int32_t mwg_mtl_render_begin(
  int64_t queue_handle,
  int64_t pass_handle,
  NSUInteger width,
  NSUInteger height
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlRenderPass *pass = find_render_pass(pass_handle);
  if (!queue || !queue->live || !queue->command_buffer || !pass || !pass->live) {
    mtl_error("metal: cannot begin a render pass without a command buffer");
    return 0;
  }
  end_encoders(queue);
  ObjectiveCObject encoder = msg1object(
    queue->command_buffer,
    "renderCommandEncoderWithDescriptor:",
    pass->descriptor
  );
  if (!encoder) {
    mtl_error("metal: failed to create a render command encoder");
    return 0;
  }
  queue->render = encoder;
  queue->render_pipeline = NULL;
  MTLViewport viewport = { 0.0, 0.0, (double)width, (double)height, 0.0, 1.0 };
  ((MsgSendVoidViewport)g_msg_send)(
    encoder,
    sel("setViewport:"),
    viewport
  );
  MTLScissorRect scissor = { 0, 0, width, height };
  ((MsgSendVoidScissor)g_msg_send)(
    encoder,
    sel("setScissorRect:"),
    scissor
  );
  mwg_mtl_render_pass_destroy(pass_handle);
  return 1;
}

int32_t mwg_mtl_render_end(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live) {
    mtl_error("metal: the command queue is not live");
    return 0;
  }
  end_render(queue);
  return 1;
}

int32_t mwg_mtl_render_set_pipeline(
  int64_t queue_handle,
  int64_t pipeline_handle
) {
  MtlQueue *queue = find_queue(queue_handle);
  ObjectiveCObject render = ensure_render(queue_handle);
  MtlRenderPipeline *pipeline = find_render_pipeline(pipeline_handle);
  if (!render || !pipeline || !pipeline->live) {
    mtl_error("metal: render pipeline is not live");
    return 0;
  }
  ((MsgSendVoid1)g_msg_send)(
    render,
    sel("setRenderPipelineState:"),
    pipeline->object
  );
  if (pipeline->depth_stencil) {
    ((MsgSendVoid1)g_msg_send)(
      render,
      sel("setDepthStencilState:"),
      pipeline->depth_stencil
    );
  }
  ((MsgSendVoidU0)g_msg_send)(
    render,
    sel("setCullMode:"),
    pipeline->cull_mode
  );
  ((MsgSendVoidU0)g_msg_send)(
    render,
    sel("setFrontFacingWinding:"),
    pipeline->front_face
  );
  ((MsgSendVoidU0)g_msg_send)(
    render,
    sel("setDepthClipMode:"),
    pipeline->unclipped_depth ? 1UL : 0UL
  );
  queue->render_pipeline = pipeline;
  return 1;
}

int32_t mwg_mtl_render_set_vertex_buffer(
  int64_t queue_handle,
  int64_t buffer_handle,
  NSUInteger offset,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!render || !buffer) return 0;
  ((MsgSendVoidBuffer)g_msg_send)(
    render,
    sel("setVertexBuffer:offset:atIndex:"),
    buffer,
    offset,
    index
  );
  return 1;
}

int32_t mwg_mtl_render_set_buffer(
  int64_t queue_handle,
  int32_t vertex_stage,
  int64_t buffer_handle,
  NSUInteger offset,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  ObjectiveCObject buffer = buffer_object(buffer_handle);
  if (!render || !buffer) return 0;
  ((MsgSendVoidBuffer)g_msg_send)(
    render,
    sel(
      vertex_stage
        ? "setVertexBuffer:offset:atIndex:"
        : "setFragmentBuffer:offset:atIndex:"
    ),
    buffer,
    offset,
    index
  );
  return 1;
}

int32_t mwg_mtl_render_set_bytes(
  int64_t queue_handle,
  int32_t vertex_stage,
  const uint8_t *data,
  NSUInteger length,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render || !data || length == 0) return 0;
  typedef void (*MsgSendSetBytes)(
    ObjectiveCObject,
    Selector,
    const void *,
    NSUInteger,
    NSUInteger
  );
  ((MsgSendSetBytes)g_msg_send)(
    render,
    sel(
      vertex_stage
        ? "setVertexBytes:length:atIndex:"
        : "setFragmentBytes:length:atIndex:"
    ),
    data,
    length,
    index
  );
  return 1;
}

int32_t mwg_mtl_render_set_texture(
  int64_t queue_handle,
  int32_t vertex_stage,
  int64_t texture_handle,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!render || !texture || !texture->live) {
    mtl_error("metal: render texture is not live");
    return 0;
  }
  ((MsgSendVoidObjectU0)g_msg_send)(
    render,
    sel(vertex_stage ? "setVertexTexture:atIndex:" : "setFragmentTexture:atIndex:"),
    texture->object,
    index
  );
  return 1;
}

int32_t mwg_mtl_render_set_sampler(
  int64_t queue_handle,
  int32_t vertex_stage,
  int64_t sampler_handle,
  NSUInteger index
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  MtlSampler *sampler = find_sampler(sampler_handle);
  if (!render || !sampler || !sampler->live) {
    mtl_error("metal: render sampler is not live");
    return 0;
  }
  ((MsgSendVoidObjectU0)g_msg_send)(
    render,
    sel(
      vertex_stage
        ? "setVertexSamplerState:atIndex:"
        : "setFragmentSamplerState:atIndex:"
    ),
    sampler->object,
    index
  );
  return 1;
}

int32_t mwg_mtl_render_set_viewport(
  int64_t queue_handle,
  double x,
  double y,
  double width,
  double height,
  double min_depth,
  double max_depth
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  MTLViewport viewport = { x, y, width, height, min_depth, max_depth };
  ((MsgSendVoidViewport)g_msg_send)(
    render,
    sel("setViewport:"),
    viewport
  );
  return 1;
}

int32_t mwg_mtl_render_set_scissor(
  int64_t queue_handle,
  NSUInteger x,
  NSUInteger y,
  NSUInteger width,
  NSUInteger height
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  MTLScissorRect scissor = { x, y, width, height };
  ((MsgSendVoidScissor)g_msg_send)(
    render,
    sel("setScissorRect:"),
    scissor
  );
  return 1;
}

int32_t mwg_mtl_render_set_blend_color(
  int64_t queue_handle,
  double red,
  double green,
  double blue,
  double alpha
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  ((MsgSendVoidBlendColor)g_msg_send)(
    render,
    sel("setBlendColorRed:green:blue:alpha:"),
    (float)red,
    (float)green,
    (float)blue,
    (float)alpha
  );
  return 1;
}

int32_t mwg_mtl_render_set_stencil_reference(
  int64_t queue_handle,
  int32_t reference
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  ((MsgSendVoidU0)g_msg_send)(
    render,
    sel("setStencilReferenceValue:"),
    (NSUInteger)(reference & 0xff)
  );
  return 1;
}

int32_t mwg_mtl_render_set_depth_bias(
  int64_t queue_handle,
  double constant,
  double slope_scale,
  double clamp
) {
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render) return 0;
  ((MsgSendVoidDepthBias)g_msg_send)(
    render,
    sel("setDepthBias:slopeScale:clamp:"),
    (float)constant,
    (float)slope_scale,
    (float)clamp
  );
  return 1;
}

int32_t mwg_mtl_render_draw(
  int64_t queue_handle,
  NSUInteger vertex_count,
  NSUInteger instance_count,
  NSUInteger first_vertex,
  NSUInteger first_instance
) {
  MtlQueue *queue = find_queue(queue_handle);
  ObjectiveCObject render = ensure_render(queue_handle);
  if (!render || !queue || !queue->render_pipeline) {
    mtl_error("metal: draw without a render pipeline");
    return 0;
  }
  ((MsgSendVoidDraw)g_msg_send)(
    render,
    sel("drawPrimitives:vertexStart:vertexCount:instanceCount:baseInstance:"),
    queue->render_pipeline->primitive_type,
    first_vertex,
    vertex_count,
    instance_count,
    first_instance
  );
  return 1;
}

int32_t mwg_mtl_render_draw_indexed(
  int64_t queue_handle,
  NSUInteger index_count,
  NSUInteger instance_count,
  NSUInteger first_index,
  int32_t base_vertex,
  NSUInteger first_instance,
  int64_t index_buffer_handle,
  int32_t index_type,
  NSUInteger index_buffer_offset
) {
  MtlQueue *queue = find_queue(queue_handle);
  ObjectiveCObject render = ensure_render(queue_handle);
  ObjectiveCObject index_buffer = buffer_object(index_buffer_handle);
  if (!render || !queue || !queue->render_pipeline || !index_buffer) {
    mtl_error("metal: indexed draw without a pipeline or index buffer");
    return 0;
  }
  NSUInteger index_size = index_type == 1 ? 4UL : 2UL;
  NSUInteger offset = index_buffer_offset + first_index * index_size;
  ((MsgSendVoidDrawIndexed)g_msg_send)(
    render,
    sel("drawIndexedPrimitives:indexCount:indexType:indexBuffer:indexBufferOffset:instanceCount:baseVertex:baseInstance:"),
    queue->render_pipeline->primitive_type,
    index_count,
    (NSUInteger)index_type,
    index_buffer,
    offset,
    instance_count,
    (NSInteger)base_vertex,
    first_instance
  );
  return 1;
}

int32_t mwg_mtl_render_draw_indirect(
  int64_t queue_handle,
  int64_t indirect_buffer_handle,
  NSUInteger offset
) {
  MtlQueue *queue = find_queue(queue_handle);
  ObjectiveCObject render = ensure_render(queue_handle);
  ObjectiveCObject indirect = buffer_object(indirect_buffer_handle);
  if (!render || !queue || !queue->render_pipeline || !indirect) {
    mtl_error("metal: indirect draw without a pipeline or buffer");
    return 0;
  }
  ((MsgSendVoidDrawIndirect)g_msg_send)(
    render,
    sel("drawPrimitives:indirectBuffer:indirectBufferOffset:"),
    queue->render_pipeline->primitive_type,
    indirect,
    offset
  );
  return 1;
}

int32_t mwg_mtl_render_draw_indexed_indirect(
  int64_t queue_handle,
  int64_t index_buffer_handle,
  NSUInteger index_buffer_offset,
  int32_t index_type,
  int64_t indirect_buffer_handle,
  NSUInteger indirect_offset
) {
  MtlQueue *queue = find_queue(queue_handle);
  ObjectiveCObject render = ensure_render(queue_handle);
  ObjectiveCObject index_buffer = buffer_object(index_buffer_handle);
  ObjectiveCObject indirect = buffer_object(indirect_buffer_handle);
  if (
    !render || !queue || !queue->render_pipeline || !index_buffer || !indirect
  ) {
    mtl_error("metal: indexed indirect draw without a pipeline or buffer");
    return 0;
  }
  ((MsgSendVoidDrawIndexedIndirect)g_msg_send)(
    render,
    sel("drawIndexedPrimitives:indexType:indexBuffer:indexBufferOffset:indirectBuffer:indirectBufferOffset:"),
    queue->render_pipeline->primitive_type,
    (NSUInteger)index_type,
    index_buffer,
    index_buffer_offset,
    indirect,
    indirect_offset
  );
  return 1;
}

int32_t mwg_mtl_clear_texture_render(
  int64_t queue_handle,
  int64_t texture_handle,
  double red,
  double green,
  double blue,
  double alpha,
  NSUInteger mip,
  NSUInteger slice
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!queue || !queue->command_buffer || !texture || !texture->live) {
    mtl_error("metal: no command buffer or texture for a render clear");
    return 0;
  }
  end_encoders(queue);
  ObjectiveCObject descriptor_class = g_object_class("MTLRenderPassDescriptor");
  if (!descriptor_class) {
    mtl_error("metal: MTLRenderPassDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject descriptor = ((ObjectiveCObject (*)(ObjectiveCObject, Selector))
      g_msg_send)(descriptor_class, sel("renderPassDescriptor"));
  if (!descriptor) {
    mtl_error("metal: failed to create a render pass descriptor");
    return 0;
  }
  ObjectiveCObject attachments = msg0(descriptor, "colorAttachments");
  if (!attachments) {
    mtl_error("metal: the render pass has no color attachments");
    return 0;
  }
  typedef ObjectiveCObject (*MsgSendSubscript)(
    ObjectiveCObject,
    Selector,
    NSUInteger
  );
  ObjectiveCObject attachment = ((MsgSendSubscript)g_msg_send)(
    attachments,
    sel("objectAtIndexedSubscript:"),
    0UL
  );
  if (!attachment) {
    mtl_error("metal: failed to read color attachment zero");
    return 0;
  }
  ((MsgSendSetObject1)g_msg_send)(
    attachment,
    sel("setTexture:"),
    texture->object
  );
  ((MsgSendSetU1)g_msg_send)(attachment, sel("setLevel:"), mip);
  ((MsgSendSetU1)g_msg_send)(attachment, sel("setSlice:"), slice);
  ((MsgSendSetU1)g_msg_send)(attachment, sel("setLoadAction:"), 2UL);
  ((MsgSendSetU1)g_msg_send)(attachment, sel("setStoreAction:"), 1UL);
  MTLClearColor color = { red, green, blue, alpha };
  ((MsgSendSetClearColor)g_msg_send)(
    attachment,
    sel("setClearColor:"),
    color
  );
  ObjectiveCObject encoder = msg1object(
    queue->command_buffer,
    "renderCommandEncoderWithDescriptor:",
    descriptor
  );
  if (!encoder) {
    mtl_error("metal: failed to create a render command encoder");
    return 0;
  }
  msg_void0(encoder, "endEncoding");
  return 1;
}
static void queue_residency_add(MtlQueue *queue, ObjectiveCObject obj) {
  if (!queue || !queue->residency_set || !obj) return;
  ((MsgSendVoid1)g_msg_send)(queue->residency_set, sel("addAllocation:"), obj);
  queue->residency_dirty = 1;
}

static void queue_residency_commit(MtlQueue *queue) {
  if (!queue || !queue->residency_set || !queue->residency_dirty) return;
  msg_void0(queue->residency_set, "commit");
  queue->residency_dirty = 0;
}

static void reap_deferred(MtlQueue *queue) {
  MtlDeferred *retired_head = NULL;
  MtlDeferred *retired_tail = NULL;
  while (
    queue->deferred_head &&
    queue->deferred_head->retire_seq <= queue->completed_seq
  ) {
    MtlDeferred *node = queue->deferred_head;
    queue->deferred_head = node->next;
    if (!queue->deferred_head) queue->deferred_tail = NULL;
    node->next = NULL;
    if (retired_tail) {
      retired_tail->next = node;
      retired_tail = node;
    } else {
      retired_head = node;
      retired_tail = node;
    }
  }
  if (!retired_head) return;
  int removed = 0;
  if (queue->residency_set) {
    for (MtlDeferred *n = retired_head; n; n = n->next) {
      if (n->in_residency && n->object) {
        ((MsgSendVoid1)g_msg_send)(
          queue->residency_set,
          sel("removeAllocation:"),
          n->object
        );
        removed = 1;
      }
    }
    if (removed) {
      msg_void0(queue->residency_set, "commit");
      queue->residency_dirty = 0;
    }
  }
  while (retired_head) {
    MtlDeferred *n = retired_head;
    retired_head = n->next;
    if (n->object) msg_void0(n->object, "release");
    free(n);
  }
}

static void reap_completed(MtlQueue *queue, int wait_for_one) {
  if (!queue) return;
  uint64_t signaled = 0;
  if (queue->shared_event) {
    signaled = ((MsgSendU64_0)g_msg_send)(
      queue->shared_event,
      sel("signaledValue")
    );
  }
  while (queue->pending_head) {
    MtlPending *pending = queue->pending_head;
    ObjectiveCObject buffer = pending->command_buffer;
    NSUInteger status = ((MsgSendUU1)g_msg_send)(buffer, sel("status"));
    if (status < 4) {
      if (wait_for_one || (queue->shared_event && signaled >= pending->seq)) {
        msg_void0(buffer, "waitUntilCompleted");
        status = ((MsgSendUU1)g_msg_send)(buffer, sel("status"));
        wait_for_one = 0;
      } else {
        break;
      }
    }
    queue->pending_head = pending->next;
    if (!queue->pending_head) queue->pending_tail = NULL;
    if (queue->pending_count > 0) queue->pending_count -= 1;
    if (status == 5 && !queue->has_error) {
      queue->has_error = 1;
      ObjectiveCObject err = msg0(buffer, "error");
      char *desc = copy_error_description(err);
      if (desc) {
        snprintf(
          queue->last_error,
          sizeof(queue->last_error),
          "metal: command buffer failed: %s",
          desc
        );
        free(desc);
      } else {
        snprintf(
          queue->last_error,
          sizeof(queue->last_error),
          "metal: command buffer execution failed"
        );
      }
    }
    if (pending->seq > queue->completed_seq) {
      queue->completed_seq = pending->seq;
    }
    msg_void0(buffer, "release");
    free(pending);
  }
  reap_deferred(queue);
  if (!queue->pending_head) {
    release_retained(queue);
    release_temp_buffers(queue);
  }
}

static void queue_track_pending(MtlQueue *queue, ObjectiveCObject buffer) {
  queue_residency_commit(queue);
  queue->submit_seq += 1;
  uint64_t seq = queue->submit_seq;
  if (queue->shared_event) {
    ((MsgSendSignalEvent)g_msg_send)(
      buffer,
      sel("encodeSignalEvent:value:"),
      queue->shared_event,
      seq
    );
  }
  msg_void0(buffer, "commit");
  MtlPending *pending = calloc(1, sizeof(MtlPending));
  if (!pending) {
    msg_void0(buffer, "waitUntilCompleted");
    if (seq > queue->completed_seq) queue->completed_seq = seq;
    msg_void0(buffer, "release");
    reap_deferred(queue);
    return;
  }
  pending->command_buffer = buffer;
  pending->seq = seq;
  if (queue->pending_tail) {
    queue->pending_tail->next = pending;
    queue->pending_tail = pending;
  } else {
    queue->pending_head = pending;
    queue->pending_tail = pending;
  }
  queue->pending_count += 1;
  reap_completed(queue, 0);
  if (queue->pending_count >= 64) {
    reap_completed(queue, 1);
  }
}

int32_t mwg_mtl_command_end(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->command_buffer) {
    mtl_error("metal: no command buffer is open");
    return 0;
  }
  end_encoders(queue);
  ObjectiveCObject buffer = queue->command_buffer;
  queue->command_buffer = NULL;
  queue_track_pending(queue, buffer);
  if (queue->pool) {
    g_pool_pop(queue->pool);
    queue->pool = NULL;
  }
  return 1;
}

int32_t mwg_mtl_command_abort(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue) return 0;
  end_encoders(queue);
  if (queue->command_buffer) {
    msg_void0(queue->command_buffer, "release");
    queue->command_buffer = NULL;
  }
  if (queue->pool) {
    g_pool_pop(queue->pool);
    queue->pool = NULL;
  }
  return 1;
}

int32_t mwg_mtl_queue_wait(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->live) {
    mtl_error("metal: the command queue is not live");
    return 0;
  }
  if (queue->command_buffer) {
    if (!mwg_mtl_command_end(queue_handle)) return 0;
  }
  if (queue->shared_event && queue->pending_head) {
    uint64_t target = queue->pending_tail->seq;
    ((MsgSendWaitEvent)g_msg_send)(
      queue->shared_event,
      sel("waitUntilSignaledValue:timeoutMS:"),
      target,
      UINT64_MAX
    );
    reap_completed(queue, 0);
  } else {
    while (queue->pending_head) {
      reap_completed(queue, 1);
    }
  }
  if (queue->submit_seq > queue->completed_seq) {
    queue->completed_seq = queue->submit_seq;
  }
  reap_deferred(queue);
  release_retained(queue);
  release_temp_buffers(queue);
  if (queue->has_error) {
    mtl_error(queue->last_error);
    queue->has_error = 0;
    queue->last_error[0] = '\0';
    return 0;
  }
  return 1;
}

int64_t mwg_mtl_texture_create(
  int64_t device_handle,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  NSUInteger mip_count,
  NSUInteger sample_count,
  NSUInteger pixel_format,
  NSUInteger texture_type,
  NSUInteger usage,
  NSUInteger storage_mode
) {
  if (!device_handle || !mtl_init()) return 0;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ObjectiveCObject descriptor_class = g_object_class("MTLTextureDescriptor");
  if (!descriptor_class) {
    mtl_error("metal: MTLTextureDescriptor is unavailable");
    return 0;
  }
  ObjectiveCObject descriptor = msg0(descriptor_class, "alloc");
  if (!descriptor) {
    mtl_error("metal: failed to allocate a texture descriptor");
    return 0;
  }
  descriptor = msg0(descriptor, "init");
  if (!descriptor) {
    mtl_error("metal: failed to initialize a texture descriptor");
    return 0;
  }
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setTextureType:"), texture_type);
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setPixelFormat:"), pixel_format);
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setWidth:"), width);
  ((MsgSendSetU1)g_msg_send)(
    descriptor,
    sel("setHeight:"),
    texture_type == 0 ? 1UL : height
  );
  if (texture_type == 3) {
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), 1UL);
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setArrayLength:"), depth);
  } else if (texture_type == 5) {
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), 1UL);
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setArrayLength:"), 1UL);
  } else if (texture_type == 6) {
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), 1UL);
    ((MsgSendSetU1)g_msg_send)(
      descriptor,
      sel("setArrayLength:"),
      depth >= 6 ? depth / 6 : 1UL
    );
  } else if (texture_type == 7) {
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), depth);
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setArrayLength:"), 1UL);
  } else {
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), 1UL);
    ((MsgSendSetU1)g_msg_send)(descriptor, sel("setArrayLength:"), 1UL);
  }
  ((MsgSendSetU1)g_msg_send)(
    descriptor,
    sel("setMipmapLevelCount:"),
    mip_count
  );
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setSampleCount:"), sample_count);
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setUsage:"), usage);
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setStorageMode:"), storage_mode);
  ObjectiveCObject object = ((MsgSendSetObject)g_msg_send)(
    device,
    sel("newTextureWithDescriptor:"),
    descriptor
  );
  msg_void0(descriptor, "release");
  if (!object) {
    mtl_error("metal: failed to create a texture");
    return 0;
  }
  MtlTexture *record = calloc(1, sizeof(MtlTexture));
  if (!record) {
    msg_void0(object, "release");
    mtl_error("metal: out of host memory for the texture record");
    return 0;
  }
  record->object = object;
  record->width = width;
  record->height = height;
  record->depth = depth;
  record->live = 1;
  record->next = g_textures;
  g_textures = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_texture_destroy(int64_t handle) {
  MtlTexture *record = find_texture(handle);
  if (!record || !record->live) return;
  msg_void0(record->object, "release");
  record->live = 0;
}

int64_t mwg_mtl_texture_view_create_swizzle(
  int64_t texture_handle,
  NSUInteger pixel_format,
  NSUInteger texture_type,
  NSUInteger base_mip,
  NSUInteger mip_count,
  NSUInteger base_slice,
  NSUInteger slice_count,
  int32_t swizzle_r,
  int32_t swizzle_g,
  int32_t swizzle_b,
  int32_t swizzle_a
) {
  MtlTexture *record = find_texture(texture_handle);
  if (!record || !record->live) {
    mtl_error("metal: cannot view a stale texture");
    return 0;
  }
  typedef struct {
    NSUInteger location;
    NSUInteger length;
  } MTRange;
  MTRange levels = { base_mip, mip_count };
  MTRange slices = { base_slice, slice_count };
  ObjectiveCObject view = NULL;
  int identity = (swizzle_r == 2 && swizzle_g == 3 && swizzle_b == 4 &&
                  swizzle_a == 5);
  if (identity) {
    typedef ObjectiveCObject (*MsgSendView)(
      ObjectiveCObject,
      Selector,
      NSUInteger,
      NSUInteger,
      MTRange,
      MTRange
    );
    view = ((MsgSendView)g_msg_send)(
      record->object,
      sel("newTextureViewWithPixelFormat:textureType:levels:slices:"),
      pixel_format,
      texture_type,
      levels,
      slices
    );
  } else {
    typedef struct {
      uint8_t red;
      uint8_t green;
      uint8_t blue;
      uint8_t alpha;
    } MtlSwizzleChannels;
    MtlSwizzleChannels sw = {
      (uint8_t)swizzle_r,
      (uint8_t)swizzle_g,
      (uint8_t)swizzle_b,
      (uint8_t)swizzle_a
    };
    typedef ObjectiveCObject (*MsgSendViewSwizzle)(
      ObjectiveCObject,
      Selector,
      NSUInteger,
      NSUInteger,
      MTRange,
      MTRange,
      MtlSwizzleChannels
    );
    view = ((MsgSendViewSwizzle)g_msg_send)(
      record->object,
      sel("newTextureViewWithPixelFormat:textureType:levels:slices:swizzle:"),
      pixel_format,
      texture_type,
      levels,
      slices,
      sw
    );
  }
  if (!view) {
    mtl_error("metal: failed to create a texture view");
    return 0;
  }
  MtlTexture *view_record = calloc(1, sizeof(MtlTexture));
  if (!view_record) {
    msg_void0(view, "release");
    mtl_error("metal: out of host memory for the view record");
    return 0;
  }
  view_record->object = view;
  view_record->width = record->width;
  view_record->height = record->height;
  view_record->depth = record->depth;
  view_record->live = 1;
  view_record->next = g_textures;
  g_textures = view_record;
  return (int64_t)(intptr_t)view_record;
}

int64_t mwg_mtl_texture_view_create(
  int64_t texture_handle,
  NSUInteger pixel_format,
  NSUInteger texture_type,
  NSUInteger base_mip,
  NSUInteger mip_count,
  NSUInteger base_slice,
  NSUInteger slice_count
) {
  return mwg_mtl_texture_view_create_swizzle(
    texture_handle,
    pixel_format,
    texture_type,
    base_mip,
    mip_count,
    base_slice,
    slice_count,
    2,
    3,
    4,
    5
  );
}

int32_t mwg_mtl_texture_write(
  int64_t handle,
  NSUInteger mip,
  NSUInteger slice,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  uint8_t *source,
  NSUInteger row_bytes,
  NSUInteger image_bytes
) {
  MtlTexture *record = find_texture(handle);
  if (!record || !record->live || !source) {
    mtl_error("metal: write to a stale texture");
    return 0;
  }
  typedef void (*MsgSendReplace)(
    ObjectiveCObject,
    Selector,
    MTLRegion,
    NSUInteger,
    NSUInteger,
    const void *,
    NSUInteger,
    NSUInteger
  );
  MTLRegion region = {
    { origin_x, origin_y, origin_z },
    { width, height, depth }
  };
  ((MsgSendReplace)g_msg_send)(
    record->object,
    sel("replaceRegion:mipmapLevel:slice:withBytes:bytesPerRow:bytesPerImage:"),
    region,
    mip,
    slice,
    source,
    row_bytes,
    image_bytes
  );
  return 1;
}

int32_t mwg_mtl_texture_read(
  int64_t handle,
  NSUInteger mip,
  NSUInteger slice,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  uint8_t *destination,
  NSUInteger row_bytes,
  NSUInteger image_bytes
) {
  MtlTexture *record = find_texture(handle);
  if (!record || !record->live || !destination) {
    mtl_error("metal: read from a stale texture");
    return 0;
  }
  typedef void (*MsgSendGetBytes)(
    ObjectiveCObject,
    Selector,
    void *,
    NSUInteger,
    NSUInteger,
    MTLRegion,
    NSUInteger,
    NSUInteger
  );
  MTLRegion region = {
    { origin_x, origin_y, origin_z },
    { width, height, depth }
  };
  ((MsgSendGetBytes)g_msg_send)(
    record->object,
    sel("getBytes:bytesPerRow:bytesPerImage:fromRegion:mipmapLevel:slice:"),
    destination,
    row_bytes,
    image_bytes,
    region,
    mip,
    slice
  );
  return 1;
}

static ObjectiveCObject queue_acquire_staging(
  MtlQueue *queue,
  NSUInteger total,
  int *out_temporary
) {
  *out_temporary = 0;
  if (queue->staging_buffer && queue->staging_capacity >= total) {
    queue->staging_reuses += 1;
    return queue->staging_buffer;
  }
  if (total <= 16UL * 1024UL * 1024UL) {
    NSUInteger cap = 65536UL;
    while (cap < total && cap < 16UL * 1024UL * 1024UL) {
      cap <<= 1;
    }
    if (cap < total) cap = total;
    ObjectiveCObject buf = ((MsgSendObject2U)g_msg_send)(
      queue->device,
      sel("newBufferWithLength:options:"),
      cap,
      0UL
    );
    if (buf) {
      if (queue->staging_buffer) {
        if (queue->staging_in_residency && queue->residency_set) {
          ((MsgSendVoid1)g_msg_send)(
            queue->residency_set,
            sel("removeAllocation:"),
            queue->staging_buffer
          );
          msg_void0(queue->residency_set, "commit");
          queue->residency_dirty = 0;
        }
        msg_void0(queue->staging_buffer, "release");
        queue->staging_buffer = NULL;
        queue->staging_capacity = 0;
        queue->staging_in_residency = 0;
      }
      queue->staging_buffer = buf;
      queue->staging_capacity = cap;
      if (queue->residency_set) {
        queue_residency_add(queue, buf);
        queue_residency_commit(queue);
        queue->staging_in_residency = 1;
      }
      return buf;
    }
  }
  *out_temporary = 1;
  return ((MsgSendObject2U)g_msg_send)(
    queue->device,
    sel("newBufferWithLength:options:"),
    total,
    0UL
  );
}

int32_t mwg_mtl_texture_read_blit(
  int64_t queue_handle,
  int64_t texture_handle,
  NSUInteger mip,
  NSUInteger slice,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  uint8_t *destination,
  NSUInteger row_bytes,
  NSUInteger image_bytes
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!queue || !queue->live || !texture || !texture->live || !destination) {
    mtl_error("metal: blit read from a stale texture or queue");
    return 0;
  }
  NSUInteger aligned_row = (row_bytes + 255UL) & ~255UL;
  if (aligned_row == 0) aligned_row = 256UL;
  NSUInteger aligned_image = aligned_row * height;
  NSUInteger total = aligned_image * depth;
  int temporary = 0;
  ObjectiveCObject staging = queue_acquire_staging(queue, total, &temporary);
  if (!staging) {
    mtl_error("metal: failed to allocate a readback staging buffer");
    return 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject cmd = msg0(queue->queue, "commandBuffer");
  if (!cmd) {
    g_pool_pop(pool);
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: failed to create a readback command buffer");
    return 0;
  }
  ObjectiveCObject blit = msg0(cmd, "blitCommandEncoder");
  if (!blit) {
    g_pool_pop(pool);
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: failed to create a readback blit encoder");
    return 0;
  }
  MTLOrigin origin = { origin_x, origin_y, origin_z };
  MTLSize size = { width, height, depth };
  typedef void (*MsgSendCopyFromTexture)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin,
    MTLSize,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    NSUInteger
  );
  ((MsgSendCopyFromTexture)g_msg_send)(
    blit,
    sel("copyFromTexture:sourceSlice:sourceLevel:sourceOrigin:sourceSize:toBuffer:destinationOffset:destinationBytesPerRow:destinationBytesPerImage:"),
    texture->object,
    slice,
    mip,
    origin,
    size,
    staging,
    0UL,
    aligned_row,
    aligned_image
  );
  msg_void0(blit, "endEncoding");
  msg_void0(cmd, "commit");
  msg_void0(cmd, "waitUntilCompleted");
  NSUInteger status = ((MsgSendUU1)g_msg_send)(cmd, sel("status"));
  g_pool_pop(pool);
  if (status == 5) {
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: readback blit execution failed");
    return 0;
  }
  const uint8_t *src = (const uint8_t *)((MsgSendPointer0)g_msg_send)(
    staging,
    sel("contents")
  );
  if (!src) {
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: readback staging buffer has no contents");
    return 0;
  }
  for (NSUInteger z = 0; z < depth; z++) {
    for (NSUInteger y = 0; y < height; y++) {
      memcpy(
        destination + z * image_bytes + y * row_bytes,
        src + z * aligned_image + y * aligned_row,
        row_bytes
      );
    }
  }
  if (temporary) msg_void0(staging, "release");
  reap_completed(queue, 0);
  return 1;
}

int32_t mwg_mtl_texture_write_blit(
  int64_t queue_handle,
  int64_t texture_handle,
  NSUInteger mip,
  NSUInteger slice,
  NSUInteger origin_x,
  NSUInteger origin_y,
  NSUInteger origin_z,
  NSUInteger width,
  NSUInteger height,
  NSUInteger depth,
  const uint8_t *source,
  NSUInteger row_bytes,
  NSUInteger image_bytes
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlTexture *texture = find_texture(texture_handle);
  if (!queue || !queue->live || !texture || !texture->live || !source) {
    mtl_error("metal: blit write to a stale texture or queue");
    return 0;
  }
  NSUInteger aligned_row = (row_bytes + 255UL) & ~255UL;
  if (aligned_row == 0) aligned_row = 256UL;
  NSUInteger aligned_image = aligned_row * height;
  NSUInteger total = aligned_image * depth;
  int temporary = 0;
  ObjectiveCObject staging = queue_acquire_staging(queue, total, &temporary);
  if (!staging) {
    mtl_error("metal: failed to allocate an upload staging buffer");
    return 0;
  }
  uint8_t *dst = (uint8_t *)((MsgSendPointer0)g_msg_send)(
    staging,
    sel("contents")
  );
  if (!dst) {
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: upload staging buffer has no contents");
    return 0;
  }
  memset(dst, 0, total);
  for (NSUInteger z = 0; z < depth; z++) {
    for (NSUInteger y = 0; y < height; y++) {
      memcpy(
        dst + z * aligned_image + y * aligned_row,
        source + z * image_bytes + y * row_bytes,
        row_bytes
      );
    }
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject cmd = msg0(queue->queue, "commandBuffer");
  if (!cmd) {
    g_pool_pop(pool);
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: failed to create an upload command buffer");
    return 0;
  }
  ObjectiveCObject blit = msg0(cmd, "blitCommandEncoder");
  if (!blit) {
    g_pool_pop(pool);
    if (temporary) msg_void0(staging, "release");
    mtl_error("metal: failed to create an upload blit encoder");
    return 0;
  }
  MTLSize size = { width, height, depth };
  MTLOrigin origin = { origin_x, origin_y, origin_z };
  typedef void (*MsgSendCopyToTexture)(
    ObjectiveCObject,
    Selector,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    NSUInteger,
    MTLSize,
    ObjectiveCObject,
    NSUInteger,
    NSUInteger,
    MTLOrigin
  );
  ((MsgSendCopyToTexture)g_msg_send)(
    blit,
    sel("copyFromBuffer:sourceOffset:sourceBytesPerRow:sourceBytesPerImage:sourceSize:toTexture:destinationSlice:destinationLevel:destinationOrigin:"),
    staging,
    0UL,
    aligned_row,
    aligned_image,
    size,
    texture->object,
    slice,
    mip,
    origin
  );
  msg_void0(blit, "endEncoding");
  msg_void0(cmd, "commit");
  msg_void0(cmd, "waitUntilCompleted");
  NSUInteger status = ((MsgSendUU1)g_msg_send)(cmd, sel("status"));
  g_pool_pop(pool);
  if (temporary) msg_void0(staging, "release");
  if (status == 5) {
    mtl_error("metal: upload blit execution failed");
    return 0;
  }
  reap_completed(queue, 0);
  return 1;
}

/* ---------------- Surface / CAMetalLayer host ---------------- */

typedef struct {
  double x;
  double y;
} MtlCGPoint;

typedef struct {
  double width;
  double height;
} MtlCGSize;

typedef struct {
  MtlCGPoint origin;
  MtlCGSize size;
} MtlCGRect;

typedef struct MtlDrawable {
  ObjectiveCObject object;
  struct MtlDrawable *next;
  int live;
} MtlDrawable;

typedef struct MtlSurface {
  ObjectiveCObject device;
  ObjectiveCObject layer;
  ObjectiveCObject window;
  ObjectiveCObject view;
  int owns_layer;
  int owns_window;
  int live;
  double scale;
  int32_t logical_width;
  int32_t logical_height;
  struct MtlSurface *next;
} MtlSurface;

static MtlSurface *g_surfaces = NULL;
static MtlDrawable *g_drawables = NULL;

static MtlSurface *find_surface(int64_t handle) {
  for (MtlSurface *s = g_surfaces; s; s = s->next) {
    if ((int64_t)(intptr_t)s == handle) return s;
  }
  return NULL;
}

static MtlDrawable *find_drawable(int64_t handle) {
  for (MtlDrawable *d = g_drawables; d; d = d->next) {
    if ((int64_t)(intptr_t)d == handle) return d;
  }
  return NULL;
}

static void surface_apply_geometry(
  MtlSurface *surface,
  int32_t width,
  int32_t height,
  double scale
) {
  if (!surface || !surface->layer) return;
  if (scale <= 0.0) scale = 1.0;
  surface->logical_width = width;
  surface->logical_height = height;
  surface->scale = scale;
  double pw = (double)width * scale;
  double ph = (double)height * scale;
  if (pw < 0.0) pw = 0.0;
  if (ph < 0.0) ph = 0.0;
  ((MsgSendVoidDouble)g_msg_send)(surface->layer, sel("setContentsScale:"), scale);
  typedef void (*MsgSendSetSizeCG)(ObjectiveCObject, Selector, MtlCGSize);
  MtlCGSize drawable_size = { pw, ph };
  ((MsgSendSetSizeCG)g_msg_send)(
    surface->layer,
    sel("setDrawableSize:"),
    drawable_size
  );
  typedef void (*MsgSendSetRect)(ObjectiveCObject, Selector, MtlCGRect);
  MtlCGRect frame = { { 0.0, 0.0 }, { (double)width, (double)height } };
  ((MsgSendSetRect)g_msg_send)(surface->layer, sel("setFrame:"), frame);
}

int64_t mwg_mtl_surface_create_layer(
  int64_t device_handle,
  int32_t width,
  int32_t height,
  double scale,
  int32_t max_drawables
) {
  if (!device_handle || !mtl_init_surface_frameworks()) return 0;
  ObjectiveCObject cls = g_object_class("CAMetalLayer");
  if (!cls) {
    mtl_error("metal: CAMetalLayer class is unavailable");
    return 0;
  }
  ObjectiveCObject layer = msg0(msg0(cls, "alloc"), "init");
  if (!layer) {
    mtl_error("metal: failed to allocate CAMetalLayer");
    return 0;
  }
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ((MsgSendVoid1)g_msg_send)(layer, sel("setDevice:"), device);
  NSUInteger count = (max_drawables == 2) ? 2UL : 3UL;
  ((MsgSendVoidU0)g_msg_send)(layer, sel("setMaximumDrawableCount:"), count);
  ((MsgSendVoidBool)g_msg_send)(layer, sel("setAllowsNextDrawableTimeout:"), 1);
  ((MsgSendVoidBool)g_msg_send)(layer, sel("setPresentsWithTransaction:"), 0);

  MtlSurface *surface = calloc(1, sizeof(MtlSurface));
  if (!surface) {
    msg_void0(layer, "release");
    mtl_error("metal: out of host memory for surface");
    return 0;
  }
  surface->device = device;
  surface->layer = layer;
  surface->owns_layer = 1;
  surface->live = 1;
  surface_apply_geometry(surface, width, height, scale);
  surface->next = g_surfaces;
  g_surfaces = surface;
  return (int64_t)(intptr_t)surface;
}

int64_t mwg_mtl_surface_adopt_layer(
  int64_t device_handle,
  int64_t layer_handle,
  int32_t width,
  int32_t height,
  double scale,
  int32_t max_drawables
) {
  if (!device_handle || !layer_handle || !mtl_init_surface_frameworks()) {
    mtl_error("metal: invalid device or CAMetalLayer handle");
    return 0;
  }
  ObjectiveCObject layer = (ObjectiveCObject)(intptr_t)layer_handle;
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  msg0(layer, "retain");
  ((MsgSendVoid1)g_msg_send)(layer, sel("setDevice:"), device);
  NSUInteger count = (max_drawables == 2) ? 2UL : 3UL;
  ((MsgSendVoidU0)g_msg_send)(layer, sel("setMaximumDrawableCount:"), count);
  ((MsgSendVoidBool)g_msg_send)(layer, sel("setAllowsNextDrawableTimeout:"), 1);

  MtlSurface *surface = calloc(1, sizeof(MtlSurface));
  if (!surface) {
    msg_void0(layer, "release");
    mtl_error("metal: out of host memory for adopted surface");
    return 0;
  }
  surface->device = device;
  surface->layer = layer;
  surface->owns_layer = 0;
  surface->live = 1;
  surface_apply_geometry(surface, width, height, scale);
  surface->next = g_surfaces;
  g_surfaces = surface;
  return (int64_t)(intptr_t)surface;
}

int64_t mwg_mtl_surface_create_window(
  int64_t device_handle,
  int32_t width,
  int32_t height,
  const uint8_t *title,
  NSUInteger title_length,
  int32_t max_drawables
) {
  if (!device_handle || !mtl_init_surface_frameworks()) return 0;
  if (width <= 0 || height <= 0) {
    mtl_error("metal: window surface dimensions must be positive");
    return 0;
  }
#if TARGET_OS_IPHONE
  if (!g_appkit) {
    g_appkit = dlopen(
      "/System/Library/Frameworks/UIKit.framework/UIKit",
      RTLD_LAZY | RTLD_LOCAL
    );
  }
  if (!g_appkit) {
    mtl_error("metal: UIKit.framework is not available");
    return 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject screen_cls = g_object_class("UIScreen");
  double scale = 1.0;
  if (screen_cls) {
    ObjectiveCObject screen = msg0(screen_cls, "mainScreen");
    if (screen) {
      typedef double (*MsgSendDouble0)(ObjectiveCObject, Selector);
      scale = ((MsgSendDouble0)g_msg_send_fpret)(screen, sel("nativeScale"));
      if (scale <= 0.0) scale = 1.0;
    }
  }
  int64_t layer_surface = mwg_mtl_surface_create_layer(
    device_handle,
    width,
    height,
    scale,
    max_drawables
  );
  g_pool_pop(pool);
  (void)title;
  (void)title_length;
  return layer_surface;
#else
  if (!g_appkit) {
    g_appkit = dlopen(
      "/System/Library/Frameworks/AppKit.framework/AppKit",
      RTLD_LAZY | RTLD_GLOBAL
    );
  }
  if (!g_appkit) {
    mtl_error("metal: AppKit.framework is not available");
    return 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject app_cls = g_object_class("NSApplication");
  ObjectiveCObject win_cls = g_object_class("NSWindow");
  ObjectiveCObject layer_cls = g_object_class("CAMetalLayer");
  if (!app_cls || !win_cls || !layer_cls) {
    g_pool_pop(pool);
    mtl_error("metal: AppKit window classes are unavailable");
    return 0;
  }
  ObjectiveCObject app = msg0(app_cls, "sharedApplication");
  if (!app) {
    g_pool_pop(pool);
    mtl_error("metal: failed to access NSApplication");
    return 0;
  }
  typedef BOOL (*MsgSendBoolInteger)(ObjectiveCObject, Selector, NSInteger);
  ((MsgSendBoolInteger)g_msg_send)(app, sel("setActivationPolicy:"), 0L);

  MtlCGRect rect = { { 120.0, 120.0 }, { (double)width, (double)height } };
  /* Titled (1) | Closable (2) | Miniaturizable (4) | Resizable (8) = 15 */
  typedef ObjectiveCObject (*MsgSendInitWindow)(
    ObjectiveCObject,
    Selector,
    MtlCGRect,
    NSUInteger,
    NSUInteger,
    BOOL
  );
  ObjectiveCObject window = msg0(win_cls, "alloc");
  window = ((MsgSendInitWindow)g_msg_send)(
    window,
    sel("initWithContentRect:styleMask:backing:defer:"),
    rect,
    15UL,
    2UL,
    0
  );
  if (!window) {
    g_pool_pop(pool);
    mtl_error("metal: failed to create NSWindow");
    return 0;
  }
  ((MsgSendVoidBool)g_msg_send)(window, sel("setReleasedWhenClosed:"), 0);
  if (title && title_length > 0) {
    ObjectiveCObject ns_title = string_from_bytes(title, title_length);
    if (ns_title) {
      ((MsgSendVoid1)g_msg_send)(window, sel("setTitle:"), ns_title);
      release_string(ns_title);
    }
  }
  ObjectiveCObject content_view = msg0(window, "contentView");
  if (!content_view) {
    msg_void0(window, "release");
    g_pool_pop(pool);
    mtl_error("metal: NSWindow has no contentView");
    return 0;
  }
  ObjectiveCObject layer = msg0(msg0(layer_cls, "alloc"), "init");
  if (!layer) {
    msg_void0(window, "release");
    g_pool_pop(pool);
    mtl_error("metal: failed to create CAMetalLayer for NSWindow");
    return 0;
  }
  ObjectiveCObject device = (ObjectiveCObject)(intptr_t)device_handle;
  ((MsgSendVoid1)g_msg_send)(layer, sel("setDevice:"), device);
  NSUInteger count = (max_drawables == 2) ? 2UL : 3UL;
  ((MsgSendVoidU0)g_msg_send)(layer, sel("setMaximumDrawableCount:"), count);
  ((MsgSendVoidBool)g_msg_send)(layer, sel("setAllowsNextDrawableTimeout:"), 1);
  ((MsgSendVoidBool)g_msg_send)(layer, sel("setPresentsWithTransaction:"), 0);

  ((MsgSendVoidBool)g_msg_send)(content_view, sel("setWantsLayer:"), 1);
  ((MsgSendVoid1)g_msg_send)(content_view, sel("setLayer:"), layer);

  typedef double (*MsgSendDouble0)(ObjectiveCObject, Selector);
  double scale = ((MsgSendDouble0)g_msg_send_fpret)(
    window,
    sel("backingScaleFactor")
  );
  if (scale <= 0.0) scale = 1.0;

  ((MsgSendVoid1)g_msg_send)(window, sel("makeKeyAndOrderFront:"), NULL);
  msg_void0(app, "finishLaunching");

  MtlSurface *surface = calloc(1, sizeof(MtlSurface));
  if (!surface) {
    msg_void0(layer, "release");
    msg_void0(window, "release");
    g_pool_pop(pool);
    mtl_error("metal: out of host memory for window surface");
    return 0;
  }
  surface->device = device;
  surface->layer = layer;
  surface->window = window;
  surface->view = content_view;
  surface->owns_layer = 1;
  surface->owns_window = 1;
  surface->live = 1;
  surface_apply_geometry(surface, width, height, scale);
  surface->next = g_surfaces;
  g_surfaces = surface;
  g_pool_pop(pool);
  return (int64_t)(intptr_t)surface;
#endif
}

int32_t mwg_mtl_surface_configure(
  int64_t surface_handle,
  NSUInteger pixel_format,
  int32_t framebuffer_only,
  int32_t opaque,
  int32_t color_space,
  int32_t width,
  int32_t height,
  double scale
) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live || !surface->layer) {
    mtl_error("metal: surface is not live");
    return 0;
  }
  ((MsgSendVoidU0)g_msg_send)(
    surface->layer,
    sel("setPixelFormat:"),
    pixel_format
  );
  ((MsgSendVoidBool)g_msg_send)(
    surface->layer,
    sel("setFramebufferOnly:"),
    framebuffer_only ? 1 : 0
  );
  ((MsgSendVoidBool)g_msg_send)(
    surface->layer,
    sel("setOpaque:"),
    opaque ? 1 : 0
  );
  if (g_coregraphics) {
    const void **sym = (const void **)dlsym(
      g_coregraphics,
      color_space == 1 ? "kCGColorSpaceDisplayP3" : "kCGColorSpaceSRGB"
    );
    typedef void *(*CreateCS)(const void *);
    typedef void (*ReleaseCS)(void *);
    CreateCS create_cs = (CreateCS)dlsym(
      g_coregraphics,
      "CGColorSpaceCreateWithName"
    );
    ReleaseCS release_cs = (ReleaseCS)dlsym(
      g_coregraphics,
      "CGColorSpaceRelease"
    );
    if (sym && *sym && create_cs && release_cs) {
      void *cs = create_cs(*sym);
      if (cs) {
        ((MsgSendVoid1)g_msg_send)(surface->layer, sel("setColorspace:"), cs);
        release_cs(cs);
      }
    }
  }
  surface_apply_geometry(surface, width, height, scale);
  return 1;
}

int32_t mwg_mtl_surface_resize(
  int64_t surface_handle,
  int32_t width,
  int32_t height,
  double scale
) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live || !surface->layer) {
    mtl_error("metal: surface is not live");
    return 0;
  }
  surface_apply_geometry(surface, width, height, scale);
  return 1;
}

int32_t mwg_mtl_surface_poll(
  int64_t surface_handle,
  int32_t *out_state
) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live) {
    if (out_state) {
      out_state[0] = 0;
      out_state[1] = 0;
      out_state[2] = 0;
      out_state[3] = 0;
    }
    return 0;
  }
  int32_t is_open = 1;
  int32_t is_visible = 1;
  int32_t pixel_w = (int32_t)((double)surface->logical_width * surface->scale);
  int32_t pixel_h = (int32_t)((double)surface->logical_height * surface->scale);
#if !TARGET_OS_IPHONE
  if (surface->window) {
    AutoreleasePoolToken pool = g_pool_push();
    ObjectiveCObject app_cls = g_object_class("NSApplication");
    ObjectiveCObject date_cls = g_object_class("NSDate");
    ObjectiveCObject str_cls = g_object_class("NSString");
    if (app_cls && date_cls && str_cls) {
      ObjectiveCObject app = msg0(app_cls, "sharedApplication");
      ObjectiveCObject past = msg0(date_cls, "distantPast");
      ObjectiveCObject mode = string_from_bytes(
        (const uint8_t *)"kCFRunLoopDefaultMode",
        21
      );
      typedef ObjectiveCObject (*MsgSendNextEvent)(
        ObjectiveCObject,
        Selector,
        NSUInteger,
        ObjectiveCObject,
        ObjectiveCObject,
        BOOL
      );
      for (int i = 0; i < 16; i++) {
        ObjectiveCObject ev = ((MsgSendNextEvent)g_msg_send)(
          app,
          sel("nextEventMatchingMask:untilDate:inMode:dequeue:"),
          (NSUInteger)~0UL,
          past,
          mode,
          1
        );
        if (!ev) break;
        ((MsgSendVoid1)g_msg_send)(app, sel("sendEvent:"), ev);
      }
      msg_void0(app, "updateWindows");
      release_string(mode);
    }
    typedef BOOL (*MsgSendBool0)(ObjectiveCObject, Selector);
    BOOL visible = ((MsgSendBool0)g_msg_send)(surface->window, sel("isVisible"));
    BOOL mini = ((MsgSendBool0)g_msg_send)(
      surface->window,
      sel("isMiniaturized")
    );
    is_open = visible ? 1 : 0;
    is_visible = (visible && !mini) ? 1 : 0;
    if (surface->view && is_visible) {
      typedef double (*MsgSendDouble0)(ObjectiveCObject, Selector);
      double scale = ((MsgSendDouble0)g_msg_send_fpret)(
        surface->window,
        sel("backingScaleFactor")
      );
      if (scale <= 0.0) scale = 1.0;
      MtlCGRect bounds;
#if defined(__x86_64__)
      typedef void (*MsgSendRectStret)(MtlCGRect *, ObjectiveCObject, Selector);
      ((MsgSendRectStret)g_msg_send_stret)(&bounds, surface->view, sel("bounds"));
#else
      typedef MtlCGRect (*MsgSendRect0)(ObjectiveCObject, Selector);
      bounds = ((MsgSendRect0)g_msg_send)(surface->view, sel("bounds"));
#endif
      int32_t lw = (int32_t)bounds.size.width;
      int32_t lh = (int32_t)bounds.size.height;
      if (lw != surface->logical_width || lh != surface->logical_height ||
          scale != surface->scale) {
        surface_apply_geometry(surface, lw, lh, scale);
      }
      pixel_w = (int32_t)((double)lw * scale);
      pixel_h = (int32_t)((double)lh * scale);
    }
    g_pool_pop(pool);
  }
#endif
  if (out_state) {
    out_state[0] = is_open;
    out_state[1] = is_visible;
    out_state[2] = pixel_w;
    out_state[3] = pixel_h;
  }
  return 1;
}

double mwg_mtl_surface_scale(int64_t surface_handle) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live) return 1.0;
  return surface->scale;
}

int32_t mwg_mtl_surface_acquire(
  int64_t surface_handle,
  int64_t *out_handles
) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live || !surface->layer || !out_handles) {
    mtl_error("metal: surface is not live");
    return 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject drawable = msg0(surface->layer, "nextDrawable");
  if (!drawable) {
    g_pool_pop(pool);
    mtl_error("metal: CAMetalLayer nextDrawable timed out or returned nil");
    return 0;
  }
  msg0(drawable, "retain");
  ObjectiveCObject tex_obj = msg0(drawable, "texture");
  if (!tex_obj) {
    msg_void0(drawable, "release");
    g_pool_pop(pool);
    mtl_error("metal: CAMetalDrawable has no texture");
    return 0;
  }
  msg0(tex_obj, "retain");
  NSUInteger width = ((MsgSendUU1)g_msg_send)(tex_obj, sel("width"));
  NSUInteger height = ((MsgSendUU1)g_msg_send)(tex_obj, sel("height"));
  g_pool_pop(pool);

  MtlDrawable *d_rec = calloc(1, sizeof(MtlDrawable));
  MtlTexture *t_rec = calloc(1, sizeof(MtlTexture));
  if (!d_rec || !t_rec) {
    free(d_rec);
    free(t_rec);
    msg_void0(tex_obj, "release");
    msg_void0(drawable, "release");
    mtl_error("metal: out of host memory for surface drawable");
    return 0;
  }
  d_rec->object = drawable;
  d_rec->live = 1;
  d_rec->next = g_drawables;
  g_drawables = d_rec;

  t_rec->object = tex_obj;
  t_rec->width = width;
  t_rec->height = height;
  t_rec->depth = 1;
  t_rec->live = 1;
  t_rec->next = g_textures;
  g_textures = t_rec;

  out_handles[0] = (int64_t)(intptr_t)d_rec;
  out_handles[1] = (int64_t)(intptr_t)t_rec;
  out_handles[2] = (int64_t)width;
  out_handles[3] = (int64_t)height;
  return 1;
}

int32_t mwg_mtl_surface_present(
  int64_t queue_handle,
  int64_t drawable_handle
) {
  MtlQueue *queue = find_queue(queue_handle);
  MtlDrawable *drawable = find_drawable(drawable_handle);
  if (!queue || !queue->live || !drawable || !drawable->live) {
    mtl_error("metal: invalid queue or drawable for present");
    return 0;
  }
  AutoreleasePoolToken pool = g_pool_push();
  ObjectiveCObject cmd = msg0(queue->queue, "commandBuffer");
  if (!cmd) {
    g_pool_pop(pool);
    mtl_error("metal: failed to allocate a present command buffer");
    return 0;
  }
  msg0(cmd, "retain");
  ((MsgSendVoid1)g_msg_send)(cmd, sel("presentDrawable:"), drawable->object);
  queue_track_pending(queue, cmd);
  g_pool_pop(pool);

  msg_void0(drawable->object, "release");
  drawable->live = 0;
  return 1;
}

void mwg_mtl_surface_release_drawable(int64_t drawable_handle) {
  MtlDrawable *drawable = find_drawable(drawable_handle);
  if (!drawable || !drawable->live) return;
  msg_void0(drawable->object, "release");
  drawable->live = 0;
}

void mwg_mtl_surface_destroy(int64_t surface_handle) {
  MtlSurface *surface = find_surface(surface_handle);
  if (!surface || !surface->live) return;
#if !TARGET_OS_IPHONE
  if (surface->window && surface->owns_window) {
    AutoreleasePoolToken pool = g_pool_push();
    msg_void0(surface->window, "close");
    msg_void0(surface->window, "release");
    g_pool_pop(pool);
    surface->window = NULL;
  }
#endif
  if (surface->layer) {
    msg_void0(surface->layer, "release");
    surface->layer = NULL;
  }
  surface->live = 0;
}

#else

int64_t mwg_mtl_device_create(void) { return 0; }
void mwg_mtl_device_destroy(int64_t handle) { (void)handle; }
int64_t mwg_mtl_device_name(int64_t d, uint8_t *dst, int32_t cap) {
  (void)d; (void)dst; (void)cap; return 0;
}
int64_t mwg_mtl_queue_create(int64_t device) { (void)device; return 0; }
void mwg_mtl_queue_destroy(int64_t handle) { (void)handle; }
int64_t mwg_mtl_buffer_create(int64_t d, unsigned long l, unsigned long o) {
  (void)d; (void)l; (void)o; return 0;
}
void mwg_mtl_buffer_destroy(int64_t handle) { (void)handle; }
int32_t mwg_mtl_buffer_write(int64_t h, unsigned long o, const uint8_t *d, unsigned long l) {
  (void)h; (void)o; (void)d; (void)l; return 0;
}
int32_t mwg_mtl_buffer_read(int64_t h, unsigned long o, uint8_t *d, unsigned long l) {
  (void)h; (void)o; (void)d; (void)l; return 0;
}
int32_t mwg_mtl_command_begin(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_blit_copy_buffer(int64_t q, int64_t s, unsigned long so, int64_t d, unsigned long doff, unsigned long l) {
  (void)q; (void)s; (void)so; (void)d; (void)doff; (void)l; return 0;
}
int32_t mwg_mtl_blit_fill_buffer(int64_t q, int64_t b, unsigned long o, unsigned long l, uint8_t v) {
  (void)q; (void)b; (void)o; (void)l; (void)v; return 0;
}
int32_t mwg_mtl_blit_copy_buffer_to_texture(int64_t q, int64_t b, unsigned long so, unsigned long rb, unsigned long ib, unsigned long w, unsigned long h, unsigned long dep, int64_t t, unsigned long sl, unsigned long lvl, unsigned long ox, unsigned long oy, unsigned long oz) {
  (void)q; (void)b; (void)so; (void)rb; (void)ib; (void)w; (void)h; (void)dep; (void)t; (void)sl; (void)lvl; (void)ox; (void)oy; (void)oz; return 0;
}
int32_t mwg_mtl_blit_copy_texture_to_buffer(int64_t q, int64_t t, unsigned long sl, unsigned long lvl, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long h, unsigned long dep, int64_t b, unsigned long doff, unsigned long rb, unsigned long ib) {
  (void)q; (void)t; (void)sl; (void)lvl; (void)ox; (void)oy; (void)oz; (void)w; (void)h; (void)dep; (void)b; (void)doff; (void)rb; (void)ib; return 0;
}
int32_t mwg_mtl_blit_copy_texture_to_texture(int64_t q, int64_t s, unsigned long ss, unsigned long sl, unsigned long sx, unsigned long sy, unsigned long sz, int64_t d, unsigned long ds, unsigned long dl, unsigned long dx, unsigned long dy, unsigned long dz, unsigned long w, unsigned long h, unsigned long dep) {
  (void)q; (void)s; (void)ss; (void)sl; (void)sx; (void)sy; (void)sz; (void)d; (void)ds; (void)dl; (void)dx; (void)dy; (void)dz; (void)w; (void)h; (void)dep; return 0;
}
int32_t mwg_mtl_blit_clear_texture(int64_t q, int64_t t, unsigned long m, unsigned long sl, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long h, unsigned long dep, unsigned long rb) {
  (void)q; (void)t; (void)m; (void)sl; (void)ox; (void)oy; (void)oz; (void)w; (void)h; (void)dep; (void)rb; return 0;
}
int32_t mwg_mtl_clear_texture_render(int64_t q, int64_t t, double r, double g, double b, double a, unsigned long m, unsigned long s) {
  (void)q; (void)t; (void)r; (void)g; (void)b; (void)a; (void)m; (void)s; return 0;
}
int64_t mwg_mtl_library_create(int64_t d, const uint8_t *s, unsigned long l) {
  (void)d; (void)s; (void)l; return 0;
}
void mwg_mtl_library_destroy(int64_t handle) { (void)handle; }
int64_t mwg_mtl_compute_pipeline_create(int64_t d, int64_t lib, const uint8_t *e, unsigned long l) {
  (void)d; (void)lib; (void)e; (void)l; return 0;
}
void mwg_mtl_compute_pipeline_destroy(int64_t handle) { (void)handle; }
int32_t mwg_mtl_compute_begin(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_compute_set_pipeline(int64_t q, int64_t p) {
  (void)q; (void)p; return 0;
}
int32_t mwg_mtl_compute_set_buffer(int64_t q, int64_t b, unsigned long o, unsigned long i) {
  (void)q; (void)b; (void)o; (void)i; return 0;
}
int32_t mwg_mtl_compute_dispatch(int64_t q, unsigned long gx, unsigned long gy, unsigned long gz, unsigned long tx, unsigned long ty, unsigned long tz) {
  (void)q; (void)gx; (void)gy; (void)gz; (void)tx; (void)ty; (void)tz; return 0;
}
int32_t mwg_mtl_compute_end(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_compute_set_texture(int64_t q, int64_t t, unsigned long i) {
  (void)q; (void)t; (void)i; return 0;
}
int32_t mwg_mtl_compute_set_sampler(int64_t q, int64_t s, unsigned long i) {
  (void)q; (void)s; (void)i; return 0;
}
int32_t mwg_mtl_compute_set_bytes(int64_t q, const uint8_t *d, unsigned long l, unsigned long i) {
  (void)q; (void)d; (void)l; (void)i; return 0;
}
int32_t mwg_mtl_compute_dispatch_indirect(
  int64_t q, int64_t b, unsigned long o,
  unsigned long tx, unsigned long ty, unsigned long tz
) {
  (void)q; (void)b; (void)o; (void)tx; (void)ty; (void)tz; return 0;
}
int64_t mwg_mtl_sampler_create(
  int64_t d, int32_t au, int32_t av, int32_t aw,
  int32_t mag, int32_t min, int32_t mip,
  double lod_min, double lod_max, int32_t aniso, int32_t compare
) {
  (void)d; (void)au; (void)av; (void)aw; (void)mag; (void)min;
  (void)mip; (void)lod_min; (void)lod_max; (void)aniso; (void)compare;
  return 0;
}
void mwg_mtl_sampler_destroy(int64_t s) { (void)s; }
int64_t mwg_mtl_render_pipeline_create(
  int64_t d, int64_t vl, const uint8_t *ve, unsigned long vel,
  int64_t fl, const uint8_t *fe, unsigned long fel,
  const int32_t *stream, int32_t count
) {
  (void)d; (void)vl; (void)ve; (void)vel; (void)fl; (void)fe;
  (void)fel; (void)stream; (void)count; return 0;
}
void mwg_mtl_render_pipeline_destroy(int64_t p) { (void)p; }
int64_t mwg_mtl_render_pass_create(void) { return 0; }
void mwg_mtl_render_pass_destroy(int64_t p) { (void)p; }
int32_t mwg_mtl_render_pass_set_color(
  int64_t p, int32_t i, int64_t t, unsigned long lvl, unsigned long slice,
  int32_t load, int32_t store, double r, double g, double b, double a,
  int64_t resolve, unsigned long rl, unsigned long rs
) {
  (void)p; (void)i; (void)t; (void)lvl; (void)slice; (void)load;
  (void)store; (void)r; (void)g; (void)b; (void)a; (void)resolve;
  (void)rl; (void)rs; return 0;
}
int32_t mwg_mtl_render_pass_set_depth(
  int64_t p, int64_t t, unsigned long lvl, unsigned long slice,
  int32_t hd, int32_t hs, int32_t dl, int32_t ds, double dc,
  int32_t sl, int32_t ss, int32_t sc
) {
  (void)p; (void)t; (void)lvl; (void)slice; (void)hd; (void)hs;
  (void)dl; (void)ds; (void)dc; (void)sl; (void)ss; (void)sc; return 0;
}
int32_t mwg_mtl_render_begin(
  int64_t q, int64_t p, unsigned long w, unsigned long h
) {
  (void)q; (void)p; (void)w; (void)h; return 0;
}
int32_t mwg_mtl_render_end(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_render_set_pipeline(int64_t q, int64_t p) {
  (void)q; (void)p; return 0;
}
int32_t mwg_mtl_render_set_vertex_buffer(
  int64_t q, int64_t b, unsigned long o, unsigned long i
) {
  (void)q; (void)b; (void)o; (void)i; return 0;
}
int32_t mwg_mtl_render_set_buffer(
  int64_t q, int32_t v, int64_t b, unsigned long o, unsigned long i
) {
  (void)q; (void)v; (void)b; (void)o; (void)i; return 0;
}
int32_t mwg_mtl_render_set_bytes(
  int64_t q, int32_t v, const uint8_t *d, unsigned long l, unsigned long i
) {
  (void)q; (void)v; (void)d; (void)l; (void)i; return 0;
}
int32_t mwg_mtl_render_set_texture(
  int64_t q, int32_t v, int64_t t, unsigned long i
) {
  (void)q; (void)v; (void)t; (void)i; return 0;
}
int32_t mwg_mtl_render_set_sampler(
  int64_t q, int32_t v, int64_t s, unsigned long i
) {
  (void)q; (void)v; (void)s; (void)i; return 0;
}
int32_t mwg_mtl_render_set_viewport(
  int64_t q, double x, double y, double w, double h,
  double zn, double zf
) {
  (void)q; (void)x; (void)y; (void)w; (void)h; (void)zn; (void)zf; return 0;
}
int32_t mwg_mtl_render_set_scissor(
  int64_t q, unsigned long x, unsigned long y,
  unsigned long w, unsigned long h
) {
  (void)q; (void)x; (void)y; (void)w; (void)h; return 0;
}
int32_t mwg_mtl_render_set_blend_color(
  int64_t q, double r, double g, double b, double a
) {
  (void)q; (void)r; (void)g; (void)b; (void)a; return 0;
}
int32_t mwg_mtl_render_set_stencil_reference(int64_t q, int32_t r) {
  (void)q; (void)r; return 0;
}
int32_t mwg_mtl_render_set_depth_bias(
  int64_t q, double c, double s, double cl
) {
  (void)q; (void)c; (void)s; (void)cl; return 0;
}
int32_t mwg_mtl_render_draw(
  int64_t q, unsigned long vc, unsigned long ic,
  unsigned long fv, unsigned long fi
) {
  (void)q; (void)vc; (void)ic; (void)fv; (void)fi; return 0;
}
int32_t mwg_mtl_render_draw_indexed(
  int64_t q, unsigned long ic, unsigned long inst,
  unsigned long fi, int32_t bv, unsigned long finst,
  int64_t ib, int32_t it, unsigned long ibo
) {
  (void)q; (void)ic; (void)inst; (void)fi; (void)bv; (void)finst;
  (void)ib; (void)it; (void)ibo; return 0;
}
int32_t mwg_mtl_render_draw_indirect(
  int64_t q, int64_t b, unsigned long o
) {
  (void)q; (void)b; (void)o; return 0;
}
int32_t mwg_mtl_render_draw_indexed_indirect(
  int64_t q, int64_t ib, unsigned long ibo,
  int32_t it, int64_t ind, unsigned long io
) {
  (void)q; (void)ib; (void)ibo; (void)it; (void)ind; (void)io; return 0;
}
int32_t mwg_mtl_command_end(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_command_abort(int64_t q) { (void)q; return 0; }
int32_t mwg_mtl_queue_wait(int64_t q) { (void)q; return 0; }
int64_t mwg_mtl_texture_create(int64_t d, unsigned long w, unsigned long h, unsigned long dep, unsigned long m, unsigned long s, unsigned long p, unsigned long t, unsigned long u, unsigned long sm) {
  (void)d; (void)w; (void)h; (void)dep; (void)m; (void)s; (void)p; (void)t; (void)u; (void)sm; return 0;
}
void mwg_mtl_texture_destroy(int64_t handle) { (void)handle; }
int64_t mwg_mtl_texture_view_create(int64_t t, unsigned long p, unsigned long ty, unsigned long bm, unsigned long mc, unsigned long bs, unsigned long sc) {
  (void)t; (void)p; (void)ty; (void)bm; (void)mc; (void)bs; (void)sc; return 0;
}
int32_t mwg_mtl_texture_write(int64_t h, unsigned long m, unsigned long s, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long ht, unsigned long dep, uint8_t *d, unsigned long rb, unsigned long ib) {
  (void)h; (void)m; (void)s; (void)ox; (void)oy; (void)oz; (void)w; (void)ht; (void)dep; (void)d; (void)rb; (void)ib; return 0;
}
int32_t mwg_mtl_texture_read(int64_t h, unsigned long m, unsigned long s, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long ht, unsigned long dep, uint8_t *d, unsigned long rb, unsigned long ib) {
  (void)h; (void)m; (void)s; (void)ox; (void)oy; (void)oz; (void)w; (void)ht; (void)dep; (void)d; (void)rb; (void)ib; return 0;
}

int32_t mwg_mtl_texture_read_blit(int64_t q, int64_t h, unsigned long m, unsigned long s, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long ht, unsigned long dep, uint8_t *d, unsigned long rb, unsigned long ib) {
  (void)q; (void)h; (void)m; (void)s; (void)ox; (void)oy; (void)oz; (void)w; (void)ht; (void)dep; (void)d; (void)rb; (void)ib; return 0;
}
int32_t mwg_mtl_texture_write_blit(int64_t q, int64_t h, unsigned long m, unsigned long s, unsigned long ox, unsigned long oy, unsigned long oz, unsigned long w, unsigned long ht, unsigned long dep, const uint8_t *d, unsigned long rb, unsigned long ib) {
  (void)q; (void)h; (void)m; (void)s; (void)ox; (void)oy; (void)oz; (void)w; (void)ht; (void)dep; (void)d; (void)rb; (void)ib; return 0;
}
int64_t mwg_mtl_surface_create_layer(int64_t d, int32_t w, int32_t h, double s, int32_t m) {
  (void)d; (void)w; (void)h; (void)s; (void)m; return 0;
}
int64_t mwg_mtl_surface_adopt_layer(int64_t d, int64_t l, int32_t w, int32_t h, double s, int32_t m) {
  (void)d; (void)l; (void)w; (void)h; (void)s; (void)m; return 0;
}
int64_t mwg_mtl_surface_create_window(int64_t d, int32_t w, int32_t h, const uint8_t *t, unsigned long tl, int32_t m) {
  (void)d; (void)w; (void)h; (void)t; (void)tl; (void)m; return 0;
}
int32_t mwg_mtl_surface_configure(int64_t s, unsigned long pf, int32_t fbo, int32_t op, int32_t cs, int32_t w, int32_t h, double sc) {
  (void)s; (void)pf; (void)fbo; (void)op; (void)cs; (void)w; (void)h; (void)sc; return 0;
}
int32_t mwg_mtl_surface_resize(int64_t s, int32_t w, int32_t h, double sc) {
  (void)s; (void)w; (void)h; (void)sc; return 0;
}
int32_t mwg_mtl_surface_poll(int64_t s, int32_t *out) {
  (void)s; (void)out; return 0;
}
double mwg_mtl_surface_scale(int64_t s) {
  (void)s; return 1.0;
}
int32_t mwg_mtl_surface_acquire(int64_t s, int64_t *out) {
  (void)s; (void)out; return 0;
}
int32_t mwg_mtl_surface_present(int64_t q, int64_t d) {
  (void)q; (void)d; return 0;
}
void mwg_mtl_surface_release_drawable(int64_t d) { (void)d; }
void mwg_mtl_surface_destroy(int64_t s) { (void)s; }
int32_t mwg_mtl_device_caps(int64_t d, int64_t *o) { (void)d; (void)o; return 0; }
int64_t mwg_mtl_query_set_create(int64_t d, int32_t k, unsigned long c) {
  (void)d; (void)k; (void)c; return 0;
}
void mwg_mtl_query_set_destroy(int64_t h) { (void)h; }
int32_t mwg_mtl_render_pass_set_occlusion(int64_t p, int64_t q) {
  (void)p; (void)q; return 0;
}
int32_t mwg_mtl_render_pass_set_timestamps(int64_t p, int64_t q, int32_t b, int32_t e) {
  (void)p; (void)q; (void)b; (void)e; return 0;
}
int32_t mwg_mtl_render_set_visibility_mode(int64_t q, int32_t m, unsigned long o) {
  (void)q; (void)m; (void)o; return 0;
}
int32_t mwg_mtl_render_write_timestamp(int64_t q, int64_t qs, unsigned long i) {
  (void)q; (void)qs; (void)i; return 0;
}
int32_t mwg_mtl_compute_begin_with_timestamps(int64_t q, int64_t qs, int32_t b, int32_t e) {
  (void)q; (void)qs; (void)b; (void)e; return 0;
}
int32_t mwg_mtl_compute_write_timestamp(int64_t q, int64_t qs, unsigned long i) {
  (void)q; (void)qs; (void)i; return 0;
}
int32_t mwg_mtl_blit_resolve_query_set(int64_t q, int64_t qs, unsigned long f, unsigned long c, int64_t d, unsigned long o) {
  (void)q; (void)qs; (void)f; (void)c; (void)d; (void)o; return 0;
}
int64_t mwg_mtl_texture_view_create_swizzle(int64_t t, unsigned long p, unsigned long ty, unsigned long bm, unsigned long mc, unsigned long bs, unsigned long sc, int32_t sr, int32_t sg, int32_t sb, int32_t sa) {
  (void)t; (void)p; (void)ty; (void)bm; (void)mc; (void)bs; (void)sc; (void)sr; (void)sg; (void)sb; (void)sa; return 0;
}
int64_t mwg_mtl_buffer_create_pooled(int64_t q, unsigned long l, unsigned long o) {
  (void)q; (void)l; (void)o; return 0;
}
void mwg_mtl_buffer_destroy_deferred(int64_t q, int64_t h) {
  (void)q; (void)h;
}
void mwg_mtl_texture_destroy_deferred(int64_t q, int64_t h) {
  (void)q; (void)h;
}
int32_t mwg_mtl_queue_stats(int64_t q, int64_t *o) {
  (void)q; (void)o; return 0;
}
int32_t mwg_mtl_probe_metal4(int64_t d) {
  (void)d; return 0;
}

#endif
