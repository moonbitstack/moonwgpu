// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// Every object a caller holds is identified by a value of one of these types.
// The backend allocates them; nothing else does, and nothing else needs to know
// how they are made. They are distinct types rather than one integer so that a
// buffer cannot be passed where a texture belongs.

///|
/// The identity of a buffer inside one adapter.
#derive(Eq, Debug)
pub struct BufferId(UInt64)

///|
pub fn BufferId::raw(self : BufferId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn BufferId::from_raw(raw : UInt64) -> BufferId {
  BufferId(raw)
}

///|
/// The identity of a texture inside one adapter.
#derive(Eq, Debug)
pub struct TextureId(UInt64)

///|
pub fn TextureId::raw(self : TextureId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn TextureId::from_raw(raw : UInt64) -> TextureId {
  TextureId(raw)
}

///|
/// The identity of a view on a texture.
#derive(Eq, Debug)
pub struct TextureViewId(UInt64)

///|
pub fn TextureViewId::raw(self : TextureViewId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn TextureViewId::from_raw(raw : UInt64) -> TextureViewId {
  TextureViewId(raw)
}

///|
/// The identity of a sampler.
#derive(Eq, Debug)
pub struct SamplerId(UInt64)

///|
pub fn SamplerId::raw(self : SamplerId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn SamplerId::from_raw(raw : UInt64) -> SamplerId {
  SamplerId(raw)
}

///|
/// The identity of a shader module.
#derive(Eq, Debug)
pub struct ShaderModuleId(UInt64)

///|
pub fn ShaderModuleId::raw(self : ShaderModuleId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn ShaderModuleId::from_raw(raw : UInt64) -> ShaderModuleId {
  ShaderModuleId(raw)
}

///|
/// The identity of a bind group layout.
#derive(Eq, Debug)
pub struct BindGroupLayoutId(UInt64)

///|
pub fn BindGroupLayoutId::raw(self : BindGroupLayoutId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn BindGroupLayoutId::from_raw(raw : UInt64) -> BindGroupLayoutId {
  BindGroupLayoutId(raw)
}

///|
/// The identity of a bind group.
#derive(Eq, Debug)
pub struct BindGroupId(UInt64)

///|
pub fn BindGroupId::raw(self : BindGroupId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn BindGroupId::from_raw(raw : UInt64) -> BindGroupId {
  BindGroupId(raw)
}

///|
/// The identity of a pipeline layout.
#derive(Eq, Debug)
pub struct PipelineLayoutId(UInt64)

///|
pub fn PipelineLayoutId::raw(self : PipelineLayoutId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn PipelineLayoutId::from_raw(raw : UInt64) -> PipelineLayoutId {
  PipelineLayoutId(raw)
}

///|
/// The identity of a render pipeline.
#derive(Eq, Debug)
pub struct RenderPipelineId(UInt64)

///|
pub fn RenderPipelineId::raw(self : RenderPipelineId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn RenderPipelineId::from_raw(raw : UInt64) -> RenderPipelineId {
  RenderPipelineId(raw)
}

///|
/// The identity of a compute pipeline.
#derive(Eq, Debug)
pub struct ComputePipelineId(UInt64)

///|
pub fn ComputePipelineId::raw(self : ComputePipelineId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn ComputePipelineId::from_raw(raw : UInt64) -> ComputePipelineId {
  ComputePipelineId(raw)
}

///|
/// The identity of a query set.
#derive(Eq, Debug)
pub struct QuerySetId(UInt64)

///|
pub fn QuerySetId::raw(self : QuerySetId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn QuerySetId::from_raw(raw : UInt64) -> QuerySetId {
  QuerySetId(raw)
}

///|
/// The identity of an external texture.
#derive(Eq, Debug)
pub struct ExternalTextureId(UInt64)

///|
pub fn ExternalTextureId::raw(self : ExternalTextureId) -> UInt64 {
  self.0
}

///|
/// An identity from the integer the backend allocated.
pub fn ExternalTextureId::from_raw(raw : UInt64) -> ExternalTextureId {
  ExternalTextureId(raw)
}

///|
/// A `GPUBufferDescriptor`.
#derive(Debug)
pub(all) struct BufferDescriptor {
  label : String
  size : Int32
  usage : BufferUsages
  mapped_at_creation : Bool
}
