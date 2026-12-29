// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Float and packed color format capabilities.
fn TextureFormat::info_float(self : TextureFormat) -> FormatInfo {
  match self {
    Rg16uint =>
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
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg16sint =>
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
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg16float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 4,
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
    Rgba8unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Rgba8unormSrgb =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Rgba8snorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: false,
        blendable: true,
        multisample: true,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rgba8uint =>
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
    Rgba8sint =>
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
    Bgra8unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Bgra8unormSrgb =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Rgb9e5ufloat =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 0,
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
    Rgb10a2uint =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Rgb10a2unorm =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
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
    Rg11b10ufloat =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 4,
        bytes_per_sample: 8,
        sample_type: SampleType::UnfilterableFloat,
        aspect: FormatAspect::Color,
        render_attachment: false,
        blendable: false,
        multisample: false,
        resolve: false,
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: Some(FeatureName::Rg11b10ufloatRenderable),
      }
    Rg32uint =>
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
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg32sint =>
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
        storage: StorageAccess::None,
        copy_src: true,
        copy_dst: true,
        feature: None,
      }
    Rg32float =>
      {
        block_width: 1,
        block_height: 1,
        bytes_per_block: 8,
        bytes_per_sample: 8,
        sample_type: SampleType::UnfilterableFloat,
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
    Rgba16unorm =>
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
    _ => self.info_depth()
  }
}
