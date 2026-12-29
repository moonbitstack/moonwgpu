// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub impl @hal.Hal for Backend with fn destroy_buffer(self, id) {
  match slot_get(self.buffers, id.raw()) {
    Some(record) => record.destroyed = true
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  match slot_get(self.buffers, id.raw()) {
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
    Some(record) => {
      let end = offset + data.length()
      if offset < 0 || end > record.data.length() {
        raise @hal.HalError::failed(
          "write of \{data.length()} bytes at \{offset}",
        )
      }
      for i in 0..<data.length() {
        record.data[offset + i] = data[i]
      }
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  match slot_get(self.buffers, id.raw()) {
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
    Some(record) => {
      if offset < 0 || offset + size > record.data.length() {
        raise @hal.HalError::failed("read of \{size} bytes at \{offset}")
      }
      Bytes::from_array(record.data[offset:offset + size])
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture(self, descriptor) -> @types.TextureId raise @hal.HalError {
  let id = pack_key(self.textures.insert(make_texture(descriptor)))
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(self, id, descriptor) -> Unit raise @hal.HalError {
  if slot_get(self.textures, id.raw()) is Some(_) {
    raise @hal.HalError::failed("memory: texture \{id.raw()} already exists")
  }
  match self.surface_textures.get(id.raw()) {
    Some(record) if !record.destroyed =>
      raise @hal.HalError::failed("memory: texture \{id.raw()} is still in use")
    _ => ()
  }
  self.surface_textures[id.raw()] = make_texture(descriptor)
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) {
  match slot_get(self.textures, id.raw()) {
    Some(record) => record.destroyed = true
    None =>
      match self.surface_textures.get(id.raw()) {
        Some(record) => record.destroyed = true
        None => ()
      }
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture_view(
  self,
  texture,
  descriptor,
) -> @types.TextureViewId raise @hal.HalError {
  if self.texture_record(texture.raw()) is None {
    raise @hal.HalError::missing("texture \{texture.raw()}")
  }
  let id = pack_key(self.views.insert(descriptor))
  @types.TextureViewId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_sampler(self, descriptor) -> @types.SamplerId raise @hal.HalError {
  let id = pack_key(self.samplers.insert(descriptor))
  @types.SamplerId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  let enabled = features.unwrap_or(self.features)
  let msgs : Array[@types.CompilationMessage] = match descriptor.code {
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          [
            @types.CompilationMessage::new(
              message=e.message,
              kind=@types.CompilationMessageType::Error,
              line_num=e.line,
              line_pos=e.column,
            ),
          ]
        Ok(shader) =>
          match
            @valid.validate(shader, capabilities={
              f16: enabled.contains(@types.ShaderF16),
              f64: false,
              int64: false,
              push_constant: true,
              clip_distances: enabled.contains(@types.ClipDistances),
              dual_source_blending: enabled.contains(@types.DualSourceBlending),
              subgroups: enabled.contains(@types.Subgroups),
            }) {
            Err(e) =>
              [
                @types.CompilationMessage::new(
                  message=e.message,
                  kind=@types.CompilationMessageType::Error,
                ),
              ]
            Ok(_) => []
          }
      }
    @types.ShaderSource::SpirV(_) => []
  }
  let id = pack_key(self.shader_modules.insert({ descriptor, messages: msgs, }))
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  let id = pack_key(self.bind_group_layouts.insert(descriptor))
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  let id = pack_key(self.bind_groups.insert(descriptor))
  @types.BindGroupId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  let id = pack_key(self.pipeline_layouts.insert(descriptor))
  @types.PipelineLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  let id = pack_key(self.render_pipelines.insert(descriptor))
  @types.RenderPipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  let id = pack_key(self.compute_pipelines.insert(descriptor))
  @types.ComputePipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, descriptor) -> @types.QuerySetId raise @hal.HalError {
  let id = pack_key(self.query_sets.insert(descriptor))
  @types.QuerySetId::from_raw(id)
}

///|
/// This backend has no shader compiler, so it has nothing to say about a
/// module. A backend that compiles WGSL reports its diagnostics here.
pub impl @hal.Hal for Backend with fn compilation_info(self, id) -> Array[
  @types.CompilationMessage,
] {
  match slot_get(self.shader_modules, id.raw()) {
    Some(rec) => rec.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  let id = pack_key(self.external_textures.insert(descriptor))
  @types.ExternalTextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(self, id) {
  match unpack_key(id.raw()) {
    Some(key) => self.external_textures.remove(key) |> ignore
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_texture(
  self,
  id,
  origin,
  extent,
  mip_level,
  data,
) -> Unit raise @hal.HalError {
  match self.texture_record(id.raw()) {
    None => raise @hal.HalError::missing("texture \{id.raw()}")
    Some(record) => write_texels(record, origin, extent, mip_level, data)
  }
}

///|
pub impl @hal.Hal for Backend with fn read_texture(
  self,
  id,
  origin,
  extent,
  mip_level,
) -> Bytes raise @hal.HalError {
  match self.texture_record(id.raw()) {
    None => raise @hal.HalError::missing("texture \{id.raw()}")
    Some(record) =>
      Bytes::from_array(read_texels(record, origin, extent, mip_level))
  }
}
