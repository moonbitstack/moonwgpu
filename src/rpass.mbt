// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The two pass encoders. A pass records into its own list and hands it to the
// frame when it ends; using a pass after `end` is refused, as the specification
// requires.

///|
/// Records the commands of one render pass.
pub struct RenderPassEncoder {
  frame : @core.Frame
  descriptor : @types.RenderPassDescriptor
  commands : Array[@types.RenderCommand]
  mut ended : Bool
  label : String
}

///|
/// The pass's label.
pub fn RenderPassEncoder::label(self : RenderPassEncoder) -> String {
  self.label
}

///|
/// Refuse anything recorded after `end`.
fn RenderPassEncoder::check_open(
  self : RenderPassEncoder,
) -> Unit raise @core.Refused {
  @core.require(
    !self.ended,
    @types.InvalidPassState,
    "renderPass",
    "a pass that has not ended",
    "an ended pass",
  )
}

///|
/// `setPipeline`.
/// https://www.w3.org/TR/webgpu/#dom-gpurenderpassencoder-setpipeline
pub fn RenderPassEncoder::set_pipeline(
  self : RenderPassEncoder,
  pipeline~ : RenderPipeline,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(pipeline.device.hub, "setPipeline")
  self.commands.push(@types.RenderCommand::SetPipeline(pipeline.id))
}

///|
/// `setBindGroup`.
pub fn RenderPassEncoder::set_bind_group(
  self : RenderPassEncoder,
  index~ : Int32,
  bind_group~ : BindGroup,
  dynamic_offsets~ : Array[Int32] = [],
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(bind_group.device.hub, "setBindGroup")
  self.commands.push(
    @types.RenderCommand::SetBindGroup({
      index,
      group: bind_group.id,
      dynamic_offsets,
    }),
  )
}

///|
/// `setImmediates`: load bytes into the immediate constants of the bind group
/// that was bound last.
pub fn RenderPassEncoder::set_immediates(
  self : RenderPassEncoder,
  range_offset~ : Int32,
  data~ : Bytes,
  data_offset~ : Int32 = 0,
  data_size? : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(
    @types.RenderCommand::SetImmediates(
      @core.immediates(range_offset, data, data_offset, data_size),
    ),
  )
}

///|
/// `setVertexBuffer`.
pub fn RenderPassEncoder::set_vertex_buffer(
  self : RenderPassEncoder,
  slot~ : Int32,
  buffer~ : Buffer,
  offset~ : Int32 = 0,
  size? : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(buffer.device.hub, "setVertexBuffer.buffer")
  self.commands.push(
    @types.RenderCommand::SetVertexBuffer({
      slot,
      buffer: buffer.id,
      offset,
      size,
    }),
  )
}

///|
/// `setIndexBuffer`.
pub fn RenderPassEncoder::set_index_buffer(
  self : RenderPassEncoder,
  buffer~ : Buffer,
  format~ : @types.IndexFormat,
  offset~ : Int32 = 0,
  size? : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(buffer.device.hub, "setIndexBuffer.buffer")
  self.commands.push(
    @types.RenderCommand::SetIndexBuffer({
      buffer: buffer.id,
      format,
      offset,
      size,
    }),
  )
}

///|
/// `draw`.
pub fn RenderPassEncoder::draw(
  self : RenderPassEncoder,
  arguments~ : @types.DrawArguments,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::Draw(arguments))
}

///|
/// `drawIndexed`.
pub fn RenderPassEncoder::draw_indexed(
  self : RenderPassEncoder,
  arguments~ : @types.DrawIndexedArguments,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::DrawIndexed(arguments))
}

///|
/// `drawIndirect`: the four arguments come from a buffer.
/// https://www.w3.org/TR/webgpu/#dom-gpurenderpassencoder-drawindirect
pub fn RenderPassEncoder::draw_indirect(
  self : RenderPassEncoder,
  buffer~ : Buffer,
  offset~ : Int32 = 0,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(buffer.device.hub, "drawIndirect.buffer")
  self.commands.push(
    @types.RenderCommand::DrawIndirect({ buffer: buffer.id, offset, }),
  )
}

///|
/// `drawIndexedIndirect`.
pub fn RenderPassEncoder::draw_indexed_indirect(
  self : RenderPassEncoder,
  buffer~ : Buffer,
  offset~ : Int32 = 0,
) -> Unit raise @core.Refused {
  self.check_open()
  self.frame.check_device(buffer.device.hub, "drawIndexedIndirect.buffer")
  self.commands.push(
    @types.RenderCommand::DrawIndexedIndirect({ buffer: buffer.id, offset, }),
  )
}

///|
/// `executeBundles`: run the recorded bundles in this pass, in order.
/// https://www.w3.org/TR/webgpu/#dom-gpurenderpassencoder-executebundles
pub fn RenderPassEncoder::execute_bundles(
  self : RenderPassEncoder,
  bundles~ : Array[@types.RenderBundle],
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::ExecuteBundles(bundles))
}

///|
/// `insertDebugMarker`.
pub fn RenderPassEncoder::insert_debug_marker(
  self : RenderPassEncoder,
  marker~ : String,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::InsertDebugMarker(marker))
}

///|
/// `pushDebugGroup`.
pub fn RenderPassEncoder::push_debug_group(
  self : RenderPassEncoder,
  group_label~ : String,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::PushDebugGroup(group_label))
}

///|
/// `popDebugGroup`.
pub fn RenderPassEncoder::pop_debug_group(
  self : RenderPassEncoder,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(@types.RenderCommand::PopDebugGroup)
}

///|
/// `setViewport`.
pub fn RenderPassEncoder::set_viewport(
  self : RenderPassEncoder,
  x~ : Double,
  y~ : Double,
  width~ : Double,
  height~ : Double,
  min_depth~ : Double = 0.0,
  max_depth~ : Double = 1.0,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(
    @types.RenderCommand::SetViewport({
      x,
      y,
      width,
      height,
      min_depth,
      max_depth,
    }),
  )
}

///|
/// `setScissorRect`.
pub fn RenderPassEncoder::set_scissor_rect(
  self : RenderPassEncoder,
  x~ : Int32,
  y~ : Int32,
  width~ : Int32,
  height~ : Int32,
) -> Unit raise @core.Refused {
  self.check_open()
  self.commands.push(
    @types.RenderCommand::SetScissorRect({ x, y, width, height, }),
  )
}
