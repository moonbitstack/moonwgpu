// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The two pass encoders. A pass records into its own list and hands it to the
// frame when it ends; using a pass after `end` is refused, as the specification
// requires.

///|
/// `setBlendConstant`.
pub fn RenderPassEncoder::set_blend_constant(
  self : RenderPassEncoder,
  color~ : @types.Color,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::SetBlendConstant(color))
}

///|
/// `setStencilReference`.
pub fn RenderPassEncoder::set_stencil_reference(
  self : RenderPassEncoder,
  reference~ : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::SetStencilReference(reference))
}

///|
/// `beginOcclusionQuery`.
pub fn RenderPassEncoder::begin_occlusion_query(
  self : RenderPassEncoder,
  query_index~ : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::BeginOcclusionQuery(query_index))
}

///|
/// `endOcclusionQuery`.
pub fn RenderPassEncoder::end_occlusion_query(
  self : RenderPassEncoder,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::EndOcclusionQuery)
}

///|
/// `writeTimestamp`.
pub fn RenderPassEncoder::write_timestamp(
  self : RenderPassEncoder,
  query_set~ : QuerySet,
  query_index~ : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(query_set.device.hub, "writeTimestamp.querySet")
  self.commands.push(
    @types.RenderCommand::WriteTimestamp({
      query_set: query_set.id,
      query_index,
    }),
  )
}

///|
/// End the pass and keep what it recorded.
/// https://www.w3.org/TR/webgpu/#dom-gpurenderpassencoder-end
pub fn RenderPassEncoder::end(
  self : RenderPassEncoder,
) -> Unit raise @core.Refused {
  self.check_open()
  self.ended = true
  self.frame.close_pass(
    @types.Command::RenderPass({
      label: self.descriptor.label,
      color_attachments: self.descriptor.color_attachments,
      depth_stencil_attachment: self.descriptor.depth_stencil_attachment,
      timestamp_writes: self.descriptor.timestamp_writes,
      occlusion_query_set: self.descriptor.occlusion_query_set,
      commands: self.commands.copy(),
    }),
  )
}

///|
/// Records the commands of one compute pass.
pub struct ComputePassEncoder {
  frame : @core.Frame
  descriptor : @types.ComputePassDescriptor
  commands : Array[@types.ComputeCommand]
  mut ended : Bool
  label : String
}

///|
/// The pass's label.
pub fn ComputePassEncoder::label(self : ComputePassEncoder) -> String {
  self.label
}

///|
/// Refuse anything recorded after `end`.
fn ComputePassEncoder::check_open(
  self : ComputePassEncoder,
) -> Unit raise @core.Refused {
  @core.require(
    !self.ended,
    @types.InvalidPassState,
    "computePass",
    "a pass that has not ended",
    "an ended pass",
  )
}

///|
/// `setPipeline`.
pub fn ComputePassEncoder::set_pipeline(
  self : ComputePassEncoder,
  pipeline~ : ComputePipeline,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(pipeline.device.hub, "setPipeline")
  self.commands.push(@types.ComputeCommand::SetPipeline(pipeline.id))
}

///|
/// `setBindGroup`.
pub fn ComputePassEncoder::set_bind_group(
  self : ComputePassEncoder,
  index~ : Int32,
  bind_group~ : BindGroup,
  dynamic_offsets~ : Array[Int32] = [],
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(bind_group.device.hub, "setBindGroup")
  self.commands.push(
    @types.ComputeCommand::SetBindGroup({
      index,
      group: bind_group.id,
      dynamic_offsets,
    }),
  )
}

///|
/// `setImmediates`, for a compute pass.
pub fn ComputePassEncoder::set_immediates(
  self : ComputePassEncoder,
  range_offset~ : Int32,
  data~ : Bytes,
  data_offset~ : Int32 = 0,
  data_size? : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(
    @types.ComputeCommand::SetImmediates(
      @core.immediates(range_offset, data, data_offset, data_size),
    ),
  )
}

///|
/// `dispatchWorkgroups`.
pub fn ComputePassEncoder::dispatch_workgroups(
  self : ComputePassEncoder,
  arguments~ : @types.DispatchArguments,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.ComputeCommand::DispatchWorkgroups(arguments))
}

///|
/// `dispatchWorkgroupsIndirect`: the workgroup counts come from a buffer.
/// https://www.w3.org/TR/webgpu/#dom-gpucomputepassencoder-dispatchworkgroupsindirect
pub fn ComputePassEncoder::dispatch_workgroups_indirect(
  self : ComputePassEncoder,
  buffer~ : Buffer,
  offset~ : Int32 = 0,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(
    buffer.device.hub,
    "dispatchWorkgroupsIndirect.buffer",
  )
  self.commands.push(
    @types.ComputeCommand::DispatchWorkgroupsIndirect({
      buffer: buffer.id,
      offset,
    }),
  )
}

///|
/// `insertDebugMarker`.
pub fn ComputePassEncoder::insert_debug_marker(
  self : ComputePassEncoder,
  marker~ : String,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.ComputeCommand::InsertDebugMarker(marker))
}

///|
/// `pushDebugGroup`.
pub fn ComputePassEncoder::push_debug_group(
  self : ComputePassEncoder,
  group_label~ : String,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.ComputeCommand::PushDebugGroup(group_label))
}

///|
/// `popDebugGroup`.
pub fn ComputePassEncoder::pop_debug_group(
  self : ComputePassEncoder,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.ComputeCommand::PopDebugGroup)
}

///|
/// `writeTimestamp`.
pub fn ComputePassEncoder::write_timestamp(
  self : ComputePassEncoder,
  query_set~ : QuerySet,
  query_index~ : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(query_set.device.hub, "writeTimestamp.querySet")
  self.commands.push(
    @types.ComputeCommand::WriteTimestamp({
      query_set: query_set.id,
      query_index,
    }),
  )
}

///|
/// End the pass and keep what it recorded.
pub fn ComputePassEncoder::end(
  self : ComputePassEncoder,
) -> Unit raise @core.Refused {
  self.check_open()
  self.ended = true
  self.frame.close_pass(
    @types.Command::ComputePass({
      label: self.descriptor.label,
      timestamp_writes: self.descriptor.timestamp_writes,
      commands: self.commands.copy(),
    }),
  )
}
