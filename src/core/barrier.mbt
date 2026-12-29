// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn aspect_code(aspect : @types.TextureAspect) -> Int32 {
  match aspect {
    @types.TextureAspect::All => 0
    @types.TextureAspect::StencilOnly => 1
    @types.TextureAspect::DepthOnly => 2
  }
}

///|
/// Discrete subresource coordinate `(mip_level, array_layer, aspect)`.
#derive(Eq, Hash, Debug)
pub(all) struct SubresourceKey {
  texture : UInt64
  mip : Int32
  layer : Int32
  aspect : Int32
}

///|
/// Pipeline barrier transition emitted when a subresource changes usage.
#derive(Eq, Debug)
pub(all) struct TextureBarrier {
  texture : @types.TextureId
  mip : Int32
  layer : Int32
  aspect : @types.TextureAspect
  from_usage : UInt32
  to_usage : UInt32
}

///|
/// Planned batch of subresource transitions to emit before a pass or copy.
pub struct BarrierPlan {
  texture_barriers : Array[TextureBarrier]
}

///|
/// Create an empty barrier plan.
pub fn BarrierPlan::new() -> BarrierPlan {
  { texture_barriers: [], }
}

///|
/// Whether the plan contains no transitions.
pub fn BarrierPlan::is_empty(self : BarrierPlan) -> Bool {
  self.texture_barriers.is_empty()
}

///|
/// Total number of transitions in the plan.
pub fn BarrierPlan::length(self : BarrierPlan) -> Int32 {
  self.texture_barriers.length()
}

///|
/// Subresource-granular usage tracker that synthesizes `BarrierPlan` transitions
/// per `(mip_level, array_layer, aspect)` and allows disjoint mips/layers to be
/// used with different usages in the same pass.
pub struct BarrierPlanner {
  states : Map[SubresourceKey, UInt32]
  pending : Array[TextureBarrier]
}

///|
/// Create a new subresource barrier planner.
pub fn BarrierPlanner::new() -> BarrierPlanner {
  { states: Map([]), pending: [], }
}

///|
/// Record a subresource usage transition and queue a barrier if the usage
/// changes or involves a write hazard.
pub fn BarrierPlanner::transition_texture(
  self : BarrierPlanner,
  texture : @types.TextureId,
  mip~ : Int32,
  layer~ : Int32,
  aspect~ : @types.TextureAspect = @types.TextureAspect::All,
  to~ : @types.TextureUsages,
) -> Unit {
  let key : SubresourceKey = {
    texture: texture.raw(),
    mip,
    layer,
    aspect: aspect_code(aspect),
  }
  let to_bits = to.bits()
  let from_bits = match self.states.get(key) {
    Some(bits) => bits
    None => 0U
  }
  let writes = texture_write_bits()
  let needs_barrier = from_bits != to_bits || (from_bits & writes) != 0U
  if needs_barrier && (from_bits != 0U || to_bits != 0U) {
    self.pending.push({
      texture,
      mip,
      layer,
      aspect,
      from_usage: from_bits,
      to_usage: to_bits,
    })
  }
  self.states[key] = to_bits
}

///|
/// Transition a rectangular `(mip, layer)` subresource range.
pub fn BarrierPlanner::transition_range(
  self : BarrierPlanner,
  texture : @types.TextureId,
  base_mip~ : Int32,
  mip_count~ : Int32,
  base_layer~ : Int32,
  layer_count~ : Int32,
  aspect~ : @types.TextureAspect = @types.TextureAspect::All,
  to~ : @types.TextureUsages,
) -> Unit {
  for layer in base_layer..<(base_layer + layer_count) {
    for mip in base_mip..<(base_mip + mip_count) {
      self.transition_texture(texture, mip~, layer~, aspect~, to~)
    }
  }
}

///|
/// Drain queued transitions into a `BarrierPlan`.
pub fn BarrierPlanner::flush(self : BarrierPlanner) -> BarrierPlan {
  let plan : BarrierPlan = { texture_barriers: self.pending.copy(), }
  self.pending.clear()
  plan
}

///|
/// Per-pass subresource usage scope allowing disjoint `(mip, layer)` access on
/// the same texture while rejecting same-subresource read/write conflicts.
pub struct SubresourceScope {
  textures : Map[SubresourceKey, UInt32]
}

///|
/// Create an empty subresource usage scope.
pub fn SubresourceScope::new() -> SubresourceScope {
  { textures: Map([]), }
}

///|
/// Record a subresource use inside a pass, refusing read/write or write/write
/// conflicts on the exact same `(texture, mip, layer, aspect)`.
pub fn SubresourceScope::use_texture(
  self : SubresourceScope,
  id : @types.TextureId,
  mip~ : Int32,
  layer~ : Int32,
  aspect~ : @types.TextureAspect = @types.TextureAspect::All,
  usage~ : @types.TextureUsages,
) -> Unit raise Refused {
  require(
    mip >= 0 && layer >= 0,
    @types.InvalidTextureUsage,
    "texture \{id.raw()} subresource",
    "non-negative mip and array layer",
    "mip=\{mip}, layer=\{layer}",
  )
  let key : SubresourceKey = {
    texture: id.raw(),
    mip,
    layer,
    aspect: aspect_code(aspect),
  }
  let bits = usage.bits()
  let previous = match self.textures.get(key) {
    Some(prev) => prev
    None => 0U
  }
  if previous != 0U {
    let writes = texture_write_bits()
    let conflict = (previous & writes) != 0U || (bits & writes) != 0U
    require(
      !conflict,
      @types.InvalidTextureUsage,
      "texture \{id.raw()} mip \{mip} layer \{layer} in this pass",
      "one compatible usage per subresource in a pass",
      describe_usages(previous | bits, texture_usage_names()),
    )
  }
  self.textures[key] = previous | bits
}
