// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// What happens when a command buffer reaches the queue: everything it names is
// looked up, every rule of the specification that applies to the command is
// checked, and only then does the backend see the batch.

///|
/// An indirect argument buffer: it exists, it carries INDIRECT, and the
/// arguments fit inside it, aligned to four bytes.
fn Hub::validate_indirect(
  self : Hub,
  buffer : @types.BufferId,
  offset : Int32,
  size : Int32,
  at : String,
) -> Unit raise Refused {
  let state = self.available_buffer(buffer)
  require(
    state.descriptor.usage.contains(@types.BufferUsages::indirect()),
    @types.InvalidBufferUsage,
    at,
    "INDIRECT",
    describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
  )
  require_same(0, offset % 4, @types.InvalidAlignment, at)
  require_int(
    offset + size <= state.descriptor.size,
    @types.InvalidCopyRange,
    at,
    state.descriptor.size,
    offset + size,
  )
}

///|
/// The rules one recorded compute pass must satisfy.
fn Hub::validate_compute_pass(
  self : Hub,
  pass : @types.ComputePassCommand,
) -> Unit raise Refused {
  if pass.timestamp_writes is Some(writes) {
    self.query_set(writes.query_set, "timestampWrites.querySet") |> ignore
  }
  let scope = UsageScope::new()
  let mut pipeline_set = false
  for command in pass.commands {
    match command {
      SetPipeline(id) => {
        require(
          self.compute_pipelines.get(id.raw()) is Some(_),
          @types.InvalidResource,
          "setPipeline",
          "a compute pipeline of this device",
          id.raw().to_string(),
        )
        pipeline_set = true
      }
      SetBindGroup(binding) => {
        require_int(
          binding.index >= 0 && binding.index < self.limits.max_bind_groups,
          @types.LimitExceeded,
          "setBindGroup.index",
          self.limits.max_bind_groups - 1,
          binding.index,
        )
        self.touch_bind_group(scope, binding.group)
      }
      SetImmediates(run) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "setImmediates",
          "a pipeline set before the immediates",
          "no pipeline",
        )
        require_int(
          run.data.length() > 0,
          @types.InvalidCopyRange,
          "setImmediates.data",
          4,
          run.data.length(),
        )
      }
      DispatchWorkgroups(arguments) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "dispatchWorkgroups",
          "a pipeline set before dispatching",
          "no pipeline",
        )
        for count in [arguments.x, arguments.y, arguments.z] {
          require_int(
            count >= 0 &&
            count <= self.limits.max_compute_workgroups_per_dimension,
            @types.InvalidDispatch,
            "dispatchWorkgroups",
            self.limits.max_compute_workgroups_per_dimension,
            count,
          )
        }
      }
      DispatchWorkgroupsIndirect(indirect) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "dispatchWorkgroupsIndirect",
          "a pipeline set before dispatching",
          "no pipeline",
        )
        self.validate_indirect(
          indirect.buffer,
          indirect.offset,
          12,
          "dispatchWorkgroupsIndirect",
        )
        scope.use_buffer(indirect.buffer, @types.BufferUsages::indirect())
      }
      WriteTimestamp(write) =>
        self.query_set(write.query_set, "writeTimestamp") |> ignore
      InsertDebugMarker(_) | PushDebugGroup(_) | PopDebugGroup => ()
    }
  }
}

///|
/// Consume every command buffer, even when a submission fails validation.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-submit
pub fn Hub::submit_buffers(
  self : Hub,
  buffers : Array[CommandBuffer],
) -> Unit raise Refused {
  // Mark each handle as we go so duplicates need no lookup table.
  let mut count = 0
  for i, buffer in buffers {
    if buffer.submitted || buffer.device_id != self.device_id {
      let got = if buffer.submitted {
        "a duplicate or previously submitted command buffer"
      } else {
        "a command buffer of another device"
      }
      for rest in buffers[i:] {
        rest.submitted = true
      }
      self.ensure_alive()
      raise invalid(
        @types.InvalidResource,
        "commandBuffers[\{i}]",
        "an unused command buffer of this device",
        got,
      )
    }
    buffer.submitted = true
    count += buffer.commands.length()
  }
  if buffers.length() == 1 {
    return self.submit(buffers[0].recorded)
  }
  let commands = Array(capacity=count)
  for buffer in buffers {
    commands.append(buffer.commands)
  }
  self.submit(commands)
}

