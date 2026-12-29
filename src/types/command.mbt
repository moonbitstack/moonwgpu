// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Where the bytes of one row start and how far apart rows are:
/// `GPUTexelCopyBufferLayout`.
///
/// `bytes_per_row` and `rows_per_image` are `None` for a copy that is one row
/// or one layer deep, and must be given for anything larger.
#derive(Debug)
pub(all) struct TexelCopyBufferLayout {
  offset : Int32
  bytes_per_row : Int32?
  rows_per_image : Int32?
}

///|
pub fn TexelCopyBufferLayout::new(
  offset~ : Int32 = 0,
  bytes_per_row? : Int32,
  rows_per_image? : Int32,
) -> TexelCopyBufferLayout {
  { offset, bytes_per_row, rows_per_image, }
}

///|
/// A `GPUTexelCopyBufferInfo`: a buffer plus the layout of the texels in it.
#derive(Debug)
pub(all) struct TexelCopyBufferInfo {
  buffer : BufferId
  layout : TexelCopyBufferLayout
}

///|
pub fn TexelCopyBufferInfo::new(
  buffer~ : BufferId,
  layout~ : TexelCopyBufferLayout,
) -> TexelCopyBufferInfo {
  { buffer, layout, }
}

///|
/// A `GPUTexelCopyTextureInfo`: a subresource of a texture.
#derive(Debug)
pub(all) struct TexelCopyTextureInfo {
  texture : TextureId
  mip_level : Int32
  origin : Origin3d
  aspect : TextureAspect
}

///|
pub fn TexelCopyTextureInfo::new(
  texture~ : TextureId,
  mip_level~ : Int32 = 0,
  origin~ : Origin3d = Origin3d::new(),
  aspect~ : TextureAspect = TextureAspect::All,
) -> TexelCopyTextureInfo {
  { texture, mip_level, origin, aspect, }
}

///|
/// One colour attachment of a render pass.
#derive(Debug)
pub(all) struct ColorAttachment {
  view : TextureViewId
  resolve_target : TextureViewId?
  load_op : LoadOp
  clear_value : Color
  store : StoreOp
}

///|
pub fn ColorAttachment::new(
  view~ : TextureViewId,
  resolve_target? : TextureViewId,
  load_op~ : LoadOp = LoadOp::Load,
  clear_value~ : Color = Color::black(),
  store~ : StoreOp = StoreOp::Store,
) -> ColorAttachment {
  { view, resolve_target, load_op, clear_value, store, }
}

///|
/// The depth-stencil attachment of a render pass. A read-only attachment may
/// not be written: it has no store operation and its load operation must
/// preserve the contents.
#derive(Debug)
pub(all) struct DepthStencilAttachment {
  view : TextureViewId
  depth_load_op : LoadOp
  depth_clear_value : Double
  depth_store : StoreOp
  depth_read_only : Bool
  stencil_load_op : LoadOp
  stencil_clear_value : Int32
  stencil_store : StoreOp
  stencil_read_only : Bool
}

///|
pub fn DepthStencilAttachment::new(
  view~ : TextureViewId,
  depth_load_op~ : LoadOp = LoadOp::Load,
  depth_clear_value~ : Double = 1.0,
  depth_store~ : StoreOp = StoreOp::Store,
  depth_read_only~ : Bool = false,
  stencil_load_op~ : LoadOp = LoadOp::Load,
  stencil_clear_value~ : Int32 = 0,
  stencil_store~ : StoreOp = StoreOp::Store,
  stencil_read_only~ : Bool = false,
) -> DepthStencilAttachment {
  {
    view,
    depth_load_op,
    depth_clear_value,
    depth_store,
    depth_read_only,
    stencil_load_op,
    stencil_clear_value,
    stencil_store,
    stencil_read_only,
  }
}

///|
/// Which timestamps a pass writes: `GPURenderPassTimestampWrites`.
#derive(Debug)
pub(all) struct PassTimestampWrites {
  query_set : QuerySetId
  beginning_of_pass_write_index : Int32?
  end_of_pass_write_index : Int32?
}

