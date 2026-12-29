// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Depth, stencil, and fallback format capabilities.
fn TextureFormat::info_depth(self : TextureFormat) -> FormatInfo {
  match self {
    Rgba16snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 8,
        bytes_per_sample: 8,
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
    Rgba16uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 8,
        bytes_per_sample: 8,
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
    Rgba16sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 8,
        bytes_per_sample: 8,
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
    Rgba16float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 8,
        bytes_per_sample: 8,
        sample_type: SampleType::Float,
        aspect: FormatAspect::Color,
        render_attachment: true,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::Both,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rgba32uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 16,
        bytes_per_sample: 16,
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
    Rgba32sint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 16,
        bytes_per_sample: 16,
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
    Rgba32float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 16,
        bytes_per_sample: 16,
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
    Stencil8 =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 1,
        bytes_per_sample: 0,
        sample_type: SampleType::Uint,
        aspect: FormatAspect::StencilOnly,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Depth16unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 2,
        bytes_per_sample: 0,
        sample_type: SampleType::Depth,
        aspect: FormatAspect::DepthOnly,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Depth24plus =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 0,
        sample_type: SampleType::Depth,
        aspect: FormatAspect::DepthOnly,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: false,
        copy_dst: false,
        feature: None,
      }
    Depth24plusStencil8 =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 0,
        sample_type: SampleType::Depth,
        aspect: FormatAspect::DepthStencil,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Depth32float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 0,
        sample_type: SampleType::Depth,
        aspect: FormatAspect::DepthOnly,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: false,
        feature: None,
      }
    Depth32floatStencil8 =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 0,
        sample_type: SampleType::Depth,
        aspect: FormatAspect::DepthStencil,
        render_attachment: false,
        blendable: false,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: false,
        feature: Some(FeatureName::Depth32floatStencil8),
      }
    _ => self.compressed_format_info()
  }
}
