// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Native extension feature names outside the core W3C `GPUFeatureName` enum.
#derive(Eq, Debug)
pub(all) enum NativeFeature {
  TextureBindingArray
  PartiallyBoundBindingArray
  MultiDrawIndirect
  MultiDrawIndirectCount
}

///|
/// The string name for a native extension feature.
pub fn NativeFeature::name(self : NativeFeature) -> String {
  match self {
    TextureBindingArray => "texture-binding-array"
    PartiallyBoundBindingArray => "partially-bound-binding-array"
    MultiDrawIndirect => "multi-draw-indirect"
    MultiDrawIndirectCount => "multi-draw-indirect-count"
  }
}

///|
/// Every native extension feature supported by `moonwgpu`.
pub fn NativeFeature::all() -> Array[NativeFeature] {
  [
    TextureBindingArray,
    PartiallyBoundBindingArray,
    MultiDrawIndirect,
    MultiDrawIndirectCount,
  ]
}

///|
/// Features that must be enabled together with this native feature.
pub fn NativeFeature::dependencies(
  self : NativeFeature,
) -> Array[NativeFeature] {
  match self {
    PartiallyBoundBindingArray => [TextureBindingArray]
    MultiDrawIndirectCount => [MultiDrawIndirect]
    _ => []
  }
}

///|
fn NativeFeature::index(self : NativeFeature) -> Int32 {
  match self {
    TextureBindingArray => 0
    PartiallyBoundBindingArray => 1
    MultiDrawIndirect => 2
    MultiDrawIndirectCount => 3
  }
}

///|
/// A bitset of `NativeFeature` flags.
#derive(Eq, Debug)
pub struct NativeFeatures(UInt32)

///|
pub fn NativeFeatures::none() -> NativeFeatures {
  NativeFeatures(0U)
}

///|
pub fn NativeFeatures::all() -> NativeFeatures {
  NativeFeatures(0x0FU)
}

///|
pub fn NativeFeatures::of(feature : NativeFeature) -> NativeFeatures {
  NativeFeatures(1U << feature.index())
}

///|
pub fn NativeFeatures::contains(
  self : NativeFeatures,
  feature : NativeFeature,
) -> Bool {
  (self.0 & (1U << feature.index())) != 0U
}

///|
pub fn NativeFeatures::contains_all(
  self : NativeFeatures,
  other : NativeFeatures,
) -> Bool {
  (self.0 & other.0) == other.0
}

///|
pub fn NativeFeatures::bits(self : NativeFeatures) -> UInt32 {
  self.0
}

///|
pub fn NativeFeatures::is_empty(self : NativeFeatures) -> Bool {
  self.0 == 0U
}

///|
pub fn NativeFeatures::names(self : NativeFeatures) -> Array[NativeFeature] {
  let out = []
  for feature in NativeFeature::all() {
    if self.contains(feature) {
      out.push(feature)
    }
  }
  out
}

///|
pub impl BitOr for NativeFeatures with fn lor(self, other) {
  NativeFeatures(self.0 | other.0)
}

///|
pub impl BitAnd for NativeFeatures with fn land(self, other) {
  NativeFeatures(self.0 & other.0)
}
