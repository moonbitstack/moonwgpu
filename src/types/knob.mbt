// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Which baseline limit table a device configuration starts from.
#derive(Eq, Debug)
pub(all) enum LimitsPreset {
  Compatibility
  WebGpu
}

///|
/// The concrete `Limits` represented by this preset.
pub fn LimitsPreset::limits(self : LimitsPreset) -> Limits {
  match self {
    Compatibility => Limits::compatibility()
    WebGpu => Limits::webgpu()
  }
}

///|
/// The `@moonknob.Origin` label for this preset.
pub fn LimitsPreset::origin(self : LimitsPreset) -> @moonknob.Origin {
  match self {
    Compatibility => @moonknob.Origin::Profile("compatibility")
    WebGpu => @moonknob.Origin::Preset
  }
}

///|
/// Merge two `Limits` values field-by-field using `@moonknob.Merge`.
pub fn Limits::merge(
  base : Limits,
  extra : Limits,
  merge~ : @moonknob.Merge = @moonknob.Merge::new(@moonknob.Wins::Extra),
  prefix~ : String = "limits",
) -> Limits {
  let k = (n : String) => @moonknob.Merge::scoped_name(prefix, n)
  let m = (n : String, a : Int32, b : Int32) => merge.pick(k(n), a, Some(b))
  {
    max_texture_dimension_1d: m(
      "maxTextureDimension1D",
      base.max_texture_dimension_1d,
      extra.max_texture_dimension_1d,
    ),
    max_texture_dimension_2d: m(
      "maxTextureDimension2D",
      base.max_texture_dimension_2d,
      extra.max_texture_dimension_2d,
    ),
    max_texture_dimension_3d: m(
      "maxTextureDimension3D",
      base.max_texture_dimension_3d,
      extra.max_texture_dimension_3d,
    ),
    max_texture_array_layers: m(
      "maxTextureArrayLayers",
      base.max_texture_array_layers,
      extra.max_texture_array_layers,
    ),
    max_bind_groups: m(
      "maxBindGroups",
      base.max_bind_groups,
      extra.max_bind_groups,
    ),
    max_bind_groups_plus_vertex_buffers: m(
      "maxBindGroupsPlusVertexBuffers",
      base.max_bind_groups_plus_vertex_buffers,
      extra.max_bind_groups_plus_vertex_buffers,
    ),
    max_immediate_size: m(
      "maxImmediateSize",
      base.max_immediate_size,
      extra.max_immediate_size,
    ),
    max_bindings_per_bind_group: m(
      "maxBindingsPerBindGroup",
      base.max_bindings_per_bind_group,
      extra.max_bindings_per_bind_group,
    ),
    max_dynamic_uniform_buffers_per_pipeline_layout: m(
      "maxDynamicUniformBuffersPerPipelineLayout",
      base.max_dynamic_uniform_buffers_per_pipeline_layout,
      extra.max_dynamic_uniform_buffers_per_pipeline_layout,
    ),
    max_dynamic_storage_buffers_per_pipeline_layout: m(
      "maxDynamicStorageBuffersPerPipelineLayout",
      base.max_dynamic_storage_buffers_per_pipeline_layout,
      extra.max_dynamic_storage_buffers_per_pipeline_layout,
    ),
    max_sampled_textures_per_shader_stage: m(
      "maxSampledTexturesPerShaderStage",
      base.max_sampled_textures_per_shader_stage,
      extra.max_sampled_textures_per_shader_stage,
    ),
    max_samplers_per_shader_stage: m(
      "maxSamplersPerShaderStage",
      base.max_samplers_per_shader_stage,
      extra.max_samplers_per_shader_stage,
    ),
    max_storage_buffers_per_shader_stage: m(
      "maxStorageBuffersPerShaderStage",
      base.max_storage_buffers_per_shader_stage,
      extra.max_storage_buffers_per_shader_stage,
    ),
    max_storage_buffers_in_vertex_stage: m(
      "maxStorageBuffersInVertexStage",
      base.max_storage_buffers_in_vertex_stage,
      extra.max_storage_buffers_in_vertex_stage,
    ),
    max_storage_buffers_in_fragment_stage: m(
      "maxStorageBuffersInFragmentStage",
      base.max_storage_buffers_in_fragment_stage,
      extra.max_storage_buffers_in_fragment_stage,
    ),
    max_storage_textures_per_shader_stage: m(
      "maxStorageTexturesPerShaderStage",
      base.max_storage_textures_per_shader_stage,
      extra.max_storage_textures_per_shader_stage,
    ),
    max_storage_textures_in_vertex_stage: m(
      "maxStorageTexturesInVertexStage",
      base.max_storage_textures_in_vertex_stage,
      extra.max_storage_textures_in_vertex_stage,
    ),
    max_storage_textures_in_fragment_stage: m(
      "maxStorageTexturesInFragmentStage",
      base.max_storage_textures_in_fragment_stage,
      extra.max_storage_textures_in_fragment_stage,
    ),
    max_uniform_buffers_per_shader_stage: m(
      "maxUniformBuffersPerShaderStage",
      base.max_uniform_buffers_per_shader_stage,
      extra.max_uniform_buffers_per_shader_stage,
    ),
    max_uniform_buffer_binding_size: m(
      "maxUniformBufferBindingSize",
      base.max_uniform_buffer_binding_size,
      extra.max_uniform_buffer_binding_size,
    ),
    max_storage_buffer_binding_size: m(
      "maxStorageBufferBindingSize",
      base.max_storage_buffer_binding_size,
      extra.max_storage_buffer_binding_size,
    ),
    min_uniform_buffer_offset_alignment: m(
      "minUniformBufferOffsetAlignment",
      base.min_uniform_buffer_offset_alignment,
      extra.min_uniform_buffer_offset_alignment,
    ),
    min_storage_buffer_offset_alignment: m(
      "minStorageBufferOffsetAlignment",
      base.min_storage_buffer_offset_alignment,
      extra.min_storage_buffer_offset_alignment,
    ),
    max_vertex_buffers: m(
      "maxVertexBuffers",
      base.max_vertex_buffers,
      extra.max_vertex_buffers,
    ),
    max_buffer_size: m(
      "maxBufferSize",
      base.max_buffer_size,
      extra.max_buffer_size,
    ),
    max_vertex_attributes: m(
      "maxVertexAttributes",
      base.max_vertex_attributes,
      extra.max_vertex_attributes,
    ),
    max_vertex_buffer_array_stride: m(
      "maxVertexBufferArrayStride",
      base.max_vertex_buffer_array_stride,
      extra.max_vertex_buffer_array_stride,
    ),
    max_inter_stage_shader_variables: m(
      "maxInterStageShaderVariables",
      base.max_inter_stage_shader_variables,
      extra.max_inter_stage_shader_variables,
    ),
    max_color_attachments: m(
      "maxColorAttachments",
      base.max_color_attachments,
      extra.max_color_attachments,
    ),
    max_color_attachment_bytes_per_sample: m(
      "maxColorAttachmentBytesPerSample",
      base.max_color_attachment_bytes_per_sample,
      extra.max_color_attachment_bytes_per_sample,
    ),
    max_compute_workgroup_storage_size: m(
      "maxComputeWorkgroupStorageSize",
      base.max_compute_workgroup_storage_size,
      extra.max_compute_workgroup_storage_size,
    ),
    max_compute_invocations_per_workgroup: m(
      "maxComputeInvocationsPerWorkgroup",
      base.max_compute_invocations_per_workgroup,
      extra.max_compute_invocations_per_workgroup,
    ),
    max_compute_workgroup_size_x: m(
      "maxComputeWorkgroupSizeX",
      base.max_compute_workgroup_size_x,
      extra.max_compute_workgroup_size_x,
    ),
    max_compute_workgroup_size_y: m(
      "maxComputeWorkgroupSizeY",
      base.max_compute_workgroup_size_y,
      extra.max_compute_workgroup_size_y,
    ),
    max_compute_workgroup_size_z: m(
      "maxComputeWorkgroupSizeZ",
      base.max_compute_workgroup_size_z,
      extra.max_compute_workgroup_size_z,
    ),
    max_compute_workgroups_per_dimension: m(
      "maxComputeWorkgroupsPerDimension",
      base.max_compute_workgroups_per_dimension,
      extra.max_compute_workgroups_per_dimension,
    ),
  }
}

