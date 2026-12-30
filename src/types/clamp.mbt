// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Clamp every limit monotonically to `ceiling`.
pub fn Limits::clamp_to(self : Limits, ceiling : Limits) -> Limits {
  let lo = (a : Int32, b : Int32) => if a <= b { a } else { b }
  {
    max_texture_dimension_1d: lo(
      self.max_texture_dimension_1d,
      ceiling.max_texture_dimension_1d,
    ),
    max_texture_dimension_2d: lo(
      self.max_texture_dimension_2d,
      ceiling.max_texture_dimension_2d,
    ),
    max_texture_dimension_3d: lo(
      self.max_texture_dimension_3d,
      ceiling.max_texture_dimension_3d,
    ),
    max_texture_array_layers: lo(
      self.max_texture_array_layers,
      ceiling.max_texture_array_layers,
    ),
    max_bind_groups: lo(self.max_bind_groups, ceiling.max_bind_groups),
    max_bind_groups_plus_vertex_buffers: lo(
      self.max_bind_groups_plus_vertex_buffers,
      ceiling.max_bind_groups_plus_vertex_buffers,
    ),
    max_immediate_size: lo(self.max_immediate_size, ceiling.max_immediate_size),
    max_bindings_per_bind_group: lo(
      self.max_bindings_per_bind_group,
      ceiling.max_bindings_per_bind_group,
    ),
    max_dynamic_uniform_buffers_per_pipeline_layout: lo(
      self.max_dynamic_uniform_buffers_per_pipeline_layout,
      ceiling.max_dynamic_uniform_buffers_per_pipeline_layout,
    ),
    max_dynamic_storage_buffers_per_pipeline_layout: lo(
      self.max_dynamic_storage_buffers_per_pipeline_layout,
      ceiling.max_dynamic_storage_buffers_per_pipeline_layout,
    ),
    max_sampled_textures_per_shader_stage: lo(
      self.max_sampled_textures_per_shader_stage,
      ceiling.max_sampled_textures_per_shader_stage,
    ),
    max_samplers_per_shader_stage: lo(
      self.max_samplers_per_shader_stage,
      ceiling.max_samplers_per_shader_stage,
    ),
    max_storage_buffers_per_shader_stage: lo(
      self.max_storage_buffers_per_shader_stage,
      ceiling.max_storage_buffers_per_shader_stage,
    ),
    max_storage_buffers_in_vertex_stage: lo(
      self.max_storage_buffers_in_vertex_stage,
      ceiling.max_storage_buffers_in_vertex_stage,
    ),
    max_storage_buffers_in_fragment_stage: lo(
      self.max_storage_buffers_in_fragment_stage,
      ceiling.max_storage_buffers_in_fragment_stage,
    ),
    max_storage_textures_per_shader_stage: lo(
      self.max_storage_textures_per_shader_stage,
      ceiling.max_storage_textures_per_shader_stage,
    ),
    max_storage_textures_in_vertex_stage: lo(
      self.max_storage_textures_in_vertex_stage,
      ceiling.max_storage_textures_in_vertex_stage,
    ),
    max_storage_textures_in_fragment_stage: lo(
      self.max_storage_textures_in_fragment_stage,
      ceiling.max_storage_textures_in_fragment_stage,
    ),
    max_uniform_buffers_per_shader_stage: lo(
      self.max_uniform_buffers_per_shader_stage,
      ceiling.max_uniform_buffers_per_shader_stage,
    ),
    max_uniform_buffer_binding_size: lo(
      self.max_uniform_buffer_binding_size,
      ceiling.max_uniform_buffer_binding_size,
    ),
    max_storage_buffer_binding_size: lo(
      self.max_storage_buffer_binding_size,
      ceiling.max_storage_buffer_binding_size,
    ),
    min_uniform_buffer_offset_alignment: lo(
      self.min_uniform_buffer_offset_alignment,
      ceiling.min_uniform_buffer_offset_alignment,
    ),
    min_storage_buffer_offset_alignment: lo(
      self.min_storage_buffer_offset_alignment,
      ceiling.min_storage_buffer_offset_alignment,
    ),
    max_vertex_buffers: lo(self.max_vertex_buffers, ceiling.max_vertex_buffers),
    max_buffer_size: lo(self.max_buffer_size, ceiling.max_buffer_size),
    max_vertex_attributes: lo(
      self.max_vertex_attributes,
      ceiling.max_vertex_attributes,
    ),
    max_vertex_buffer_array_stride: lo(
      self.max_vertex_buffer_array_stride,
      ceiling.max_vertex_buffer_array_stride,
    ),
    max_inter_stage_shader_variables: lo(
      self.max_inter_stage_shader_variables,
      ceiling.max_inter_stage_shader_variables,
    ),
    max_color_attachments: lo(
      self.max_color_attachments,
      ceiling.max_color_attachments,
    ),
    max_color_attachment_bytes_per_sample: lo(
      self.max_color_attachment_bytes_per_sample,
      ceiling.max_color_attachment_bytes_per_sample,
    ),
    max_compute_workgroup_storage_size: lo(
      self.max_compute_workgroup_storage_size,
      ceiling.max_compute_workgroup_storage_size,
    ),
    max_compute_invocations_per_workgroup: lo(
      self.max_compute_invocations_per_workgroup,
      ceiling.max_compute_invocations_per_workgroup,
    ),
    max_compute_workgroup_size_x: lo(
      self.max_compute_workgroup_size_x,
      ceiling.max_compute_workgroup_size_x,
    ),
    max_compute_workgroup_size_y: lo(
      self.max_compute_workgroup_size_y,
      ceiling.max_compute_workgroup_size_y,
    ),
    max_compute_workgroup_size_z: lo(
      self.max_compute_workgroup_size_z,
      ceiling.max_compute_workgroup_size_z,
    ),
    max_compute_workgroups_per_dimension: lo(
      self.max_compute_workgroups_per_dimension,
      ceiling.max_compute_workgroups_per_dimension,
    ),
  }
}
