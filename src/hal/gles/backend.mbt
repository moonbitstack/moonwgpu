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

///|
pub impl @hal.Hal for Backend with fn create_texture(self, descriptor) -> @types.TextureId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  let h = gl_texture_create(
    self.context,
    descriptor.size.width,
    descriptor.size.height,
  )
  if h == 0L {
    raise @hal.HalError::failed("gles: glTexStorage2D failed")
  }
  let id = self.allocate()
  self.textures[id] = { handle: h, descriptor, destroyed: false, }
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(
  _self,
  _texture,
  _descriptor,
) -> Unit raise @hal.HalError {
  raise @hal.HalError::unsupported(
    "gles: surface-backed textures are not implemented",
  )
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) {
  match self.textures.get(id.raw()) {
    Some(rec) =>
      if !rec.destroyed {
        gl_texture_destroy(self.context, rec.handle)
        rec.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture_view(
  self,
  texture,
  _descriptor,
) -> @types.TextureViewId raise @hal.HalError {
  let id = self.allocate()
  self.views[id] = { texture_id: texture.raw(), }
  @types.TextureViewId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_sampler(self, _descriptor) -> @types.SamplerId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  @types.SamplerId::from_raw(self.allocate())
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  ignore(features)
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  let id = self.allocate()
  match descriptor.code {
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          self.shaders[id] = {
            glsl_es: "",
            messages: [
              @types.CompilationMessage::new(
                message=e.message,
                kind=@types.CompilationMessageType::Error,
                line_num=e.line,
                line_pos=e.column,
              ),
            ],
          }
        Ok(shader) =>
          match @valid.validate(shader, capabilities=@valid.capabilities_all) {
            Err(e) =>
              self.shaders[id] = {
                glsl_es: "",
                messages: [
                  @types.CompilationMessage::new(
                    message=e.message,
                    kind=@types.CompilationMessageType::Error,
                  ),
                ],
              }
            Ok(info) => {
              let glsl450 = @glsl.write_module(shader, info)
              let es = to_glsl_es310(glsl450)
              self.shaders[id] = { glsl_es: es, messages: [], }
            }
          }
      }
    @types.ShaderSource::SpirV(_) =>
      self.shaders[id] = {
        glsl_es: "",
        messages: [
          @types.CompilationMessage::new(
            message="gles: SPIR-V input is not supported; pass WGSL",
            kind=@types.CompilationMessageType::Error,
          ),
        ],
      }
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn compilation_info(self, id) -> Array[
  @types.CompilationMessage,
] {
  match self.shaders.get(id.raw()) {
    Some(rec) => rec.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  let id = self.allocate()
  self.bind_group_layouts[id] = descriptor
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  let id = self.allocate()
  self.bind_groups[id] = descriptor
  @types.BindGroupId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  let id = self.allocate()
  self.pipeline_layouts[id] = descriptor
  @types.PipelineLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, _descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  @types.RenderPipelineId::from_raw(self.allocate())
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  let sh = match self.shaders.get(descriptor.shader.raw()) {
    Some(s) => s
    None => raise @hal.HalError::missing("shader module")
  }
  if sh.glsl_es.is_empty() {
    raise @hal.HalError::failed("gles: shader module has compilation errors")
  }
  let src_bytes = @utf8.encode(sh.glsl_es)
  let prog = gl_compute_program_create(
    self.context,
    src_bytes,
    src_bytes.length(),
  )
  if prog == 0L {
    raise @hal.HalError::failed(last_gl_error())
  }
  let id = self.allocate()
  self.compute_pipelines[id] = { program: prog, }
  @types.ComputePipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, _descriptor) -> @types.QuerySetId raise @hal.HalError {
  @types.QuerySetId::from_raw(self.allocate())
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, _descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  @types.ExternalTextureId::from_raw(self.allocate())
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(self, _id) {
  ignore(self)
}

///|
pub impl @hal.Hal for Backend with fn write_texture(
  self,
  id,
  origin,
  extent,
  _mip_level,
  data,
) -> Unit raise @hal.HalError {
  let rec = match self.textures.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("texture")
  }
  ignore(
    gl_texture_write(
      self.context,
      rec.handle,
      origin.x,
      origin.y,
      extent.width,
      extent.height,
      data,
    ),
  )
}

///|
pub impl @hal.Hal for Backend with fn read_texture(
  self,
  id,
  origin,
  extent,
  _mip_level,
) -> Bytes raise @hal.HalError {
  let rec = match self.textures.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("texture")
  }
  let size = extent.width * extent.height * 4
  let out = FixedArray::make(size, b'\x00')
  if gl_texture_read(
      self.context,
      rec.handle,
      origin.x,
      origin.y,
      extent.width,
      extent.height,
      out,
    ) ==
    0 {
    raise @hal.HalError::failed("gles: read_texture failed")
  }
  Bytes::from_array(out)
}

///|
pub impl @hal.Hal for Backend with fn submit(self, commands) -> Unit raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  for cmd in commands {
    match cmd {
      @types.Command::CopyBufferToBuffer(copy) => {
        let src = match self.buffers.get(copy.source.raw()) {
          Some(r) => r
          None => raise @hal.HalError::missing("source buffer")
        }
        let dst = match self.buffers.get(copy.destination.raw()) {
          Some(r) => r
          None => raise @hal.HalError::missing("destination buffer")
        }
        ignore(
          gl_buffer_copy(
            self.context,
            src.handle,
            copy.source_offset,
            dst.handle,
            copy.destination_offset,
            copy.size,
          ),
        )
      }
      @types.Command::RenderPass(rp) =>
        for att in rp.color_attachments {
          if att.load_op == @types.LoadOp::Clear {
            match self.views.get(att.view.raw()) {
              Some(v) =>
                match self.textures.get(v.texture_id) {
                  Some(tex) =>
                    ignore(
                      gl_texture_clear_rgba(
                        self.context,
                        tex.handle,
                        Float::from_double(att.clear_value.r),
                        Float::from_double(att.clear_value.g),
                        Float::from_double(att.clear_value.b),
                        Float::from_double(att.clear_value.a),
                      ),
                    )
                  None => ()
                }
              None => ()
            }
          }
        }
      @types.Command::ComputePass(cp) => {
        let mut cur_prog = 0L
        let bound_bindings : Array[Int32] = []
        let bound_buffers : Array[Int64] = []
        for ccmd in cp.commands {
          match ccmd {
            @types.ComputeCommand::SetPipeline(pid) =>
              match self.compute_pipelines.get(pid.raw()) {
                Some(p) => cur_prog = p.program
                None => raise @hal.HalError::missing("compute pipeline")
              }
            @types.ComputeCommand::SetBindGroup(sg) =>
              match self.bind_groups.get(sg.group.raw()) {
                Some(bg) =>
                  for entry in bg.entries {
                    match entry.resource {
                      @types.BindingResource::Buffer(bb) =>
                        match self.buffers.get(bb.buffer.raw()) {
                          Some(buf) => {
                            bound_bindings.push(entry.binding)
                            bound_buffers.push(buf.handle)
                          }
                          None => ()
                        }
                      _ => ()
                    }
                  }
                None => ()
              }
            @types.ComputeCommand::DispatchWorkgroups(d) =>
              if cur_prog != 0L {
                let n = bound_bindings.length()
                let b_arr = FixedArray::from_array(bound_bindings)
                let h_arr = FixedArray::from_array(bound_buffers)
                if gl_compute_dispatch(
                    self.context,
                    cur_prog,
                    b_arr,
                    h_arr,
                    n,
                    d.x,
                    d.y,
                    d.z,
                  ) ==
                  0 {
                  raise @hal.HalError::failed(last_gl_error())
                }
              }
            _ => ()
          }
        }
      }
      _ => ()
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn wait(self) -> Unit raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  if gl_finish(self.context) == 0 {
    raise @hal.HalError::failed("gles: glFinish failed")
  }
}

///|
/// Every texel of one mip level, packed row by row.
pub fn Backend::texture_bytes(
  self : Backend,
  id : @types.TextureId,
  mip_level~ : Int32 = 0,
) -> Array[Byte] raise @hal.HalError {
  let rec = match self.textures.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("texture")
  }
  let extent = @types.Extent3d::new(
    width=rec.descriptor.size.width,
    height=rec.descriptor.size.height,
  )
  let bytes = self.read_texture(id, @types.Origin3d::new(), extent, mip_level)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Every byte of a buffer.
pub fn Backend::buffer_bytes(
  self : Backend,
  id : @types.BufferId,
) -> Array[Byte] raise @hal.HalError {
  let rec = match self.buffers.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("buffer")
  }
  let bytes = self.read_buffer(id, 0, rec.descriptor.size)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Lift the `@hal.Hal` trait methods onto `Backend`.
#doc(hidden)
pub extend Backend with @hal.Hal::{
  name,
  limits,
  features,
  create_buffer,
  destroy_buffer,
  write_buffer,
  read_buffer,
  create_texture,
  adopt_texture,
  destroy_texture,
  create_texture_view,
  create_sampler,
  create_shader_module,
  compilation_info,
  create_bind_group_layout,
  create_bind_group,
  create_pipeline_layout,
  create_render_pipeline,
  create_compute_pipeline,
  create_query_set,
  create_external_texture,
  destroy_external_texture,
  submit,
  wait,
  read_texture,
  write_texture,
}
