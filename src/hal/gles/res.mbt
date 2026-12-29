// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
