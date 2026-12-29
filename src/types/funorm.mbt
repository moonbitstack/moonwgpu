// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// What a shader may sample a texture of this format as, `GPUTextureSampleType`.
#derive(Eq, Debug)
pub(all) enum SampleType {
  Float
  UnfilterableFloat
  Uint
  Sint
  Depth
}

///|
/// Which `GPUStorageTextureAccess` values the format offers. `None` means the
/// format cannot be a storage texture at all.
#derive(Eq, Debug)
pub(all) enum StorageAccess {
  None
  WriteOnly
  ReadOnly
  Both
}

///|
/// The aspects a format has. A depth-stencil format is one texture with two
/// aspects; a view selects one of them.
#derive(Eq, Debug)
pub(all) enum FormatAspect {
  Color
  DepthOnly
  StencilOnly
  DepthStencil
}

///|
/// Everything the specification says about one `GPUTextureFormat`.
///
/// The values come from the tables "Texture format capabilities" and "Depth
/// and stencil format capabilities" of the specification; the features named
/// here are the ones that must be enabled before a texture of the format can
/// be created at all. The storage column records what the format offers under
/// `core-features-and-limits`; the tiered storage extensions are not modelled
/// yet.
#derive(Debug)
pub(all) struct FormatInfo {
  block_width : Int32
  block_height : Int32
  bytes_per_block : Int32
  bytes_per_sample : Int32
  sample_type : SampleType
  aspect : FormatAspect
  render_attachment : Bool
  blendable : Bool
  multisample : Bool
  resolve : Bool
  storage : StorageAccess
  copy_src : Bool
  copy_dst : Bool
  feature : FeatureName?
}

///|
/// Capabilities of `self`.
pub fn TextureFormat::info(self : TextureFormat) -> FormatInfo {
  match self {
    R8unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 1,
        bytes_per_sample: 1,
        sample_type: SampleType::Float,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: true,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R8snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 1,
        bytes_per_sample: 1,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: false,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R8uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 1,
        bytes_per_sample: 1,
        sample_type: SampleType::Uint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R8sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 1,
        bytes_per_sample: 1,
        sample_type: SampleType::Sint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R16unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: Some(FeatureName::TextureFormatsTier1),
      }
    R16snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: Some(FeatureName::TextureFormatsTier1),
      }
    R16uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Uint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R16sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Sint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R16float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Float,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: true,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg8unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Float,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: true,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg8snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: false,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg8uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Uint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg8sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 2,
        sample_type: SampleType::Sint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R32uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
        sample_type: SampleType::Uint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R32sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
        sample_type: SampleType::Sint,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    R32float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg16unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: Some(FeatureName::TextureFormatsTier1),
      }
    Rg16snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: Some(FeatureName::TextureFormatsTier1),
      }
    _ => self.info_float()
  }
}
