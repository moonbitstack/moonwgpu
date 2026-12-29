// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn dynamic_offsets_map(
  plan : MetalBindingPlan,
  group_index : Int32,
  dynamic_offsets : Array[Int32],
) -> Map[Int32, Int32] {
  let out : Map[Int32, Int32] = Map([])
  match plan.dynamic_bindings.get(group_index) {
    Some(bindings) =>
      for i, binding in bindings {
        if i < dynamic_offsets.length() {
          out[binding] = dynamic_offsets[i]
        }
      }
    None => ()
  }
  out
}

///|
fn Backend::flush_render_bindings(
  self : Backend,
  state : RenderEncodingState,
) -> Unit raise @hal.HalError {
  if state.immediates_dirty && state.immediates_len > 0 {
    let slice : Array[Byte] = []
    for i in 0..<state.immediates_len {
      slice.push(state.immediates[i])
    }
    let data = Bytes::from_array(slice)
    let slot = mtl_immediates_slot.reinterpret_as_uint().to_uint64()
    if mtl_render_set_bytes(
        self.queue,
        1,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        slot,
      ) ==
      0 ||
      mtl_render_set_bytes(
        self.queue,
        0,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        slot,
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
        .unwrap_or(
          @types.ShaderStages::vertex() | @types.ShaderStages::fragment(),
        )
      let for_vertex = vis.contains(@types.ShaderStages::vertex())
      let for_fragment = vis.contains(@types.ShaderStages::fragment())
      match entry.resource {
        @types.BindingResource::Buffer(binding) =>
          match plan.buffer_slots.get(key) {
            Some(slot) => {
              let buffer = self.buffer(binding.buffer)
              let offset = (binding.offset +
                dyn_offsets.get(entry.binding).unwrap_or(0))
                .reinterpret_as_uint()
                .to_uint64()
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_buffer(
                  self.queue,
                  1,
                  buffer.handle,
                  offset,
                  slot_u64,
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_buffer(
                  self.queue,
                  0,
                  buffer.handle,
                  offset,
                  slot_u64,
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
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_texture(self.queue, 1, view.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_texture(self.queue, 0, view.handle, slot_u64) ==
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
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_sampler(self.queue, 1, sampler.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_sampler(self.queue, 0, sampler.handle, slot_u64) ==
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

///|
fn write_immediates_bytes(
  staging : FixedArray[Byte],
  current_len : Int32,
  immediates : @types.SetImmediates,
) -> Int32 raise @hal.HalError {
  let end = immediates.range_offset + immediates.data.length()
  if immediates.range_offset < 0 || end > staging.length() {
    raise @hal.HalError::unsupported(
      "metal: immediates range \{immediates.range_offset}..\{end} exceeds 128 bytes",
    )
  }
  for i in 0..<immediates.data.length() {
    staging[immediates.range_offset + i] = immediates.data[i]
  }
  if end > current_len {
    end
  } else {
    current_len
  }
}

///|
fn Backend::encode_render_command(
  self : Backend,
  command : @types.RenderCommand,
  state : RenderEncodingState,
) -> Unit raise @hal.HalError {
  match command {
    @types.RenderCommand::SetPipeline(id) => {
      let pipeline = match self.render_pipelines.get(id.raw()) {
        Some(pipeline) => pipeline
        None =>
          raise @hal.HalError::missing("metal render pipeline \{id.raw()}")
      }
      if mtl_render_set_pipeline(self.queue, pipeline.handle) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      if mtl_render_set_depth_bias(
          self.queue,
          pipeline.bias_constant.to_double(),
          pipeline.bias_slope,
          pipeline.bias_clamp,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      state.pipeline = Some(pipeline)
      state.bindings_dirty = true
    }
    @types.RenderCommand::SetBindGroup(group) => {
      state.bound_groups[group.index] = group
      state.bindings_dirty = true
    }
    @types.RenderCommand::SetImmediates(imm) => {
      state.immediates_len = write_immediates_bytes(
        state.immediates,
        state.immediates_len,
        imm,
      )
      state.immediates_dirty = true
    }
    @types.RenderCommand::SetVertexBuffer(binding) => {
      let buffer = self.buffer(binding.buffer)
      if mtl_render_set_vertex_buffer(
          self.queue,
          buffer.handle,
          binding.offset.reinterpret_as_uint().to_uint64(),
          mtl_vertex_buffer_slot(binding.slot).reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::SetIndexBuffer(binding) => {
      let buffer = self.buffer(binding.buffer)
      state.index_buffer = Some(buffer.handle)
      state.index_format = binding.format
      state.index_offset = binding.offset.reinterpret_as_uint().to_uint64()
    }
    @types.RenderCommand::Draw(arguments) => {
      self.flush_render_bindings(state)
      if mtl_render_draw(
          self.queue,
          arguments.vertex_count.reinterpret_as_uint().to_uint64(),
          arguments.instance_count.reinterpret_as_uint().to_uint64(),
          arguments.first_vertex.reinterpret_as_uint().to_uint64(),
          arguments.first_instance.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndexed(arguments) => {
      self.flush_render_bindings(state)
      let index_buffer = match state.index_buffer {
        Some(handle) => handle
        None =>
          raise @hal.HalError::failed(
            "metal: drawIndexed without an index buffer",
          )
      }
      if mtl_render_draw_indexed(
          self.queue,
          arguments.index_count.reinterpret_as_uint().to_uint64(),
          arguments.instance_count.reinterpret_as_uint().to_uint64(),
          arguments.first_index.reinterpret_as_uint().to_uint64(),
          arguments.base_vertex,
          arguments.first_instance.reinterpret_as_uint().to_uint64(),
          index_buffer,
          mtl_index_type(state.index_format),
          state.index_offset,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndirect(indirect) => {
      self.flush_render_bindings(state)
      let buffer = self.buffer(indirect.buffer)
      if mtl_render_draw_indirect(
          self.queue,
          buffer.handle,
          indirect.offset.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndexedIndirect(indirect) => {
      self.flush_render_bindings(state)
      let buffer = self.buffer(indirect.buffer)
      let index_buffer = match state.index_buffer {
        Some(handle) => handle
        None =>
          raise @hal.HalError::failed(
            "metal: drawIndexedIndirect without an index buffer",
          )
      }
      if mtl_render_draw_indexed_indirect(
          self.queue,
          index_buffer,
          state.index_offset,
          mtl_index_type(state.index_format),
          buffer.handle,
          indirect.offset.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::SetViewport(viewport) =>
      if mtl_render_set_viewport(
          self.queue,
          viewport.x,
          viewport.y,
          viewport.width,
          viewport.height,
          viewport.min_depth,
          viewport.max_depth,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetScissorRect(rect) =>
      if mtl_render_set_scissor(
          self.queue,
          rect.x.reinterpret_as_uint().to_uint64(),
          rect.y.reinterpret_as_uint().to_uint64(),
          rect.width.reinterpret_as_uint().to_uint64(),
          rect.height.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetBlendConstant(color) =>
      if mtl_render_set_blend_color(
          self.queue,
          color.r,
          color.g,
          color.b,
          color.a,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetStencilReference(reference) =>
      if mtl_render_set_stencil_reference(self.queue, reference) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::BeginOcclusionQuery(query_index) =>
      if mtl_render_set_visibility_mode(
          self.queue,
          1,
          (query_index * 8).reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::EndOcclusionQuery =>
      if mtl_render_set_visibility_mode(self.queue, 0, 0UL) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::WriteTimestamp(wt) => {
      if !self.caps.supports_timestamp_draw {
        raise @hal.HalError::unsupported(
          "metal: per-draw render timestamp writes are not supported on this GPU; use pass timestamp_writes",
        )
      }
      let qs = self.query_set(wt.query_set)
      if mtl_render_write_timestamp(
          self.queue,
          qs.handle,
          wt.query_index.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::ExecuteBundles(bundles) =>
      for bundle in bundles {
        for inner in bundle.commands {
          self.encode_render_command(inner, state)
        }
      }
    @types.RenderCommand::InsertDebugMarker(_)
    | @types.RenderCommand::PushDebugGroup(_)
    | @types.RenderCommand::PopDebugGroup => ()
  }
}
