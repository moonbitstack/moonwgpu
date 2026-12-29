// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// `GPUCopyExternalImageSourceInfo`: the pixels to copy and where in them to
/// start, with `flip_y` for a frame whose rows are bottom-first.
#derive(Debug)
pub(all) struct CopyExternalImageSourceInfo {
  image : ExternalImage
  origin : Origin3d
  flip_y : Bool
}

///|
pub fn CopyExternalImageSourceInfo::new(
  image~ : ExternalImage,
  origin~ : Origin3d = Origin3d::new(),
  flip_y~ : Bool = false,
) -> CopyExternalImageSourceInfo {
  { image, origin, flip_y, }
}

///|
/// `GPUCopyExternalImageDestInfo`: where the pixels land, whether their alpha
/// is premultiplied on the way, and in which colour space.
#derive(Debug)
pub(all) struct CopyExternalImageDestInfo {
  texture : TextureId
  mip_level : Int32
  origin : Origin3d
  aspect : TextureAspect
  premultiplied_alpha : Bool
  color_space : PredefinedColorSpace
}

///|
pub fn CopyExternalImageDestInfo::new(
  texture~ : TextureId,
  mip_level~ : Int32 = 0,
  origin~ : Origin3d = Origin3d::new(),
  aspect~ : TextureAspect = TextureAspect::All,
  premultiplied_alpha~ : Bool = false,
  color_space~ : PredefinedColorSpace = PredefinedColorSpace::Srgb,
) -> CopyExternalImageDestInfo {
  { texture, mip_level, origin, aspect, premultiplied_alpha, color_space, }
}

///|
/// One `clear_buffer`.
#derive(Debug)
pub(all) struct ClearBuffer {
  buffer : BufferId
  offset : Int32
  size : Int32
}

///|
/// `resolveQuerySet`: the results of a query set into a buffer.
#derive(Debug)
pub(all) struct ResolveQuerySet {
  query_set : QuerySetId
  first_query : Int32
  query_count : Int32
  destination : BufferId
  destination_offset : Int32
}

///|
/// `drawIndirect`: the arguments come from a buffer.
#derive(Debug)
pub(all) struct DrawIndirect {
  buffer : BufferId
  offset : Int32
}

///|
/// `drawIndexedIndirect`: the arguments come from a buffer.
#derive(Debug)
pub(all) struct DrawIndexedIndirect {
  buffer : BufferId
  offset : Int32
}

///|
/// `dispatchWorkgroupsIndirect`: the arguments come from a buffer.
#derive(Debug)
pub(all) struct DispatchIndirect {
  buffer : BufferId
  offset : Int32
}

///|
/// One `clear_texture`.
#derive(Debug)
pub(all) struct ClearTexture {
  texture : TextureId
  mip_level : Int32
  origin : Origin3d
  size : Extent3d
  aspect : TextureAspect
}

///|
/// A recorded command. A command buffer is a list of these; the backend
/// executes them in order.
#derive(Debug)
pub(all) enum Command {
  CopyBufferToBuffer(CopyBufferToBuffer)
  CopyBufferToTexture(CopyBufferToTexture)
  CopyTextureToBuffer(CopyTextureToBuffer)
  CopyTextureToTexture(CopyTextureToTexture)
  ClearBuffer(ClearBuffer)
  ClearTexture(ClearTexture)
  ResolveQuerySet(ResolveQuerySet)
  RenderPass(RenderPassCommand)
  ComputePass(ComputePassCommand)
}

///|
/// A render pass that has been recorded and ended.
#derive(Debug)
pub(all) struct RenderPassCommand {
  label : String
  color_attachments : Array[ColorAttachment]
  depth_stencil_attachment : DepthStencilAttachment?
  timestamp_writes : PassTimestampWrites?
  occlusion_query_set : QuerySetId?
  commands : Array[RenderCommand]
}

///|
/// One command inside a render pass.
#derive(Debug)
pub(all) enum RenderCommand {
  SetPipeline(RenderPipelineId)
  SetBindGroup(SetBindGroup)
  SetImmediates(SetImmediates)
  SetVertexBuffer(SetVertexBuffer)
  SetIndexBuffer(SetIndexBuffer)
  Draw(DrawArguments)
  DrawIndexed(DrawIndexedArguments)
  DrawIndirect(DrawIndirect)
  DrawIndexedIndirect(DrawIndexedIndirect)
  SetViewport(SetViewport)
  SetScissorRect(SetScissorRect)
  SetBlendConstant(Color)
  SetStencilReference(Int32)
  BeginOcclusionQuery(Int32)
  EndOcclusionQuery
  WriteTimestamp(WriteTimestamp)
  ExecuteBundles(Array[RenderBundle])
  InsertDebugMarker(String)
  PushDebugGroup(String)
  PopDebugGroup
}

///|
/// One `set_bind_group`, with the offsets of its dynamic bindings.
#derive(Debug)
pub(all) struct SetBindGroup {
  index : Int32
  group : BindGroupId
  dynamic_offsets : Array[Int32]
}

///|
/// One `set_immediates`: bytes loaded into the immediate constants of one bind
/// group slot, for the draw or dispatch that follows.
///
/// The bytes are already the run the caller named: `data_offset` and
/// `data_size`, when given, have been applied.
#derive(Debug)
pub(all) struct SetImmediates {
  range_offset : Int32
  data : Bytes
}

///|
pub fn SetImmediates::new(
  range_offset~ : Int32,
  data~ : Bytes,
) -> SetImmediates {
  { range_offset, data, }
}

///|
/// One `set_vertex_buffer`.
#derive(Debug)
pub(all) struct SetVertexBuffer {
  slot : Int32
  buffer : BufferId
  offset : Int32
  size : Int32?
}

///|
/// One `set_index_buffer`.
#derive(Debug)
pub(all) struct SetIndexBuffer {
  buffer : BufferId
  format : IndexFormat
  offset : Int32
  size : Int32?
}

///|
/// A viewport: `set_viewport`.
#derive(Debug)
pub(all) struct SetViewport {
  x : Double
  y : Double
  width : Double
  height : Double
  min_depth : Double
  max_depth : Double
}

///|
/// A scissor rectangle: `set_scissor_rect`.
#derive(Debug)
pub(all) struct SetScissorRect {
  x : Int32
  y : Int32
  width : Int32
  height : Int32
}

///|
/// `write_timestamp`, inside a pass or on a compute pass.
#derive(Debug)
pub(all) struct WriteTimestamp {
  query_set : QuerySetId
  query_index : Int32
}

///|
/// A compute pass that has been recorded and ended.
#derive(Debug)
pub(all) struct ComputePassCommand {
  label : String
  timestamp_writes : PassTimestampWrites?
  commands : Array[ComputeCommand]
}

///|
/// One command inside a compute pass.
#derive(Debug)
pub(all) enum ComputeCommand {
  SetPipeline(ComputePipelineId)
  SetBindGroup(SetBindGroup)
  SetImmediates(SetImmediates)
  DispatchWorkgroups(DispatchArguments)
  DispatchWorkgroupsIndirect(DispatchIndirect)
  WriteTimestamp(WriteTimestamp)
  InsertDebugMarker(String)
  PushDebugGroup(String)
  PopDebugGroup
}

///|
/// A recorded, finished command buffer.
#derive(Debug)
pub(all) struct CommandBuffer {
  label : String
  commands : Array[Command]
}

///|
/// A recorded render bundle: a run of draw commands that can be executed in any
/// number of passes. https://www.w3.org/TR/webgpu/#render-bundles
#derive(Debug)
pub(all) struct RenderBundle {
  label : String
  commands : Array[RenderCommand]
}
