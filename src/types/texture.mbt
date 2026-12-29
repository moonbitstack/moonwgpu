// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// Every object a caller holds is identified by a value of one of these types.
// The backend allocates them; nothing else does, and nothing else needs to know
// how they are made. They are distinct types rather than one integer so that a
// buffer cannot be passed where a texture belongs.

///|
/// A buffer of `size` bytes with the usages given; nothing mapped.
pub fn BufferDescriptor::new(
  size~ : Int32,
  usage~ : BufferUsages,
  mapped_at_creation~ : Bool = false,
  label~ : String = "",
) -> BufferDescriptor {
  { label, size, usage, mapped_at_creation, }
}

///|
/// A `GPUTextureDescriptor`.
#derive(Debug)
pub(all) struct TextureDescriptor {
  label : String
  size : Extent3d
  mip_level_count : Int32
  sample_count : Int32
  dimension : TextureDimension
  format : TextureFormat
  usage : TextureUsages
  view_formats : Array[TextureFormat]
  texture_binding_view_dimension : TextureViewDimension?
}

///|
/// A texture of one mip level and one sample, the default every other option
/// starts from.
pub fn TextureDescriptor::new(
  size~ : Extent3d,
  format~ : TextureFormat,
  usage~ : TextureUsages,
  mip_level_count~ : Int32 = 1,
  sample_count~ : Int32 = 1,
  dimension~ : TextureDimension = TextureDimension::D2,
  view_formats~ : Array[TextureFormat] = [],
  texture_binding_view_dimension? : TextureViewDimension,
  label~ : String = "",
) -> TextureDescriptor {
  {
    label,
    size,
    mip_level_count,
    sample_count,
    dimension,
    format,
    usage,
    view_formats,
    texture_binding_view_dimension,
  }
}

///|
/// A `GPUTextureViewDescriptor`.
#derive(Debug)
pub(all) struct TextureViewDescriptor {
  label : String
  format : TextureFormat?
  dimension : TextureViewDimension?
  aspect : TextureAspect
  base_mip_level : Int32
  mip_level_count : Int32?
  base_array_layer : Int32
  array_layer_count : Int32?
  usage : TextureUsages?
  swizzle : String?
}

///|
/// A view of the whole texture in its own format and dimension.
pub fn TextureViewDescriptor::new(
  label~ : String = "",
  format? : TextureFormat,
  dimension? : TextureViewDimension,
  aspect~ : TextureAspect = TextureAspect::All,
  base_mip_level~ : Int32 = 0,
  mip_level_count? : Int32,
  base_array_layer~ : Int32 = 0,
  array_layer_count? : Int32,
  usage? : TextureUsages,
  swizzle? : String,
) -> TextureViewDescriptor {
  {
    label,
    format,
    dimension,
    aspect,
    base_mip_level,
    mip_level_count,
    base_array_layer,
    array_layer_count,
    usage,
    swizzle,
  }
}

///|
/// A `GPUSamplerDescriptor`.
#derive(Debug)
pub(all) struct SamplerDescriptor {
  label : String
  address_mode_u : AddressMode
  address_mode_v : AddressMode
  address_mode_w : AddressMode
  mag_filter : FilterMode
  min_filter : FilterMode
  mipmap_filter : FilterMode
  lod_min_clamp : Double
  lod_max_clamp : Double
  compare : CompareFunction?
  max_anisotropy : Int32
}

///|
/// The sampler the specification describes when a descriptor says nothing:
/// clamp to edge, linear magnification, nearest minification, one mip level.
pub fn SamplerDescriptor::new(
  label~ : String = "",
  address_mode_u~ : AddressMode = AddressMode::ClampToEdge,
  address_mode_v~ : AddressMode = AddressMode::ClampToEdge,
  address_mode_w~ : AddressMode = AddressMode::ClampToEdge,
  mag_filter~ : FilterMode = FilterMode::Nearest,
  min_filter~ : FilterMode = FilterMode::Nearest,
  mipmap_filter~ : FilterMode = FilterMode::Nearest,
  lod_min_clamp~ : Double = 0.0,
  lod_max_clamp~ : Double = 32.0,
  compare? : CompareFunction,
  max_anisotropy~ : Int32 = 1,
) -> SamplerDescriptor {
  {
    label,
    address_mode_u,
    address_mode_v,
    address_mode_w,
    mag_filter,
    min_filter,
    mipmap_filter,
    lod_min_clamp,
    lod_max_clamp,
    compare,
    max_anisotropy,
  }
}

///|
/// What a module is made of: WGSL text, or the SPIR-V words a front end has
/// already produced.
///
/// The specification defines only `code` in WGSL. SPIR-V exists here because a
/// native backend takes it directly, and a caller that compiled its shaders
/// ahead of time should not have to feed them through a compiler it does not
/// have. `moonnaga` is the front end that produces the second form; this
/// library never parses either.
#derive(Debug)
pub(all) enum ShaderSource {
  Wgsl(String)
  SpirV(Bytes)
}

///|
/// Which of the two forms this is, as a `GPUCompilationMessage` reader or a
/// backend would ask.
pub fn ShaderSource::kind(self : ShaderSource) -> ShaderSourceKind {
  match self {
    Wgsl(_) => ShaderSourceKind::Wgsl
    SpirV(_) => ShaderSourceKind::SpirV
  }
}

///|
/// The text, when this is WGSL.
pub fn ShaderSource::text(self : ShaderSource) -> String? {
  match self {
    Wgsl(text) => Some(text)
    SpirV(_) => None
  }
}

///|
/// The words, when this is SPIR-V.
pub fn ShaderSource::words(self : ShaderSource) -> Bytes? {
  match self {
    Wgsl(_) => None
    SpirV(words) => Some(words)
  }
}

///|
/// Whether this carries nothing at all. An empty module is refused before it
/// reaches a backend, and the two forms are empty for different reasons.
pub fn ShaderSource::is_empty(self : ShaderSource) -> Bool {
  match self {
    Wgsl(text) => text.is_empty()
    SpirV(words) => words.length() == 0
  }
}