///|
/// Validate and submit a raw command list supplied directly by a core caller.
pub fn Hub::submit(
  self : Hub,
  commands : Array[@types.Command],
) -> Unit raise Refused {
  self.ensure_alive()
  for command in commands {
    match command {
      CopyBufferToBuffer(copy) =>
        validate_copy_buffer_to_buffer(
          self.available_buffer(copy.source),
          copy.source_offset,
          self.available_buffer(copy.destination),
          copy.destination_offset,
          copy.size,
        )
      ClearBuffer(clear) => {
        let state = self.available_buffer(clear.buffer)
        require(
          state.descriptor.usage.contains(@types.BufferUsages::copy_dst()),
          @types.InvalidBufferUsage,
          "clearBuffer.buffer",
          "COPY_DST",
          describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
        )
        require_same(
          0,
          clear.offset % 4,
          @types.InvalidAlignment,
          "clearBuffer.offset",
        )
        require_same(
          0,
          clear.size % 4,
          @types.InvalidAlignment,
          "clearBuffer.size",
        )
        require_int(
          clear.offset + clear.size <= state.descriptor.size,
          @types.InvalidCopyRange,
          "clearBuffer.offset + size",
          state.descriptor.size,
          clear.offset + clear.size,
        )
      }
      ClearTexture(clear) => {
        let state = self.texture(clear.texture)
        require(
          state.descriptor.usage.contains(@types.TextureUsages::copy_dst()),
          @types.InvalidTextureUsage,
          "clearTexture.texture",
          "COPY_DST",
          describe_usages(state.descriptor.usage.bits(), texture_usage_names()),
        )
        validate_copy_region(
          state,
          {
            texture: clear.texture,
            mip_level: clear.mip_level,
            origin: clear.origin,
            aspect: clear.aspect,
          },
          clear.size,
          "clearTexture",
        )
      }
      CopyBufferToTexture(copy) =>
        validate_buffer_to_texture_copy(
          self.available_buffer(copy.source.buffer),
          copy.source.layout,
          self.texture(copy.destination.texture),
          copy.destination,
          copy.copy_size,
          COPY_BYTES_PER_ROW_ALIGNMENT,
          "copyBufferToTexture",
        )
      CopyTextureToBuffer(copy) =>
        validate_texture_to_buffer_copy(
          self.texture(copy.source.texture),
          copy.source,
          self.available_buffer(copy.destination.buffer),
          copy.destination.layout,
          copy.copy_size,
        )
      CopyTextureToTexture(copy) =>
        validate_texture_to_texture_copy(
          self.texture(copy.source.texture),
          copy.source,
          self.texture(copy.destination.texture),
          copy.destination,
          copy.copy_size,
        )
      ResolveQuerySet(resolve) => {
        let set = self.query_set(resolve.query_set, "resolveQuerySet.querySet")
        require_int(
          resolve.first_query >= 0 &&
          resolve.first_query + resolve.query_count <= set.count,
          @types.InvalidCopyRange,
          "resolveQuerySet.firstQuery + queryCount",
          set.count,
          resolve.first_query + resolve.query_count,
        )
        let state = self.available_buffer(resolve.destination)
        require(
          state.descriptor.usage.contains(@types.BufferUsages::query_resolve()),
          @types.InvalidBufferUsage,
          "resolveQuerySet.destination",
          "QUERY_RESOLVE",
          describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
        )
        require_same(
          0,
          resolve.destination_offset % 8,
          @types.InvalidAlignment,
          "resolveQuerySet.destinationOffset",
        )
        require_int(
          resolve.destination_offset + resolve.query_count * 8 <=
          state.descriptor.size,
          @types.InvalidCopyRange,
          "resolveQuerySet.destinationOffset + queryCount * 8",
          state.descriptor.size,
          resolve.destination_offset + resolve.query_count * 8,
        )
      }
      RenderPass(pass) => self.validate_render_pass(pass)
      ComputePass(pass) => self.validate_compute_pass(pass)
    }
  }
  self.backend.submit(commands) catch {
    error => raise self.report(Refused::from_hal(error))
  }
}

///|
/// Wait for every submission the device has made so far.
pub fn Hub::wait(self : Hub) -> Unit raise Refused {
  self.ensure_alive()
  self.backend.wait() catch {
    error => raise self.report(Refused::from_hal(error))
  }
}
