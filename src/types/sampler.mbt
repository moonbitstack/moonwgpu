// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// Every object a caller holds is identified by a value of one of these types.
// The backend allocates them; nothing else does, and nothing else needs to know
// how they are made. They are distinct types rather than one integer so that a
// buffer cannot be passed where a texture belongs.

///|
/// A `GPUShaderModuleDescriptor`.
#derive(Debug)
pub(all) struct ShaderModuleDescriptor {
  label : String
  code : ShaderSource
}

///|
/// A shader module written in WGSL.
pub fn ShaderModuleDescriptor::wgsl(
  source~ : String,
  label~ : String = "",
) -> ShaderModuleDescriptor {
  { label, code: ShaderSource::Wgsl(source), }
}

///|
/// A shader module whose WGSL has already been compiled to SPIR-V, little
/// endian words as a driver takes them.
pub fn ShaderModuleDescriptor::spirv(
  words~ : Bytes,
  label~ : String = "",
) -> ShaderModuleDescriptor {
  { label, code: ShaderSource::SpirV(words), }
}

///|
/// Which form the module is in.
pub fn ShaderModuleDescriptor::kind(
  self : ShaderModuleDescriptor,
) -> ShaderSourceKind {
  self.code.kind()
}

///|
/// A `GPUQuerySetDescriptor`.
#derive(Debug)
pub(all) struct QuerySetDescriptor {
  label : String
  kind : QueryType
  count : Int32
}

///|
pub fn QuerySetDescriptor::new(
  kind~ : QueryType,
  count~ : Int32,
  label~ : String = "",
) -> QuerySetDescriptor {
  { label, kind, count, }
}

///|
/// One `GPUCompilationMessage`: what a shader compiler said about one place in
/// a module.
///
/// `line_num` and `line_pos` are one-based, as in the specification; an offset
/// without a line has `line_num` zero.
#derive(Eq, Debug)
pub(all) struct CompilationMessage {
  message : String
  kind : CompilationMessageType
  line_num : Int32
  line_pos : Int32
  offset : Int32
  length : Int32
}

///|
pub fn CompilationMessage::new(
  message~ : String,
  kind~ : CompilationMessageType,
  line_num~ : Int32 = 1,
  line_pos~ : Int32 = 1,
  offset~ : Int32 = 0,
  length~ : Int32 = 0,
) -> CompilationMessage {
  { message, kind, line_num, line_pos, offset, length, }
}

///|
/// Whether this message stops the module from being built.
pub fn CompilationMessage::is_error(self : CompilationMessage) -> Bool {
  self.kind == CompilationMessageType::Error
}

///|
/// `GPUCompilationInfo`: everything the compiler said about one module, in the
/// order it said it.
#derive(Debug)
pub(all) struct CompilationInfo {
  messages : Array[CompilationMessage]
}

///|
pub fn CompilationInfo::new(
  messages~ : Array[CompilationMessage] = [],
) -> CompilationInfo {
  { messages, }
}

///|
/// Whether any message is an error, in which case the module cannot be used.
pub fn CompilationInfo::has_errors(self : CompilationInfo) -> Bool {
  for message in self.messages {
    if message.is_error() {
      return true
    }
  }
  false
}

///|
/// The pixels a host hands over for an external image.
///
/// The specification's source is an `HTMLVideoElement` or a `VideoFrame`; a
/// native host has neither, so it hands over the frame it decoded instead: the
/// size of the frame, the format its pixels are in, and the bytes themselves,
/// packed row by row with no padding.
#derive(Debug)
pub(all) struct ExternalImage {
  label : String
  size : Extent3d
  format : TextureFormat
  data : Bytes
}

///|
pub fn ExternalImage::new(
  size~ : Extent3d,
  format~ : TextureFormat,
  data~ : Bytes,
  label~ : String = "",
) -> ExternalImage {
  { label, size, format, data, }
}

///|
/// The bytes one row of this image occupies, with no padding.
pub fn ExternalImage::row_bytes(self : ExternalImage) -> Int32 {
  let info = self.format.info()
  let blocks = (self.size.width + info.block_width - 1) / info.block_width
  blocks * info.bytes_per_block
}

///|
/// A `GPUExternalTextureDescriptor`.
#derive(Debug)
pub(all) struct ExternalTextureDescriptor {
  label : String
  image : ExternalImage
  color_space : PredefinedColorSpace
}

///|
pub fn ExternalTextureDescriptor::new(
  image~ : ExternalImage,
  color_space~ : PredefinedColorSpace = PredefinedColorSpace::Srgb,
  label~ : String = "",
) -> ExternalTextureDescriptor {
  { label, image, color_space, }
}

///|
/// `GPUDeviceLostInfo`: why a device is gone, and what it said about it.
#derive(Eq, Debug)
pub(all) struct DeviceLostInfo {
  reason : DeviceLostReason
  message : String
}

///|
pub fn DeviceLostInfo::new(
  reason~ : DeviceLostReason = DeviceLostReason::Unknown,
  message~ : String = "",
) -> DeviceLostInfo {
  { reason, message, }
}
