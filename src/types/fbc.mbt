// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Capabilities for compressed texture formats (BC, ETC2, EAC, ASTC).
fn TextureFormat::compressed_format_info(self : TextureFormat) -> FormatInfo {
  match self {
    Bc1RgbaUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc1RgbaUnormSrgb =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc2RgbaUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc2RgbaUnormSrgb =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc3RgbaUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc3RgbaUnormSrgb =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc4RUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc4RSnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc5RgUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc5RgSnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc6hRgbUfloat =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc6hRgbFloat =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc7RgbaUnorm =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Bc7RgbaUnormSrgb =>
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
        feature: Some(FeatureName::TextureCompressionBc),
      }
    Etc2Rgb8unorm =>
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
    Etc2Rgb8unormSrgb =>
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
    Etc2Rgb8a1unorm =>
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
    Etc2Rgb8a1unormSrgb =>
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
    _ => self.compressed_etc_info()
  }
}
