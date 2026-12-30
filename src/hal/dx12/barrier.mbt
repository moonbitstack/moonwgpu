// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// D3D12 resource state / enhanced barrier access class.
#derive(Eq, Debug)
pub(all) enum Dx12State {
  Common
  CopySrc
  CopyDst
  VertexOrConstant
  IndexBuffer
  ShaderRead
  UnorderedAccess
  RenderTarget
  DepthWrite
  DepthRead
  Present
}

///|
/// A single D3D12 resource barrier entry emitted prior to command submission.
#derive(Eq, Debug)
pub(all) enum Dx12Barrier {
  Transition(resource~ : UInt64, before~ : Dx12State, after~ : Dx12State)
  Uav(resource~ : UInt64)
  Aliasing(before_resource~ : UInt64, after_resource~ : UInt64)
}

///|
/// Ordered batch of D3D12 barriers mirroring `ID3D12GraphicsCommandList::ResourceBarrier`.
pub struct Dx12BarrierList {
  items : Array[Dx12Barrier]
}

///|
pub fn Dx12BarrierList::new() -> Dx12BarrierList {
  { items: [], }
}

///|
/// Append a transition barrier when `before != after`. Returns whether a barrier was emitted.
pub fn Dx12BarrierList::transition(
  self : Dx12BarrierList,
  resource~ : UInt64,
  before~ : Dx12State,
  after~ : Dx12State,
) -> Bool {
  if before == after {
    return false
  }
  self.items.push(Dx12Barrier::Transition(resource~, before~, after~))
  true
}

///|
/// Append a UAV ordering barrier for `resource`.
pub fn Dx12BarrierList::uav(self : Dx12BarrierList, resource~ : UInt64) -> Unit {
  self.items.push(Dx12Barrier::Uav(resource~))
}

///|
/// Append an aliasing barrier between two overlapping placed resources.
pub fn Dx12BarrierList::aliasing(
  self : Dx12BarrierList,
  before_resource~ : UInt64,
  after_resource~ : UInt64,
) -> Unit {
  self.items.push(Dx12Barrier::Aliasing(before_resource~, after_resource~))
}

///|
pub fn Dx12BarrierList::length(self : Dx12BarrierList) -> Int32 {
  self.items.length()
}

///|
pub fn Dx12BarrierList::is_empty(self : Dx12BarrierList) -> Bool {
  self.items.is_empty()
}

///|
pub fn Dx12BarrierList::clear(self : Dx12BarrierList) -> Unit {
  self.items.clear()
}

///|
pub fn Dx12BarrierList::entries(
  self : Dx12BarrierList,
) -> ArrayView[Dx12Barrier] {
  self.items[:]
}
