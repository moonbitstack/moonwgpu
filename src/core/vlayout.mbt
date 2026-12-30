// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The rules one `GPUBindGroupLayoutEntry` must satisfy.
/// https://www.w3.org/TR/webgpu/#bind-group-layout-creation
fn validate_bind_group_layout_entry(
  entry : @types.BindGroupLayoutEntry,
  limits : @types.Limits,
  features : @types.Features,
) -> Unit raise Refused {
  require_int(
    entry.binding >= 0 && entry.binding < limits.max_bindings_per_bind_group,
    @types.InvalidBindGroupLayout,
    "descriptor.entries.binding",
    limits.max_bindings_per_bind_group - 1,
    entry.binding,
  )
  require(
    !entry.visibility.is_empty(),
    @types.InvalidBindGroupLayout,
    "descriptor.entries.visibility",
    "at least one stage",
    "none",
  )
  match entry.kind {
    Buffer(layout) => {
      let maximum = match layout.kind {
        Uniform => limits.max_uniform_buffer_binding_size
        Storage | ReadOnlyStorage => limits.max_storage_buffer_binding_size
      }
      match layout.min_binding_size {
        Some(size) => {
          require_int(
            size > 0,
            @types.InvalidBindGroupLayout,
            "descriptor.entries.buffer.minBindingSize",
            1,
            size,
          )
          require_int(
            size <= maximum,
            @types.LimitExceeded,
            "descriptor.entries.buffer.minBindingSize",
            maximum,
            size,
          )
        }
        None => ()
      }
    }
    Sampler(_) => ()
    Texture(layout) => {
      if layout.sample_type == @types.SampleType::Depth {
        require(
          layout.view_dimension == @types.TextureViewDimension::D2 ||
          layout.view_dimension == @types.TextureViewDimension::D2Array ||
          layout.view_dimension == @types.TextureViewDimension::Cube ||
          layout.view_dimension == @types.TextureViewDimension::CubeArray,
          @types.InvalidBindGroupLayout,
          "descriptor.entries.texture.viewDimension",
          "2d, 2d-array, cube or cube-array for a depth sample type",
          "another dimension",
        )
      }
      if layout.multisampled {
        require(
          layout.view_dimension == @types.TextureViewDimension::D2,
          @types.InvalidBindGroupLayout,
          "descriptor.entries.texture.viewDimension",
          "2d for a multisampled binding",
          "another dimension",
        )
      }
    }
    StorageTexture(layout) => {
      let info = layout.format.info()
      let bgra_storage = layout.format == @types.TextureFormat::Bgra8unorm &&
        layout.access == @types.StorageTextureAccess::WriteOnly &&
        features.contains(@types.Bgra8unormStorage)
      let supported = bgra_storage ||
        (match layout.access {
          WriteOnly =>
            info.storage == @types.StorageAccess::WriteOnly ||
            info.storage == @types.StorageAccess::Both
          ReadOnly =>
            info.storage == @types.StorageAccess::ReadOnly ||
            info.storage == @types.StorageAccess::Both
          ReadWrite => info.storage == @types.StorageAccess::Both
        })
      require(
        supported,
        @types.InvalidBindGroupLayout,
        "descriptor.entries.storageTexture.format",
        "a format with that storage access",
        layout.format.name(),
      )
    }
  }
  match entry.count {
    Some(count) =>
      require_int(
        count >= 1,
        @types.InvalidBindGroupLayout,
        "descriptor.entries.count",
        1,
        count,
      )
    None => ()
  }
}

///|
/// The rules a whole bind group layout must satisfy.
pub fn validate_bind_group_layout_descriptor(
  descriptor : @types.BindGroupLayoutDescriptor,
  limits : @types.Limits,
  features~ : @types.Features = @types.Features::none(),
) -> Unit raise Refused {
  BindGroupLayoutState::new(descriptor, limits, features~) |> ignore
}

///|
// Reuse the index built during validation for every group and submission.
fn BindGroupLayoutState::new(
  descriptor : @types.BindGroupLayoutDescriptor,
  limits : @types.Limits,
  features~ : @types.Features = @types.Features::none(),
) -> BindGroupLayoutState raise Refused {
  let kinds = Map([])
  for entry in descriptor.entries {
    validate_bind_group_layout_entry(entry, limits, features)
    require(
      kinds.get(entry.binding) is None,
      @types.InvalidBindGroupLayout,
      "descriptor.entries.binding",
      "a binding index used once",
      entry.binding.to_string(),
    )
    kinds[entry.binding] = entry.kind
  }
  { descriptor, kinds, }
}

///|
/// The rules a pipeline layout must satisfy.
pub fn validate_pipeline_layout_descriptor(
  descriptor : @types.PipelineLayoutDescriptor,
  limits : @types.Limits,
) -> Unit raise Refused {
  require_int(
    descriptor.bind_group_layouts.length() <= limits.max_bind_groups,
    @types.LimitExceeded,
    "descriptor.bindGroupLayouts",
    limits.max_bind_groups,
    descriptor.bind_group_layouts.length(),
  )
}

