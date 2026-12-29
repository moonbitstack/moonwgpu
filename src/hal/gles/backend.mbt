// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Buffer record held by the GLES backend.
pub struct GlBufferRecord {
  handle : Int64
  descriptor : @types.BufferDescriptor
  mut destroyed : Bool
}

///|
/// Texture record held by the GLES backend.
pub struct GlTextureRecord {
  handle : Int64
  descriptor : @types.TextureDescriptor
  mut destroyed : Bool
}

///|
/// Texture view mapping held by the GLES backend.
pub struct GlViewRecord {
  texture_id : UInt64
}

///|
/// Compiled shader record held by the GLES backend.
pub struct GlShaderRecord {
  glsl_es : String
  messages : Array[@types.CompilationMessage]
}

///|
/// Compute pipeline record held by the GLES backend.
pub struct GlComputePipelineRecord {
  program : Int64
}

///|
/// OpenGL ES 3.1 / headless EGL hardware abstraction backend.
pub struct Backend {
  mut context : Int64
  renderer_str : String
  version_str : String
  reason_str : String
  buffers : Map[UInt64, GlBufferRecord]
  textures : Map[UInt64, GlTextureRecord]
  views : Map[UInt64, GlViewRecord]
  shaders : Map[UInt64, GlShaderRecord]
  bind_group_layouts : Map[UInt64, @types.BindGroupLayoutDescriptor]
  bind_groups : Map[UInt64, @types.BindGroupDescriptor]
  pipeline_layouts : Map[UInt64, @types.PipelineLayoutDescriptor]
  compute_pipelines : Map[UInt64, GlComputePipelineRecord]
  mut next_id : UInt64
}

///|
/// Open a headless OpenGL ES 3.1 backend if `libEGL.so.1` and `libGLESv2.so.2` are available.
pub fn open() -> Backend {
  if gl_available() == 0L {
    return {
      context: 0L,
      renderer_str: "",
      version_str: "",
      reason_str: "gles: libEGL.so.1 or libGLESv2.so.2 not found",
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
      shaders: Map([]),
      bind_group_layouts: Map([]),
      bind_groups: Map([]),
      pipeline_layouts: Map([]),
      compute_pipelines: Map([]),
      next_id: 1UL,
    }
  }
  let ctx = gl_context_create()
  if ctx == 0L {
    let err = last_gl_error()
    return {
      context: 0L,
      renderer_str: "",
      version_str: "",
      reason_str: if err.is_empty() {
        "gles: failed to create EGL ES 3.1 context"
      } else {
        err
      },
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
      shaders: Map([]),
      bind_group_layouts: Map([]),
      bind_groups: Map([]),
      pipeline_layouts: Map([]),
      compute_pipelines: Map([]),
      next_id: 1UL,
    }
  }
  let rbuf = FixedArray::make(256, b'\x00')
  let rlen = gl_renderer_copy(ctx, rbuf, 256)
  let vbuf = FixedArray::make(256, b'\x00')
  let vlen = gl_version_copy(ctx, vbuf, 256)
  {
    context: ctx,
    renderer_str: decode_c_buf(rbuf, rlen),
    version_str: decode_c_buf(vbuf, vlen),
    reason_str: "",
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
    shaders: Map([]),
    bind_group_layouts: Map([]),
    bind_groups: Map([]),
    pipeline_layouts: Map([]),
    compute_pipelines: Map([]),
    next_id: 1UL,
  }
}

///|
/// Whether an OpenGL ES 3.1 context is active.
pub fn Backend::available(self : Backend) -> Bool {
  self.context != 0L
}

///|
/// GL_RENDERER string reported by the driver.
pub fn Backend::renderer(self : Backend) -> String {
  self.renderer_str
}

///|
/// GL_VERSION string reported by the driver.
pub fn Backend::version(self : Backend) -> String {
  self.version_str
}

///|
/// Reason why the backend is unavailable, or `""` when available.
pub fn Backend::reason(self : Backend) -> String {
  self.reason_str
}

///|
/// Release all GL resources and destroy the EGL context.
pub fn Backend::close(self : Backend) -> Unit {
  if self.context == 0L {
    return
  }
  for _, rec in self.compute_pipelines {
    if rec.program != 0L {
      gl_program_destroy(self.context, rec.program)
    }
  }
  for _, rec in self.textures {
    if !rec.destroyed && rec.handle != 0L {
      gl_texture_destroy(self.context, rec.handle)
    }
  }
  for _, rec in self.buffers {
    if !rec.destroyed && rec.handle != 0L {
      gl_buffer_destroy(self.context, rec.handle)
    }
  }
  gl_context_destroy(self.context)
  self.context = 0L
}

///|
fn Backend::allocate(self : Backend) -> UInt64 {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  id
}

///|
pub impl @hal.Hal for Backend with fn name(_self) {
  "gles"
}

///|
pub impl @hal.Hal for Backend with fn limits(_self) {
  let base = @types.Limits::webgpu()
  { ..base, max_bind_groups: 4, max_storage_buffers_per_shader_stage: 4, }
}

///|
pub impl @hal.Hal for Backend with fn features(_self) {
  @types.Features::none()
}

///|
pub impl @hal.Hal for Backend with fn create_buffer(self, descriptor) -> @types.BufferId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  let h = gl_buffer_create(self.context, descriptor.size)
  if h == 0L {
    raise @hal.HalError::failed("gles: glGenBuffers failed")
  }
  let id = self.allocate()
  self.buffers[id] = { handle: h, descriptor, destroyed: false, }
  @types.BufferId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_buffer(self, id) {
  match self.buffers.get(id.raw()) {
    Some(rec) =>
      if !rec.destroyed {
        gl_buffer_destroy(self.context, rec.handle)
        rec.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  let rec = match self.buffers.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
  }
  if gl_buffer_write(self.context, rec.handle, offset, data, data.length()) == 0 {
    raise @hal.HalError::failed("gles: write_buffer failed")
  }
}

///|
pub impl @hal.Hal for Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  let rec = match self.buffers.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
  }
  let out = FixedArray::make(size, b'\x00')
  if gl_buffer_read(self.context, rec.handle, offset, size, out) == 0 {
    raise @hal.HalError::failed(last_gl_error())
  }
  Bytes::from_array(out)
}
