// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub fn Hub::create_pipeline_layout(
  self : Hub,
  descriptor : @types.PipelineLayoutDescriptor,
) -> @types.PipelineLayoutId raise Refused {
  self.ensure_alive()
  validate_pipeline_layout_descriptor(descriptor, self.limits)
  for layout in descriptor.bind_group_layouts {
    require(
      self.bind_group_layouts.get(layout.raw()) is Some(_),
      @types.InvalidPipelineLayout,
      "descriptor.bindGroupLayouts",
      "layouts of this device",
      layout.raw().to_string(),
    )
  }
  let id = self.backend.create_pipeline_layout(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.pipeline_layouts[id.raw()] = { descriptor, }
  id
}

///|
pub fn Hub::create_bind_group(
  self : Hub,
  descriptor : @types.BindGroupDescriptor,
) -> @types.BindGroupId raise Refused {
  self.ensure_alive()
  let layout = match self.bind_group_layouts.get(descriptor.layout.raw()) {
    Some(layout) => layout
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.layout",
        "a layout of this device",
        descriptor.layout.raw().to_string(),
      )
  }
  validate_bind_group_descriptor(
    descriptor,
    layout,
    self.buffers,
    self.views,
    self.textures,
    self.samplers,
    self.limits,
    features=self.features,
  )
  let id = self.backend.create_bind_group(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.bind_groups[id.raw()] = { layout: descriptor.layout, descriptor, }
  id
}

///|
pub fn Hub::create_render_pipeline(
  self : Hub,
  descriptor : @types.RenderPipelineDescriptor,
) -> @types.RenderPipelineId raise Refused {
  self.ensure_alive()
  validate_render_pipeline_descriptor(
    descriptor,
    self.limits,
    features=self.features,
  )
  self.require_shader(descriptor.vertex.shader)
  match descriptor.fragment {
    Some(fragment) => self.require_shader(fragment.shader)
    None => ()
  }
  match descriptor.layout {
    Some(layout) => self.require_pipeline_layout(layout)
    None => ()
  }
  let id = self.backend.create_render_pipeline(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.render_pipelines[id.raw()] = descriptor
  id
}

///|
pub fn Hub::create_compute_pipeline(
  self : Hub,
  descriptor : @types.ComputePipelineDescriptor,
) -> @types.ComputePipelineId raise Refused {
  self.ensure_alive()
  validate_compute_pipeline_descriptor(descriptor, self.limits)
  self.require_shader(descriptor.shader)
  match descriptor.layout {
    Some(layout) => self.require_pipeline_layout(layout)
    None => ()
  }
  let id = self.backend.create_compute_pipeline(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.compute_pipelines[id.raw()] = descriptor
  id
}

///|
pub fn Hub::create_query_set(
  self : Hub,
  descriptor : @types.QuerySetDescriptor,
) -> @types.QuerySetId raise Refused {
  self.ensure_alive()
  require_int(
    descriptor.count > 0,
    @types.InvalidResource,
    "descriptor.count",
    1,
    descriptor.count,
  )
  if descriptor.kind == @types.QueryType::Timestamp {
    require(
      self.features.contains(@types.TimestampQuery),
      @types.MissingFeature,
      "descriptor.type",
      "timestamp-query",
      "feature disabled",
    )
  }
  let id = self.backend.create_query_set(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.query_sets[id.raw()] = descriptor
  id
}

///|
fn Hub::require_shader(
  self : Hub,
  id : @types.ShaderModuleId,
) -> Unit raise Refused {
  require(
    self.shader_modules.get(id.raw()) is Some(_),
    @types.InvalidResource,
    "shader",
    "a shader module of this device",
    id.raw().to_string(),
  )
}

///|
fn Hub::require_pipeline_layout(
  self : Hub,
  id : @types.PipelineLayoutId,
) -> Unit raise Refused {
  require(
    self.pipeline_layouts.get(id.raw()) is Some(_),
    @types.InvalidResource,
    "layout",
    "a pipeline layout of this device",
    id.raw().to_string(),
  )
}

///|
pub fn Hub::destroy_buffer(self : Hub, id : @types.BufferId) -> Unit {
  match self.buffers.get(id.raw()) {
    Some(state) => {
      state.destroyed = true
      state.mapped = false
      self.backend.destroy_buffer(id)
    }
    None => ()
  }
}

///|
pub fn Hub::destroy_texture(self : Hub, id : @types.TextureId) -> Unit {
  match self.textures.get(id.raw()) {
    Some(state) => {
      state.destroyed = true
      if !state.surface_owned {
        self.backend.destroy_texture(id)
      }
    }
    None => ()
  }
}

///|
/// A bind group layout this device made.
pub fn Hub::bind_group_layout(
  self : Hub,
  id : @types.BindGroupLayoutId,
) -> BindGroupLayoutState raise Refused {
  match self.bind_group_layouts.get(id.raw()) {
    Some(state) => state
    None =>
      raise invalid(
        @types.InvalidResource,
        "layout",
        "a bind group layout of this device",
        id.raw().to_string(),
      )
  }
}

///|
/// A pipeline layout this device made.
pub fn Hub::pipeline_layout(
  self : Hub,
  id : @types.PipelineLayoutId,
) -> PipelineLayoutState raise Refused {
  match self.pipeline_layouts.get(id.raw()) {
    Some(state) => state
    None =>
      raise invalid(
        @types.InvalidResource,
        "layout",
        "a pipeline layout of this device",
        id.raw().to_string(),
      )
  }
}

///|
/// The explicit layout a render pipeline was built with, if it had one.
pub fn Hub::render_pipeline_layout(
  self : Hub,
  id : @types.RenderPipelineId,
) -> @types.PipelineLayoutId? raise Refused {
  match self.render_pipelines.get(id.raw()) {
    Some(descriptor) => descriptor.layout
    None =>
      raise invalid(
        @types.InvalidResource,
        "pipeline",
        "a render pipeline of this device",
        id.raw().to_string(),
      )
  }
}

///|
/// The explicit layout a compute pipeline was built with, if it had one.
pub fn Hub::compute_pipeline_layout(
  self : Hub,
  id : @types.ComputePipelineId,
) -> @types.PipelineLayoutId? raise Refused {
  match self.compute_pipelines.get(id.raw()) {
    Some(descriptor) => descriptor.layout
    None =>
      raise invalid(
        @types.InvalidResource,
        "pipeline",
        "a compute pipeline of this device",
        id.raw().to_string(),
      )
  }
}

///|
/// Forget a query set.
pub fn Hub::destroy_query_set(self : Hub, id : @types.QuerySetId) -> Unit {
  self.query_sets.remove(id.raw()) |> ignore
}
