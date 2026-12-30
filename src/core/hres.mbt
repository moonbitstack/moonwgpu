// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Read back a range. A CPU mapping starts only after a successful read.
pub fn Hub::read_buffer(
  self : Hub,
  id : @types.BufferId,
  offset : Int32,
  size : Int32,
  map~ : Bool = false,
) -> Bytes raise Refused {
  self.ensure_alive()
  let state = if map { self.available_buffer(id) } else { self.buffer(id) }
  require_int(
    offset >= 0 && offset + size <= state.descriptor.size,
    @types.InvalidCopyRange,
    "mapOffset + mapSize",
    state.descriptor.size,
    offset + size,
  )
  let bytes = self.backend.read_buffer(id, offset, size) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  if map {
    state.mapped = true
  }
  bytes
}

///|
pub fn Hub::create_texture(
  self : Hub,
  descriptor : @types.TextureDescriptor,
) -> @types.TextureId raise Refused {
  self.ensure_alive()
  validate_texture_descriptor(descriptor, self.limits, self.features)
  let id = self.backend.create_texture(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.textures[id.raw()] = {
    descriptor,
    destroyed: false,
    surface_owned: false,
  }
  id
}

///|
/// Register a texture identity that a host surface already owns. The backend
/// adopts the same id, so views, bind groups and command validation agree on
/// one identity without creating a second native texture. Acquiring the same
/// frame again is a no-op.
pub fn Hub::adopt_surface_texture(
  self : Hub,
  id : @types.TextureId,
  descriptor : @types.TextureDescriptor,
) -> @types.TextureDescriptor raise Refused {
  self.ensure_alive()
  match self.textures.get(id.raw()) {
    Some(state) if state.surface_owned => state.descriptor
    Some(_) =>
      raise invalid(
        @types.InvalidResource,
        "surface.frame",
        "a newly acquired frame",
        id.raw().to_string(),
      )
    None => {
      validate_texture_descriptor(descriptor, self.limits, self.features)
      self.backend.adopt_texture(id, descriptor) catch {
        error => raise self.report(Refused::from_hal(error))
      }
      self.textures[id.raw()] = {
        descriptor,
        destroyed: false,
        surface_owned: true,
      }
      descriptor
    }
  }
}

///|
/// Forget every frame owned by a surface that is being unconfigured.
pub fn Hub::release_surface_textures(self : Hub) -> Unit {
  let ids : Array[UInt64] = []
  for key, state in self.textures {
    if state.surface_owned {
      ids.push(key)
    }
  }
  for id in ids {
    self.textures.remove(id)
    self.backend.destroy_texture(@types.TextureId::from_raw(id))
  }
}

///|
/// Validate that a frame is the live surface texture before presentation.
pub fn Hub::present_surface_texture(
  self : Hub,
  id : @types.TextureId,
) -> Unit raise Refused {
  self.ensure_alive()
  match self.textures.get(id.raw()) {
    Some(state) =>
      if state.surface_owned && !state.destroyed {
        ()
      } else {
        raise invalid(
          @types.InvalidResource,
          "texture",
          "the acquired surface frame",
          id.raw().to_string(),
        )
      }
    None =>
      raise invalid(
        @types.InvalidResource,
        "texture",
        "the acquired surface frame",
        id.raw().to_string(),
      )
  }
}

///|
/// Forget the validation state of a frame the surface has taken back.
pub fn Hub::retire_surface_texture(self : Hub, id : @types.TextureId) -> Unit {
  match self.textures.get(id.raw()) {
    Some(state) =>
      if state.surface_owned {
        self.textures.remove(id.raw())
        self.backend.destroy_texture(id)
      }
    None => ()
  }
}

///|
pub fn Hub::create_texture_view(
  self : Hub,
  texture : @types.TextureId,
  descriptor : @types.TextureViewDescriptor,
) -> @types.TextureViewId raise Refused {
  self.ensure_alive()
  let state = self.texture(texture)
  validate_texture_view_descriptor(state.descriptor, descriptor, self.features)
  let id = self.backend.create_texture_view(texture, descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  let format = match descriptor.format {
    Some(format) => format
    None => resolve_aspect_format(state.descriptor.format, descriptor.aspect)
  }
  let dimension = match descriptor.dimension {
    Some(dimension) => dimension
    None =>
      match state.descriptor.dimension {
        @types.TextureDimension::D1 => @types.TextureViewDimension::D1
        @types.TextureDimension::D3 => @types.TextureViewDimension::D3
        @types.TextureDimension::D2 =>
          if state.descriptor.size.depth_or_array_layers == 1 {
            @types.TextureViewDimension::D2
          } else {
            @types.TextureViewDimension::D2Array
          }
      }
  }
  let mip_level_count = match descriptor.mip_level_count {
    Some(count) => count
    None => state.descriptor.mip_level_count - descriptor.base_mip_level
  }
  let array_layer_count = match descriptor.array_layer_count {
    Some(count) => count
    None =>
      array_layer_count_of_texture(state.descriptor) -
      descriptor.base_array_layer
  }
  self.views[id.raw()] = {
    texture,
    format,
    dimension,
    aspect: descriptor.aspect,
    mip_level_count,
    array_layer_count,
    destroyed: false,
  }
  id
}

///|
pub fn Hub::create_sampler(
  self : Hub,
  descriptor : @types.SamplerDescriptor,
) -> @types.SamplerId raise Refused {
  self.ensure_alive()
  validate_sampler_descriptor(descriptor)
  let id = self.backend.create_sampler(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  let filtering = descriptor.mag_filter == @types.FilterMode::Linear ||
    descriptor.min_filter == @types.FilterMode::Linear ||
    descriptor.mipmap_filter == @types.FilterMode::Linear
  let comparison = match descriptor.compare {
    Some(_) => true
    None => false
  }
  self.samplers[id.raw()] = { descriptor, filtering, comparison, }
  id
}

///|
pub fn Hub::create_shader_module(
  self : Hub,
  descriptor : @types.ShaderModuleDescriptor,
) -> @types.ShaderModuleId raise Refused {
  self.ensure_alive()
  match descriptor.code {
    @types.Wgsl(text) =>
      require(
        !text.is_empty(),
        @types.InvalidShaderModule,
        "descriptor.code",
        "a non-empty module",
        "an empty string",
      )
    @types.SpirV(words) => {
      require(
        words.length() >= 4,
        @types.InvalidShaderModule,
        "descriptor.code",
        "at least one SPIR-V word",
        "fewer than four bytes",
      )
      require_int(
        words.length() % 4 == 0,
        @types.InvalidShaderModule,
        "descriptor.code",
        0,
        words.length() % 4,
      )
      let magic = words[0].to_int() |
        (words[1].to_int() << 8) |
        (words[2].to_int() << 16) |
        (words[3].to_int() << 24)
      require_int(
        magic == 0x07230203,
        @types.InvalidShaderModule,
        "descriptor.code, first word",
        0x07230203,
        magic,
      )
    }
  }
  let id = self.backend.create_shader_module(descriptor, features=self.features) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.shader_modules[id.raw()] = { descriptor, }
  id
}

///|
/// `getCompilationInfo`: what the backend's compiler said about a module.
///
/// A backend without a compiler reports no message, which the trait documents;
/// the module is then only as good as the caller's own checking.
/// https://www.w3.org/TR/webgpu/#dom-gpushadermodule-getcompilationinfo
pub fn Hub::compilation_info(
  self : Hub,
  id : @types.ShaderModuleId,
) -> @types.CompilationInfo raise Refused {
  self.ensure_alive()
  self.require_shader(id)
  { messages: self.backend.compilation_info(id), }
}

///|
pub fn Hub::create_bind_group_layout(
  self : Hub,
  descriptor : @types.BindGroupLayoutDescriptor,
) -> @types.BindGroupLayoutId raise Refused {
  self.ensure_alive()
  let layout = BindGroupLayoutState::new(
    descriptor,
    self.limits,
    features=self.features,
  )
  let id = self.backend.create_bind_group_layout(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.bind_group_layouts[id.raw()] = layout
  id
}