///|
pub fn PassTimestampWrites::new(
  query_set~ : QuerySetId,
  beginning_of_pass_write_index? : Int32,
  end_of_pass_write_index? : Int32,
) -> PassTimestampWrites {
  { query_set, beginning_of_pass_write_index, end_of_pass_write_index, }
}

///|
/// A `GPURenderPassDescriptor`.
#derive(Debug)
pub(all) struct RenderPassDescriptor {
  label : String
  color_attachments : Array[ColorAttachment]
  depth_stencil_attachment : DepthStencilAttachment?
  timestamp_writes : PassTimestampWrites?
  occlusion_query_set : QuerySetId?
}

///|
pub fn RenderPassDescriptor::new(
  color_attachments~ : Array[ColorAttachment] = [],
  depth_stencil_attachment? : DepthStencilAttachment,
  timestamp_writes? : PassTimestampWrites,
  occlusion_query_set? : QuerySetId,
  label~ : String = "",
) -> RenderPassDescriptor {
  {
    label,
    color_attachments,
    depth_stencil_attachment,
    timestamp_writes,
    occlusion_query_set,
  }
}

///|
/// A `GPUComputePassDescriptor`.
#derive(Debug)
pub(all) struct ComputePassDescriptor {
  label : String
  timestamp_writes : PassTimestampWrites?
}

///|
pub fn ComputePassDescriptor::new(
  label~ : String = "",
  timestamp_writes? : PassTimestampWrites,
) -> ComputePassDescriptor {
  { label, timestamp_writes, }
}

///|
/// The arguments of `draw`.
#derive(Eq, Debug)
pub(all) struct DrawArguments {
  vertex_count : Int32
  instance_count : Int32
  first_vertex : Int32
  first_instance : Int32
}

///|
pub fn DrawArguments::new(
  vertex_count~ : Int32,
  instance_count~ : Int32 = 1,
  first_vertex~ : Int32 = 0,
  first_instance~ : Int32 = 0,
) -> DrawArguments {
  { vertex_count, instance_count, first_vertex, first_instance, }
}

///|
/// The arguments of `draw_indexed`.
#derive(Eq, Debug)
pub(all) struct DrawIndexedArguments {
  index_count : Int32
  instance_count : Int32
  first_index : Int32
  base_vertex : Int32
  first_instance : Int32
}

///|
pub fn DrawIndexedArguments::new(
  index_count~ : Int32,
  instance_count~ : Int32 = 1,
  first_index~ : Int32 = 0,
  base_vertex~ : Int32 = 0,
  first_instance~ : Int32 = 0,
) -> DrawIndexedArguments {
  { index_count, instance_count, first_index, base_vertex, first_instance, }
}

///|
/// The arguments of `dispatch_workgroups`.
#derive(Eq, Debug)
pub(all) struct DispatchArguments {
  x : Int32
  y : Int32
  z : Int32
}

///|
pub fn DispatchArguments::new(
  x~ : Int32,
  y~ : Int32 = 1,
  z~ : Int32 = 1,
) -> DispatchArguments {
  { x, y, z, }
}

///|
/// One `copy_buffer_to_buffer`.
#derive(Debug)
pub(all) struct CopyBufferToBuffer {
  source : BufferId
  source_offset : Int32
  destination : BufferId
  destination_offset : Int32
  size : Int32
}

///|
/// One `copy_buffer_to_texture`.
#derive(Debug)
pub(all) struct CopyBufferToTexture {
  source : TexelCopyBufferInfo
  destination : TexelCopyTextureInfo
  copy_size : Extent3d
}

///|
/// One `copy_texture_to_buffer`.
#derive(Debug)
pub(all) struct CopyTextureToBuffer {
  source : TexelCopyTextureInfo
  destination : TexelCopyBufferInfo
  copy_size : Extent3d
}

///|
/// One `copy_texture_to_texture`.
#derive(Debug)
pub(all) struct CopyTextureToTexture {
  source : TexelCopyTextureInfo
  destination : TexelCopyTextureInfo
  copy_size : Extent3d
}
