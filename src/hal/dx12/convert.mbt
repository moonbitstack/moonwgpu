// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Whether a D3D12 adapter is hardware silicon or Microsoft's `WARP` software rasterizer.
#derive(Eq, Debug)
pub(all) enum Dx12AdapterKind {
  Hardware
  Warp
}

///|
/// D3D12 heap placement selected from WebGPU buffer usages.
#derive(Eq, Debug)
pub(all) enum Dx12HeapType {
  Default
  Upload
  Readback
}

///|
/// D3D12 adapter metadata exposed by an injectable `Dx12Port`.
#derive(Eq, Debug)
pub(all) struct Dx12AdapterInfo {
  vendor_id : UInt32
  device_id : UInt32
  description : String
  kind : Dx12AdapterKind
}

///|
pub fn Dx12AdapterInfo::new(
  vendor_id~ : UInt32 = 0x1414U,
  device_id~ : UInt32 = 0x008CU,
  description~ : String = "Microsoft Basic Render Driver (WARP)",
  kind~ : Dx12AdapterKind = Dx12AdapterKind::Warp,
) -> Dx12AdapterInfo {
  { vendor_id, device_id, description, kind, }
}

///|
/// Map a WebGPU `TextureFormat` to its canonical `DXGI_FORMAT` integer code.
/// Returns `0` (`DXGI_FORMAT_UNKNOWN`) for unsupported formats.
pub fn to_dxgi_format(format : @types.TextureFormat) -> Int32 {
  match format {
    @types.TextureFormat::Rgba8unorm => 28
    @types.TextureFormat::Rgba8unormSrgb => 29
    @types.TextureFormat::Rgba8snorm => 31
    @types.TextureFormat::Rgba8uint => 30
    @types.TextureFormat::Rgba8sint => 32
    @types.TextureFormat::Bgra8unorm => 87
    @types.TextureFormat::Bgra8unormSrgb => 91
    @types.TextureFormat::Rgba16float => 10
    @types.TextureFormat::Rgba32float => 2
    @types.TextureFormat::R8unorm => 61
    @types.TextureFormat::R16float => 54
    @types.TextureFormat::R32float => 41
    @types.TextureFormat::R32uint => 42
    @types.TextureFormat::R32sint => 43
    @types.TextureFormat::Rg8unorm => 49
    @types.TextureFormat::Rg16float => 34
    @types.TextureFormat::Rg32float => 16
    @types.TextureFormat::Depth16unorm => 55
    @types.TextureFormat::Depth24plus => 45
    @types.TextureFormat::Depth24plusStencil8 => 45
    @types.TextureFormat::Depth32float => 40
    @types.TextureFormat::Depth32floatStencil8 => 20
    _ => 0
  }
}

///|
/// Choose the D3D12 heap type matching WebGPU buffer usage flags.
pub fn to_heap_type(usage : @types.BufferUsages) -> Dx12HeapType {
  if usage.contains(@types.BufferUsages::map_read()) {
    Dx12HeapType::Readback
  } else if usage.contains(@types.BufferUsages::map_write()) {
    Dx12HeapType::Upload
  } else {
    Dx12HeapType::Default
  }
}

///|
/// Convert WebGPU texture usages into `D3D12_RESOURCE_FLAGS` bitmask.
pub fn to_resource_flags(usage : @types.TextureUsages) -> UInt32 {
  let mut flags = 0U
  if usage.contains(@types.TextureUsages::render_attachment()) {
    flags = flags | 0x1U // D3D12_RESOURCE_FLAG_ALLOW_RENDER_TARGET
  }
  if usage.contains(@types.TextureUsages::storage_binding()) {
    flags = flags | 0x4U // D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS
  }
  flags
}
