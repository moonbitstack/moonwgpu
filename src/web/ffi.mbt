// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Browser `GPUAdapterInfo` metadata exposed by a `WebPort`.
#derive(Eq, Debug)
pub(all) struct WebAdapterInfo {
  vendor : String
  architecture : String
  device : String
  description : String
  is_fallback : Bool
}

///|
pub fn WebAdapterInfo::new(
  vendor~ : String = "webgpu",
  architecture~ : String = "",
  device~ : String = "",
  description~ : String = "navigator.gpu",
  is_fallback~ : Bool = false,
) -> WebAdapterInfo {
  { vendor, architecture, device, description, is_fallback, }
}

///|
/// Zero-copy view descriptor for mapped `ArrayBuffer` / `Uint8Array` ranges.
#derive(Eq, Debug)
pub(all) struct WebBufferView {
  buffer : @types.BufferId
  offset : Int32
  size : Int32
  writable : Bool
}

///|
pub fn WebBufferView::new(
  buffer~ : @types.BufferId,
  offset~ : Int32 = 0,
  size~ : Int32,
  writable~ : Bool = false,
) -> WebBufferView {
  { buffer, offset, size, writable, }
}

///|
/// Browser external frame source imported into `GPUExternalTexture`.
#derive(Eq, Debug)
pub(all) enum WebExternalSource {
  HtmlVideoElement(id~ : String)
  VideoFrame(id~ : UInt64)
  ImageBitmap(id~ : UInt64)
}

///|
/// Which browser canvas surface backs a `WebCanvas`.
#derive(Eq, Debug)
pub(all) enum WebCanvasTarget {
  HtmlCanvasElement(selector~ : String)
  OffscreenCanvas(id~ : UInt64)
}

///|
/// Logical opcodes crossing the injectable JS/Wasm bridge boundary.
#derive(Eq, Debug)
pub(all) enum WebOp {
  RequestAdapter
  RequestDevice
  MapAsync
  OnSubmittedWorkDone
  CreateRenderPipelineAsync
  CreateComputePipelineAsync
  ConfigureCanvas
  AcquireCanvasTexture
  PresentCanvasTexture
  ImportExternalTexture
}

///|
/// Stable string opcode name for diagnostics and JS bridge dispatch.
pub fn WebOp::label(self : WebOp) -> String {
  match self {
    RequestAdapter => "requestAdapter"
    RequestDevice => "requestDevice"
    MapAsync => "mapAsync"
    OnSubmittedWorkDone => "onSubmittedWorkDone"
    CreateRenderPipelineAsync => "createRenderPipelineAsync"
    CreateComputePipelineAsync => "createComputePipelineAsync"
    ConfigureCanvas => "configureCanvas"
    AcquireCanvasTexture => "acquireCanvasTexture"
    PresentCanvasTexture => "presentCanvasTexture"
    ImportExternalTexture => "importExternalTexture"
  }
}