///|
pub impl @moonknob.Mergeable for Limits with fn merge_into(
  self,
  other,
  merge,
  prefix,
) {
  Limits::merge(self, other, merge~, prefix~)
}

///|
/// Resolve limits across `Compatibility < WebGpu < Config < Flat` using `@moonknob`.
pub fn Limits::resolve(
  preset~ : LimitsPreset = LimitsPreset::WebGpu,
  config? : Limits,
  flat? : Limits,
  wins~ : @moonknob.Wins = @moonknob.Wins::Extra,
) -> (Limits, @moonknob.Provenance) {
  let chain = @moonknob.Chain::of(preset.limits(), origin=preset.origin())
  let chain = match config {
    Some(cfg) =>
      chain.layer(@moonknob.Origin::Record("config"), (base, merge, prov) => {
        prov.record("limits.config", @moonknob.Origin::Record("config"), "set")
        Limits::merge(base, cfg, merge~)
      })
    None => chain
  }
  let chain = match flat {
    Some(ov) =>
      chain.layer(@moonknob.Origin::Flat(param="flat", loc="Limits::resolve"), (
        base,
        merge,
        prov,
      ) => {
        prov.record(
          "limits.flat",
          @moonknob.Origin::Flat(param="flat", loc="Limits::resolve"),
          "set",
        )
        Limits::merge(base, ov, merge~)
      })
    None => chain
  }
  chain.settle(wins~, site="moonwgpu.limits")
}

///|
/// Resolve limits and check them against `adapter_limits`, returning the first
/// `(name, have, want)` violation when the request exceeds the adapter ceiling.
pub fn Limits::resolve_checked(
  adapter_limits : Limits,
  preset~ : LimitsPreset = LimitsPreset::WebGpu,
  config? : Limits,
  flat? : Limits,
  wins~ : @moonknob.Wins = @moonknob.Wins::Extra,
) -> Result[(Limits, @moonknob.Provenance), (String, Int32, Int32)] {
  let (resolved, prov) = Limits::resolve(preset~, config?, flat?, wins~)
  match adapter_limits.exceeds(resolved) {
    Some(violation) => Err(violation)
    None => Ok((resolved, prov))
  }
}
