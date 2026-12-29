// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#doc(hidden)
pub extend BindingLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupLayoutEntry with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupLayoutDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PipelineLayoutDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferBinding with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindingResource with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupEntry with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexAttribute with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexBufferLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BlendComponent with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BlendState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ColorTargetState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FragmentState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PrimitiveState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DepthBiasState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StencilFaceState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StencilState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DepthStencilState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend MultisampleState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderPipelineDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ComputePipelineDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TexelCopyBufferLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TexelCopyBufferInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TexelCopyTextureInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ColorAttachment with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DepthStencilAttachment with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PassTimestampWrites with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderPassDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ComputePassDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyBufferToBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyBufferToTexture with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyTextureToBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyTextureToTexture with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ClearBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ClearTexture with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend Command with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderPassCommand with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderCommand with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetBindGroup with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetVertexBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetIndexBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetViewport with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetScissorRect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend WriteTimestamp with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ComputePassCommand with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ComputeCommand with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CommandBuffer with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureFormat with Show::{to_string, output}

///|
#doc(hidden)
pub extend VertexFormat with Show::{to_string, output}

///|
#doc(hidden)
pub extend PredefinedColorSpace with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend PredefinedColorSpace with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ExternalTextureId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ExternalTextureId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CompilationMessage with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CompilationMessage with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CompilationInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ExternalImage with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ExternalTextureDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SetImmediates with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyExternalImageSourceInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CopyExternalImageDestInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ShaderSource with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CanvasAlphaMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CanvasAlphaMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ToneMappingMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ToneMappingMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CanvasToneMapping with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CanvasToneMapping with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SurfaceConfiguration with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SurfaceCapabilities with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SurfaceFrame with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DeviceLostInfo with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend DeviceLostInfo with @debug.Debug::{to_repr}
