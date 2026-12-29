// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn Backend::submit_render_pass(
  self : Backend,
  pass : @types.RenderPassCommand,
) -> Unit raise @hal.HalError {
  let pass_handle = mtl_render_pass_create()
  if pass_handle == 0L {
    raise @hal.HalError::failed(last_mtl_error())
  }
  let mut pass_alive = true
  errdefer (if pass_alive { mtl_render_pass_destroy(pass_handle) })
  match pass.occlusion_query_set {
    Some(qs_id) => {
      let qs = self.query_set(qs_id)
      if mtl_render_pass_set_occlusion(pass_handle, qs.handle) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  match pass.timestamp_writes {
    Some(ts) => {
      let qs = self.query_set(ts.query_set)
      let begin_idx = ts.beginning_of_pass_write_index.unwrap_or(-1)
      let end_idx = ts.end_of_pass_write_index.unwrap_or(-1)
      if mtl_render_pass_set_timestamps(
          pass_handle,
          qs.handle,
          begin_idx,
          end_idx,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  let mut width = 0
  let mut height = 0
  for index, attachment in pass.color_attachments {
    let view = self.view(attachment.view)
    let texture = self.texture_for_view(attachment.view)
    if index == 0 {
      let size = texture.descriptor.size.physical_size(
        mip_level=view.descriptor.base_mip_level,
        format=texture.descriptor.format,
      )
      width = size.width
      height = size.height
    }
    let (resolve_handle, resolve_level, resolve_slice) = match
      attachment.resolve_target {
      Some(target) => {
        let resolve = self.view(target)
        self.texture_for_view(target) |> ignore
        (resolve.handle, 0UL, 0UL)
      }
      None => (0L, 0UL, 0UL)
    }
    let load_action = match attachment.load_op {
      @types.LoadOp::Clear => 2
      @types.LoadOp::Load => 1
    }
    let store_action = match attachment.store {
      @types.StoreOp::Store => 1
      @types.StoreOp::Discard => 0
    }
    if mtl_render_pass_set_color(
        pass_handle,
        index,
        view.handle,
        0UL,
        0UL,
        load_action,
        store_action,
        attachment.clear_value.r,
        attachment.clear_value.g,
        attachment.clear_value.b,
        attachment.clear_value.a,
        resolve_handle,
        resolve_level,
        resolve_slice,
      ) ==
      0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
  }
  match pass.depth_stencil_attachment {
    Some(attachment) => {
      let view = self.view(attachment.view)
      let texture = self.texture_for_view(attachment.view)
      if pass.color_attachments.is_empty() {
        let size = texture.descriptor.size.physical_size(
          mip_level=view.descriptor.base_mip_level,
          format=texture.descriptor.format,
        )
        width = size.width
        height = size.height
      }
      let aspect = texture.descriptor.format.info().aspect
      let has_depth = aspect == @types.FormatAspect::DepthOnly ||
        aspect == @types.FormatAspect::DepthStencil
      let has_stencil = aspect == @types.FormatAspect::StencilOnly ||
        aspect == @types.FormatAspect::DepthStencil
      let depth_load = match attachment.depth_load_op {
        @types.LoadOp::Clear => 2
        @types.LoadOp::Load => 1
      }
      let depth_store = match attachment.depth_store {
        @types.StoreOp::Store => 1
        @types.StoreOp::Discard => 0
      }
      let stencil_load = match attachment.stencil_load_op {
        @types.LoadOp::Clear => 2
        @types.LoadOp::Load => 1
      }
      let stencil_store = match attachment.stencil_store {
        @types.StoreOp::Store => 1
        @types.StoreOp::Discard => 0
      }
      if mtl_render_pass_set_depth(
          pass_handle,
          view.handle,
          0UL,
          0UL,
          if has_depth {
            1
          } else {
            0
          },
          if has_stencil {
            1
          } else {
            0
          },
          depth_load,
          depth_store,
          attachment.depth_clear_value,
          stencil_load,
          stencil_store,
          attachment.stencil_clear_value,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  if mtl_render_begin(
      self.queue,
      pass_handle,
      width.reinterpret_as_uint().to_uint64(),
      height.reinterpret_as_uint().to_uint64(),
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  pass_alive = false
  let state : RenderEncodingState = {
    pipeline: None,
    bound_groups: Map([]),
    bindings_dirty: false,
    immediates: FixedArray::make(128, b'\x00'),
    immediates_len: 0,
    immediates_dirty: false,
    index_buffer: None,
    index_format: @types.IndexFormat::Uint16,
    index_offset: 0UL,
  }
  for command in pass.commands {
    self.encode_render_command(command, state)
  }
  if mtl_render_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
priv struct ComputeEncodingState {
  mut pipeline : ComputePipelineRecord?
  bound_groups : Map[Int32, @types.SetBindGroup]
  mut bindings_dirty : Bool
  immediates : FixedArray[Byte]
  mut immediates_len : Int32
  mut immediates_dirty : Bool
}

///|
fn Backend::flush_compute_bindings(
  self : Backend,
  state : ComputeEncodingState,
) -> Unit raise @hal.HalError {
  if state.immediates_dirty && state.immediates_len > 0 {
    let slice : Array[Byte] = []
    for i in 0..<state.immediates_len {
      slice.push(state.immediates[i])
    }
    let data = Bytes::from_array(slice)
    if mtl_compute_set_bytes(
        self.queue,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        mtl_immediates_slot.reinterpret_as_uint().to_uint64(),
      ) ==
      0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
    state.immediates_dirty = false
  }
  if !state.bindings_dirty {
    return
  }
  let pipeline = match state.pipeline {
    Some(pipeline) => pipeline
    None => return
  }
  let plan = pipeline.plan
  for _, group in state.bound_groups {
    let bind_group = match self.bind_groups.get(group.group.raw()) {
      Some(bind_group) => bind_group
      None =>
        raise @hal.HalError::missing("metal bind group \{group.group.raw()}")
    }
    let dyn_offsets = dynamic_offsets_map(
      plan,
      group.index,
      group.dynamic_offsets,
    )
    for entry in bind_group.entries {
      let key = binding_key(group.index, entry.binding)
      let vis = plan.visibilities
        .get(key)
        .unwrap_or(@types.ShaderStages::compute())
      if !vis.contains(@types.ShaderStages::compute()) {
        continue
      }
      match entry.resource {
        @types.BindingResource::Buffer(binding) =>
          match plan.buffer_slots.get(key) {
            Some(slot) => {
              let buffer = self.buffer(binding.buffer)
              let offset = (binding.offset +
                dyn_offsets.get(entry.binding).unwrap_or(0))
                .reinterpret_as_uint()
                .to_uint64()
              if mtl_compute_set_buffer(
                  self.queue,
                  buffer.handle,
                  offset,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::TextureView(view_id) =>
          match plan.texture_slots.get(key) {
            Some(slot) => {
              let view = self.view(view_id)
              self.texture_for_view(view_id) |> ignore
              if mtl_compute_set_texture(
                  self.queue,
                  view.handle,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::Sampler(sampler_id) =>
          match plan.sampler_slots.get(key) {
            Some(slot) => {
              let sampler = self.sampler(sampler_id)
              if mtl_compute_set_sampler(
                  self.queue,
                  sampler.handle,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
      }
    }
  }
  state.bindings_dirty = false
}
