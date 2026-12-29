// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn Backend::submit_compute_pass(
  self : Backend,
  pass : @types.ComputePassCommand,
) -> Unit raise @hal.HalError {
  match pass.timestamp_writes {
    Some(ts) => {
      let qs = self.query_set(ts.query_set)
      let begin_idx = ts.beginning_of_pass_write_index.unwrap_or(-1)
      let end_idx = ts.end_of_pass_write_index.unwrap_or(-1)
      if mtl_compute_begin_with_timestamps(
          self.queue,
          qs.handle,
          begin_idx,
          end_idx,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None =>
      if mtl_compute_begin(self.queue) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
  }
  let state : ComputeEncodingState = {
    pipeline: None,
    bound_groups: Map([]),
    bindings_dirty: false,
    immediates: FixedArray::make(128, b'\x00'),
    immediates_len: 0,
    immediates_dirty: false,
  }
  for command in pass.commands {
    match command {
      @types.ComputeCommand::SetPipeline(id) => {
        let record = match self.compute_pipelines.get(id.raw()) {
          Some(record) => record
          None =>
            raise @hal.HalError::missing("metal compute pipeline \{id.raw()}")
        }
        if mtl_compute_set_pipeline(self.queue, record.handle) == 0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
        state.pipeline = Some(record)
        state.bindings_dirty = true
      }
      @types.ComputeCommand::SetBindGroup(group) => {
        state.bound_groups[group.index] = group
        state.bindings_dirty = true
      }
      @types.ComputeCommand::DispatchWorkgroups(arguments) => {
        let current = match state.pipeline {
          Some(record) => record
          None =>
            raise @hal.HalError::failed(
              "metal: dispatch without a compute pipeline",
            )
        }
        self.flush_compute_bindings(state)
        if mtl_compute_dispatch(
            self.queue,
            arguments.x.reinterpret_as_uint().to_uint64(),
            arguments.y.reinterpret_as_uint().to_uint64(),
            arguments.z.reinterpret_as_uint().to_uint64(),
            current.workgroup_size[0].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[1].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[2].reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.ComputeCommand::InsertDebugMarker(_)
      | @types.ComputeCommand::PushDebugGroup(_)
      | @types.ComputeCommand::PopDebugGroup => ()
      @types.ComputeCommand::SetImmediates(imm) => {
        state.immediates_len = write_immediates_bytes(
          state.immediates,
          state.immediates_len,
          imm,
        )
        state.immediates_dirty = true
      }
      @types.ComputeCommand::DispatchWorkgroupsIndirect(indirect) => {
        let current = match state.pipeline {
          Some(record) => record
          None =>
            raise @hal.HalError::failed(
              "metal: indirect dispatch without a compute pipeline",
            )
        }
        self.flush_compute_bindings(state)
        let buffer = self.buffer(indirect.buffer)
        if mtl_compute_dispatch_indirect(
            self.queue,
            buffer.handle,
            indirect.offset.reinterpret_as_uint().to_uint64(),
            current.workgroup_size[0].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[1].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[2].reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.ComputeCommand::WriteTimestamp(wt) => {
        if !self.caps.supports_timestamp_dispatch {
          raise @hal.HalError::unsupported(
            "metal: per-dispatch compute timestamp writes are not supported on this GPU; use pass timestamp_writes",
          )
        }
        let qs = self.query_set(wt.query_set)
        if mtl_compute_write_timestamp(
            self.queue,
            qs.handle,
            wt.query_index.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
    }
  }
  if mtl_compute_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
fn Backend::wait_now(self : Backend) -> Unit raise @hal.HalError {
  if mtl_queue_wait(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
pub impl @hal.Hal for Backend with fn wait(self) -> Unit raise @hal.HalError {
  self.require_available()
  self.wait_now()
}

///|
pub impl @hal.Hal for Backend with fn read_texture(
  self,
  id,
  origin,
  size,
  mip_level,
) -> Bytes raise @hal.HalError {
  self.require_available()
  self.wait_now()
  let record = self.texture(id)
  let info = record.descriptor.format.info()
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let block_rows = (size.height + info.block_height - 1) / info.block_height
  let image_bytes = row_bytes * block_rows
  let total = image_bytes * size.depth_or_array_layers
  let packed : Array[Byte] = []
  let use_blit = record.storage_mode != 0UL
  if record.descriptor.dimension == @types.TextureDimension::D3 {
    let out = FixedArray::make(total, b'\x00')
    let ok = if use_blit {
      mtl_texture_read_blit(
        self.queue,
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        out,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    } else {
      mtl_texture_read(
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        out,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    }
    if ok == 0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
    for i in 0..<total {
      packed.push(out[i])
    }
  } else {
    let slice_buf = FixedArray::make(image_bytes, b'\x00')
    for layer in 0..<size.depth_or_array_layers {
      let slice = origin.z + layer
      let ok = if use_blit {
        mtl_texture_read_blit(
          self.queue,
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_buf,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      } else {
        mtl_texture_read(
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_buf,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      }
      if ok == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      for i in 0..<image_bytes {
        packed.push(slice_buf[i])
      }
    }
  }
  Bytes::from_array(packed)
}

///|
pub impl @hal.Hal for Backend with fn write_texture(
  self,
  id,
  origin,
  size,
  mip_level,
  data,
) -> Unit raise @hal.HalError {
  self.require_available()
  let record = self.texture(id)
  let info = record.descriptor.format.info()
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let block_rows = (size.height + info.block_height - 1) / info.block_height
  let image_bytes = row_bytes * block_rows
  let use_blit = record.storage_mode != 0UL
  if record.descriptor.dimension == @types.TextureDimension::D3 {
    let ok = if use_blit {
      mtl_texture_write_blit(
        self.queue,
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        data,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    } else {
      mtl_texture_write(
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        data,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    }
    if ok == 0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
  } else {
    for layer in 0..<size.depth_or_array_layers {
      let slice = origin.z + layer
      let slice_data = if size.depth_or_array_layers == 1 {
        data
      } else {
        let start = layer * image_bytes
        data[start:start + image_bytes].to_owned()
      }
      let ok = if use_blit {
        mtl_texture_write_blit(
          self.queue,
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_data,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      } else {
        mtl_texture_write(
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_data,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      }
      if ok == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
  }
}

///|
#doc(hidden)
pub extend Backend with @hal.Hal::{
  name,
  limits,
  features,
  create_buffer,
  destroy_buffer,
  write_buffer,
  read_buffer,
  create_texture,
  adopt_texture,
  destroy_texture,
  create_texture_view,
  create_sampler,
  create_shader_module,
  compilation_info,
  create_bind_group_layout,
  create_bind_group,
  create_pipeline_layout,
  create_render_pipeline,
  create_compute_pipeline,
  create_query_set,
  create_external_texture,
  destroy_external_texture,
  submit,
  wait,
  read_texture,
  write_texture,
}