///|
/// The rules a bind group must satisfy against its layout.
/// https://www.w3.org/TR/webgpu/#bind-group-creation
pub fn validate_bind_group_descriptor(
  descriptor : @types.BindGroupDescriptor,
  layout : BindGroupLayoutState,
  buffers : Map[UInt64, BufferState],
  views : Map[UInt64, ViewState],
  textures : Map[UInt64, TextureState],
  samplers : Map[UInt64, SamplerState],
  limits : @types.Limits,
  features~ : @types.Features = @types.Features::none(),
) -> Unit raise Refused {
  let supplied = Map([])
  for entry in descriptor.entries {
    require(
      supplied.get(entry.binding) is None,
      @types.InvalidBindGroup,
      "descriptor.entries.binding",
      "a binding index used once",
      entry.binding.to_string(),
    )
    supplied[entry.binding] = true
    let wanted = match layout.kinds.get(entry.binding) {
      Some(wanted) => wanted
      None =>
        raise invalid(
          @types.InvalidBindGroup,
          "descriptor.entries.binding",
          "a binding the layout declares",
          entry.binding.to_string(),
        )
    }
    match (wanted, entry.resource) {
      (Buffer(layout), Buffer(binding)) =>
        validate_buffer_binding(binding, layout, buffers, limits)
      (Sampler(layout), Sampler(id)) =>
        validate_sampler_binding(id, layout, samplers)
      (Texture(layout), TextureView(id)) =>
        validate_texture_binding(id, layout, views, textures, features)
      (StorageTexture(layout), TextureView(id)) =>
        validate_storage_texture_binding(id, layout, views, textures, features)
      _ =>
        raise invalid(
          @types.InvalidBindGroup,
          "descriptor.entries.resource",
          "the resource kind the layout declares",
          "another kind",
        )
    }
  }
  // Each supplied binding is unique and declared. Only a short group needs
  // another pass to identify the missing binding.
  if supplied.length() == layout.kinds.length() {
    return
  }
  for binding, _ in layout.kinds {
    require(
      supplied.get(binding) is Some(_),
      @types.InvalidBindGroup,
      "descriptor.entries.binding",
      "an entry for every binding of the layout",
      binding.to_string(),
    )
  }
}

///|
/// One buffer binding against one layout entry.
fn validate_buffer_binding(
  binding : @types.BufferBinding,
  layout : @types.BufferBindingLayout,
  buffers : Map[UInt64, BufferState],
  limits : @types.Limits,
) -> Unit raise Refused {
  let state = match buffers.get(binding.buffer.raw()) {
    Some(state) => state
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource.buffer",
        "a live buffer",
        binding.buffer.raw().to_string(),
      )
  }
  require(
    !state.destroyed,
    @types.InvalidResource,
    "descriptor.entries.resource.buffer",
    "a live buffer",
    "a destroyed buffer",
  )
  let (alignment, usage, maximum) = match layout.kind {
    Uniform =>
      (
        limits.min_uniform_buffer_offset_alignment,
        @types.BufferUsages::uniform(),
        limits.max_uniform_buffer_binding_size,
      )
    Storage =>
      (
        limits.min_storage_buffer_offset_alignment,
        @types.BufferUsages::storage(),
        limits.max_storage_buffer_binding_size,
      )
    ReadOnlyStorage =>
      (
        limits.min_storage_buffer_offset_alignment,
        @types.BufferUsages::storage(),
        limits.max_storage_buffer_binding_size,
      )
  }
  require_same(
    0,
    binding.offset % alignment,
    @types.InvalidAlignment,
    "descriptor.entries.resource.offset",
  )
  require(
    state.descriptor.usage.contains(usage),
    @types.InvalidBufferUsage,
    "descriptor.entries.resource.buffer",
    "a buffer with the layout's usage",
    describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
  )
  let size = match binding.size {
    Some(size) => size
    None => state.descriptor.size - binding.offset
  }
  require_int(
    size >= 0,
    @types.InvalidCopyRange,
    "descriptor.entries.resource.size",
    0,
    size,
  )
  require_int(
    binding.offset + size <= state.descriptor.size,
    @types.InvalidCopyRange,
    "descriptor.entries.resource.offset + size",
    state.descriptor.size,
    binding.offset + size,
  )
  require_int(
    size <= maximum,
    @types.LimitExceeded,
    "descriptor.entries.resource.size",
    maximum,
    size,
  )
  match layout.min_binding_size {
    Some(minimum) =>
      require_int(
        size >= minimum,
        @types.InvalidBindGroup,
        "descriptor.entries.resource.size",
        minimum,
        size,
      )
    None => ()
  }
}
