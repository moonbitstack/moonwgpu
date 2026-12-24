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
static void *g_msg_send = NULL;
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
  g_selector = (Selector (*)(const char *))dlsym(g_objc, "sel_registerName");
  g_object_class = (ObjectiveCObject (*)(const char *))dlsym(
    g_objc,
    "objc_getClass"
  );
  g_pool_push = dlsym(g_objc, "objc_autoreleasePoolPush");
  g_pool_pop = dlsym(g_objc, "objc_autoreleasePoolPop");
  g_metal = dlopen(
    "/System/Library/Frameworks/Metal.framework/Metal",
    RTLD_LAZY | RTLD_LOCAL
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
} MtlBuffer;

typedef struct MtlTexture {
  ObjectiveCObject object;
  NSUInteger width;
  NSUInteger height;
  NSUInteger depth;
  struct MtlTexture *next;
  int live;
} MtlTexture;

typedef struct MtlQueue {
  ObjectiveCObject queue;
  ObjectiveCObject device;
  ObjectiveCObject command_buffer;
  ObjectiveCObject blit;
  struct MtlPending *pending;
  struct MtlRetained *retained;
  struct MtlBuffer *temp_buffers;
  void *pool;
  struct MtlQueue *next;
  int live;
} MtlQueue;

typedef struct MtlPending {
  ObjectiveCObject command_buffer;
  struct MtlPending *next;
} MtlPending;

typedef struct MtlRetained {
  ObjectiveCObject object;
  struct MtlRetained *next;
} MtlRetained;

static MtlBuffer *g_buffers = NULL;
static MtlTexture *g_textures = NULL;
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
    mtl_error("metal: out of host memory for the queue record");
    return 0;
  }
  record->queue = queue;
  record->device = (ObjectiveCObject)(intptr_t)device_handle;
  record->live = 1;
  record->next = g_queues;
  g_queues = record;
  return (int64_t)(intptr_t)record;
}

void mwg_mtl_queue_destroy(int64_t handle) {
  MtlQueue *record = find_queue(handle);
  if (!record) return;
  if (record->command_buffer || record->pending) {
    mwg_mtl_queue_wait(handle);
  } else if (record->blit) {
    msg_void0(record->blit, "endEncoding");
    record->blit = NULL;
  }
  if (record->queue) msg_void0(record->queue, "release");
  record->live = 0;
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

static ObjectiveCObject ensure_blit(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->command_buffer) {
    mtl_error("metal: no command buffer is open");
    return NULL;
  }
  if (!queue->blit) {
    queue->blit = msg0(queue->command_buffer, "blitCommandEncoder");
    if (!queue->blit) {
      mtl_error("metal: failed to create a blit encoder");
    }
  }
  return queue->blit;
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
int32_t mwg_mtl_command_end(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue || !queue->command_buffer) {
    mtl_error("metal: no command buffer is open");
    return 0;
  }
  if (queue->blit) {
    msg_void0(queue->blit, "endEncoding");
    queue->blit = NULL;
  }
  ObjectiveCObject buffer = queue->command_buffer;
  queue->command_buffer = NULL;
  msg_void0(buffer, "commit");
  if (queue->pool) {
    g_pool_pop(queue->pool);
    queue->pool = NULL;
  }
  MtlPending *pending = calloc(1, sizeof(MtlPending));
  if (!pending) {
    mtl_error("metal: out of host memory for the completion record");
    msg_void0(buffer, "waitUntilCompleted");
    msg_void0(buffer, "release");
    return 0;
  }
  pending->command_buffer = buffer;
  pending->next = queue->pending;
  queue->pending = pending;
  return 1;
}

int32_t mwg_mtl_command_abort(int64_t queue_handle) {
  MtlQueue *queue = find_queue(queue_handle);
  if (!queue) return 0;
  if (queue->blit) {
    msg_void0(queue->blit, "endEncoding");
    queue->blit = NULL;
  }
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
  int ok = 1;
  while (queue->pending) {
    MtlPending *pending = queue->pending;
    queue->pending = pending->next;
    ObjectiveCObject buffer = pending->command_buffer;
    msg_void0(buffer, "waitUntilCompleted");
    if (ok) {
      NSUInteger status = ((MsgSendUU1)g_msg_send)(buffer, sel("status"));
      if (status == 5) {
        mtl_error("metal: command buffer execution failed");
        ok = 0;
      }
    }
    msg_void0(buffer, "release");
    free(pending);
  }
  release_retained(queue);
  release_temp_buffers(queue);
  return ok;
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
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setHeight:"), height);
  ((MsgSendSetU1)g_msg_send)(descriptor, sel("setDepth:"), depth);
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

int64_t mwg_mtl_texture_view_create(
  int64_t texture_handle,
  NSUInteger pixel_format,
  NSUInteger texture_type,
  NSUInteger base_mip,
  NSUInteger mip_count,
  NSUInteger base_slice,
  NSUInteger slice_count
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
  typedef ObjectiveCObject (*MsgSendView)(
    ObjectiveCObject,
    Selector,
    NSUInteger,
    NSUInteger,
    MTRange,
    MTRange
  );
  ObjectiveCObject view = ((MsgSendView)g_msg_send)(
    record->object,
    sel("newTextureViewWithPixelFormat:textureType:levels:slices:"),
    pixel_format,
    texture_type,
    levels,
    slices
  );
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

#else

int64_t mwg_mtl_device_create(void) { return 0; }
void mwg_mtl_device_destroy(int64_t handle) { (void)handle; }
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

#endif
