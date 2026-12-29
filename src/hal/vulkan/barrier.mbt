// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn Backend::compute_pass(
  self : Backend,
  pass : @types.ComputePassCommand,
) -> Unit raise @hal.HalError {
  self.plan_bindings(compute_groups(pass.commands))
  vk_begin_compute(self.device)
  for command in pass.commands {
    self.compute_command(command)
  }
  vk_end_compute(self.device)
  vk_barrier_memory(self.device)
}

///|
fn Backend::render_command(
  self : Backend,
  command : @types.RenderCommand,
  occlusion : Int64,
) -> Unit raise @hal.HalError {
  match command {
    @types.RenderCommand::SetPipeline(id) => {
      let record = self.pipeline(id.raw())
      vk_bind_pipeline(self.device, record.handle)
    }
    @types.RenderCommand::SetBindGroup(group) => self.bind_group(group, false)
    @types.RenderCommand::SetImmediates(immediates) =>
      vk_push_constants(
        self.device,
        immediates.range_offset,
        immediates.data,
        immediates.data.length(),
        0,
      )
    @types.RenderCommand::SetVertexBuffer(buffer) => {
      let record = self.buffer(buffer.buffer)
      vk_vertex_buffer(self.device, buffer.slot, record.handle, buffer.offset)
    }
    @types.RenderCommand::SetIndexBuffer(buffer) => {
      let record = self.buffer(buffer.buffer)
      vk_index_buffer(
        self.device,
        record.handle,
        buffer.offset,
        index_format_code(buffer.format),
      )
    }
    @types.RenderCommand::Draw(arguments) =>
      vk_draw(
        self.device,
        arguments.vertex_count,
        arguments.instance_count,
        arguments.first_vertex,
        arguments.first_instance,
      )
    @types.RenderCommand::DrawIndexed(arguments) =>
      vk_draw_indexed(
        self.device,
        arguments.index_count,
        arguments.instance_count,
        arguments.first_index,
        arguments.base_vertex,
        arguments.first_instance,
      )
    @types.RenderCommand::DrawIndirect(indirect) => {
      let record = self.buffer(indirect.buffer)
      vk_draw_indirect(self.device, record.handle, indirect.offset, 0)
    }
    @types.RenderCommand::DrawIndexedIndirect(indirect) => {
      let record = self.buffer(indirect.buffer)
      vk_draw_indirect(self.device, record.handle, indirect.offset, 1)
    }
    @types.RenderCommand::SetViewport(viewport) =>
      // A viewport given from the top edge, flipped the same way the default
      // one is.
      vk_viewport(
        self.device,
        viewport.x,
        viewport.y + viewport.height,
        viewport.width,
        -viewport.height,
        viewport.min_depth,
        viewport.max_depth,
      )
    @types.RenderCommand::SetScissorRect(rect) =>
      vk_scissor(self.device, rect.x, rect.y, rect.width, rect.height)
    @types.RenderCommand::SetBlendConstant(color) =>
      vk_blend_constants(self.device, color.r, color.g, color.b, color.a)
    @types.RenderCommand::SetStencilReference(reference) =>
      vk_stencil_reference(self.device, reference)
    @types.RenderCommand::BeginOcclusionQuery(index) =>
      if occlusion != 0L {
        vk_begin_query(self.device, occlusion, index)
      }
    @types.RenderCommand::EndOcclusionQuery =>
      if occlusion != 0L {
        vk_end_query(self.device, occlusion, 0)
      }
    @types.RenderCommand::WriteTimestamp(write) => {
      let queries = self.query(write.query_set)
      vk_write_timestamp(self.device, queries.handle, write.query_index)
    }
    @types.RenderCommand::ExecuteBundles(bundles) =>
      for bundle in bundles {
        for inner in bundle.commands {
          self.render_command(inner, occlusion)
        }
      }
    @types.RenderCommand::InsertDebugMarker(label) => ignore(label)
    @types.RenderCommand::PushDebugGroup(label) => ignore(label)
    @types.RenderCommand::PopDebugGroup => ()
  }
}

