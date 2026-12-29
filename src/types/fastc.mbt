// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Capabilities for ASTC compressed texture formats.
fn TextureFormat::compressed_astc_info(self : TextureFormat) -> FormatInfo {
  match self {
    Astc8x6Unorm =>
      {
        block_width: 8,
        block_height: 6,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc8x6UnormSrgb =>
      {
        block_width: 8,
        block_height: 6,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc8x8Unorm =>
      {
        block_width: 8,
        block_height: 8,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc8x8UnormSrgb =>
      {
        block_width: 8,
        block_height: 8,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x5Unorm =>
      {
        block_width: 10,
        block_height: 5,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x5UnormSrgb =>
      {
        block_width: 10,
        block_height: 5,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x6Unorm =>
      {
        block_width: 10,
        block_height: 6,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x6UnormSrgb =>
      {
        block_width: 10,
        block_height: 6,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x8Unorm =>
      {
        block_width: 10,
        block_height: 8,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x8UnormSrgb =>
      {
        block_width: 10,
        block_height: 8,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x10Unorm =>
      {
        block_width: 10,
        block_height: 10,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc10x10UnormSrgb =>
      {
        block_width: 10,
        block_height: 10,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc12x10Unorm =>
      {
        block_width: 12,
        block_height: 10,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc12x10UnormSrgb =>
      {
        block_width: 12,
        block_height: 10,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc12x12Unorm =>
      {
        block_width: 12,
        block_height: 12,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    Astc12x12UnormSrgb =>
      {
        block_width: 12,
        block_height: 12,
        bytes_per_block: 16,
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
        feature: Some(FeatureName::TextureCompressionAstc),
      }
    _ => abort("unreachable")
  }
}
