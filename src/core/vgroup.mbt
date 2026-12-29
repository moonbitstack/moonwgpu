// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// One sampler binding against one layout entry.
fn validate_sampler_binding(
  id : @types.SamplerId,
  layout : @types.SamplerBindingLayout,
  samplers : Map[UInt64, SamplerState],
) -> Unit raise Refused {
  let state = match samplers.get(id.raw()) {
    Some(state) => state
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource",
        "a live sampler",
        id.raw().to_string(),
      )
  }
  match layout.kind {
    @types.SamplerBindingType::Filtering =>
      require(
        state.filtering,
        @types.InvalidBindGroup,
        "descriptor.entries.resource",
        "a filtering sampler",
        "a non-filtering sampler",
      )
    @types.SamplerBindingType::NonFiltering =>
      require(
        !state.filtering,
        @types.InvalidBindGroup,
        "descriptor.entries.resource",
        "a non-filtering sampler",
        "a filtering sampler",
      )
    @types.SamplerBindingType::Comparison =>
      require(
        state.comparison,
        @types.InvalidBindGroup,
        "descriptor.entries.resource",
        "a comparison sampler",
        "a sampler without a compare function",
      )
  }
}

///|
/// One sampled texture binding against one layout entry.
fn validate_texture_binding(
  id : @types.TextureViewId,
  layout : @types.TextureBindingLayout,
  views : Map[UInt64, ViewState],
  textures : Map[UInt64, TextureState],
  features : @types.Features,
) -> Unit raise Refused {
  let view = match views.get(id.raw()) {
    Some(view) => view
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource",
        "a live texture view",
        id.raw().to_string(),
      )
  }
  let texture = match textures.get(view.texture.raw()) {
    Some(texture) => texture
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource",
        "a view of a live texture",
        view.texture.raw().to_string(),
      )
  }
  require(
    texture.descriptor.usage.contains(@types.TextureUsages::texture_binding()),
    @types.InvalidTextureUsage,
    "descriptor.entries.resource",
    "a texture with TEXTURE_BINDING",
    describe_usages(texture.descriptor.usage.bits(), texture_usage_names()),
  )
  let sample_type = view.format.info().sample_type
  let f32_filterable = is_float32_format(view.format) &&
    features.contains(@types.Float32Filterable)
  let compatible = match layout.sample_type {
    @types.SampleType::Float =>
      sample_type == @types.SampleType::Float || f32_filterable
    @types.SampleType::UnfilterableFloat =>
      sample_type == @types.SampleType::Float ||
      sample_type == @types.SampleType::UnfilterableFloat
    @types.SampleType::Uint => sample_type == @types.SampleType::Uint
    @types.SampleType::Sint => sample_type == @types.SampleType::Sint
    @types.SampleType::Depth => sample_type == @types.SampleType::Depth
  }
  require(
    compatible,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    "a view whose sample type the layout declares",
    view.format.name(),
  )
  require(
    view.dimension == layout.view_dimension,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    "the layout's view dimension",
    "another dimension",
  )
  require(
    (texture.descriptor.sample_count > 1) == layout.multisampled,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    "a texture whose sample count matches multisampled",
    texture.descriptor.sample_count.to_string(),
  )
}

///|
/// One storage texture binding against one layout entry.
fn validate_storage_texture_binding(
  id : @types.TextureViewId,
  layout : @types.StorageTextureBindingLayout,
  views : Map[UInt64, ViewState],
  textures : Map[UInt64, TextureState],
  features : @types.Features,
) -> Unit raise Refused {
  let view = match views.get(id.raw()) {
    Some(view) => view
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource",
        "a live texture view",
        id.raw().to_string(),
      )
  }
  let texture = match textures.get(view.texture.raw()) {
    Some(texture) => texture
    None =>
      raise invalid(
        @types.InvalidResource,
        "descriptor.entries.resource",
        "a view of a live texture",
        view.texture.raw().to_string(),
      )
  }
  require(
    texture.descriptor.usage.contains(@types.TextureUsages::storage_binding()),
    @types.InvalidTextureUsage,
    "descriptor.entries.resource",
    "a texture with STORAGE_BINDING",
    describe_usages(texture.descriptor.usage.bits(), texture_usage_names()),
  )
  require(
    view.format == layout.format,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    layout.format.name(),
    view.format.name(),
  )
  require(
    view.dimension == layout.view_dimension,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    "the layout's view dimension",
    "another dimension",
  )
  let info = view.format.info()
  let bgra_storage = view.format == @types.TextureFormat::Bgra8unorm &&
    layout.access == @types.StorageTextureAccess::WriteOnly &&
    features.contains(@types.Bgra8unormStorage)
  let supported = bgra_storage ||
    (match layout.access {
      @types.StorageTextureAccess::WriteOnly =>
        info.storage == @types.StorageAccess::WriteOnly ||
        info.storage == @types.StorageAccess::Both
      @types.StorageTextureAccess::ReadOnly =>
        info.storage == @types.StorageAccess::ReadOnly ||
        info.storage == @types.StorageAccess::Both
      @types.StorageTextureAccess::ReadWrite =>
        info.storage == @types.StorageAccess::Both
    })
  require(
    supported,
    @types.InvalidBindGroup,
    "descriptor.entries.resource",
    "a format with that storage access",
    view.format.name(),
  )
}