///|
fn Backend::compute_command(
  self : Backend,
  command : @types.ComputeCommand,
) -> Unit raise @hal.HalError {
  match command {
    @types.ComputeCommand::SetPipeline(id) => {
      let record = self.pipeline(id.raw())
      vk_bind_pipeline(self.device, record.handle)
    }
    @types.ComputeCommand::SetBindGroup(group) => self.bind_group(group, true)
    @types.ComputeCommand::SetImmediates(immediates) =>
      vk_push_constants(
        self.device,
        immediates.range_offset,
        immediates.data,
        immediates.data.length(),
        1,
      )
    @types.ComputeCommand::DispatchWorkgroups(arguments) =>
      vk_dispatch(self.device, arguments.x, arguments.y, arguments.z)
    @types.ComputeCommand::DispatchWorkgroupsIndirect(indirect) => {
      let record = self.buffer(indirect.buffer)
      vk_dispatch_indirect(self.device, record.handle, indirect.offset)
    }
    @types.ComputeCommand::WriteTimestamp(write) => {
      let queries = self.query(write.query_set)
      vk_write_timestamp(self.device, queries.handle, write.query_index)
    }
    @types.ComputeCommand::InsertDebugMarker(label) => ignore(label)
    @types.ComputeCommand::PushDebugGroup(label) => ignore(label)
    @types.ComputeCommand::PopDebugGroup => ()
  }
}

///|
/// A bind group goes to the set index the specification names.
///
/// The index is the binding point a pipeline layout was built for, and it is
/// the whole of the mapping between a `@group(n)` in a shader and a Vulkan
/// descriptor set: change it and a shader reads the wrong group's bindings.
fn Backend::bind_group(
  self : Backend,
  group : @types.SetBindGroup,
  compute : Bool,
) -> Unit raise @hal.HalError {
  let set = match self.sets.get(group.group.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("bind group \{group.group.raw()}")
  }
  let offsets = FixedArray::make(
    if group.dynamic_offsets.length() > 0 {
      group.dynamic_offsets.length()
    } else {
      1
    },
    0,
  )
  for i, offset in group.dynamic_offsets {
    offsets[i] = offset
  }
  vk_bind_set(
    self.device,
    group.index,
    set.handle,
    offsets,
    group.dynamic_offsets.length(),
    if compute {
      1
    } else {
      0
    },
  )
}

///|
fn Backend::pipeline(
  self : Backend,
  id : UInt64,
) -> PipelineRecord raise @hal.HalError {
  match self.pipelines.get(id) {
    Some(record) => record
    None => raise @hal.HalError::missing("pipeline \{id}")
  }
}

///|
fn Backend::query(
  self : Backend,
  id : @types.QuerySetId,
) -> QueryRecord raise @hal.HalError {
  match self.queries.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("query set \{id.raw()}")
  }
}

///|
/// Every bind group a render pass names, in the order it names them.
fn render_groups(
  commands : Array[@types.RenderCommand],
) -> Array[@types.SetBindGroup] {
  let groups : Array[@types.SetBindGroup] = []
  for command in commands {
    match command {
      @types.RenderCommand::SetBindGroup(group) => groups.push(group)
      @types.RenderCommand::ExecuteBundles(bundles) =>
        for bundle in bundles {
          for inner in bundle.commands {
            if inner is @types.RenderCommand::SetBindGroup(group) {
              groups.push(group)
            }
          }
        }
      _ => ()
    }
  }
  groups
}

///|
fn compute_groups(
  commands : Array[@types.ComputeCommand],
) -> Array[@types.SetBindGroup] {
  let groups : Array[@types.SetBindGroup] = []
  for command in commands {
    if command is @types.ComputeCommand::SetBindGroup(group) {
      groups.push(group)
    }
  }
  groups
}
