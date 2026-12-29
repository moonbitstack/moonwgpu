// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Capabilities for ETC2/EAC compressed texture formats.
fn TextureFormat::compressed_etc_info(self : TextureFormat) -> FormatInfo {
  match self {
    Etc2Rgba8unorm =>
      {
        block_width: 4,
        block_height: 4,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    Etc2Rgba8unormSrgb =>
      {
        block_width: 4,
        block_height: 4,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    EacR11unorm =>
      {
        block_width: 4,
        block_height: 4,
        bytes_per_block: 8,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    EacR11snorm =>
      {
        block_width: 4,
        block_height: 4,
        bytes_per_block: 8,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    EacRg11unorm =>
      {
        block_width: 4,
        block_height: 4,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    EacRg11snorm =>
      {
        block_width: 4,
        block_height: 4,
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
        feature: Some(FeatureName::TextureCompressionEtc2),
      }
    Astc4x4Unorm =>
      {
        block_width: 4,
        block_height: 4,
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
    Astc4x4UnormSrgb =>
      {
        block_width: 4,
        block_height: 4,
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
    Astc5x4Unorm =>
      {
        block_width: 5,
        block_height: 4,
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
    Astc5x4UnormSrgb =>
      {
        block_width: 5,
        block_height: 4,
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
    Astc5x5Unorm =>
      {
        block_width: 5,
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
    Astc5x5UnormSrgb =>
      {
        block_width: 5,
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
    Astc6x5Unorm =>
      {
        block_width: 6,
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
    Astc6x5UnormSrgb =>
      {
        block_width: 6,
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
    Astc6x6Unorm =>
      {
        block_width: 6,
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
    Astc6x6UnormSrgb =>
      {
        block_width: 6,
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
    Astc8x5Unorm =>
      {
        block_width: 8,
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
    Astc8x5UnormSrgb =>
      {
        block_width: 8,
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
    _ => self.compressed_astc_info()
  }
}
