// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#doc(hidden)
pub extend TextureViewId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend SamplerId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ShaderModuleId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BindGroupLayoutId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BindGroupId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend PipelineLayoutId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend RenderPipelineId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ComputePipelineId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend QuerySetId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BufferUsages with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureUsages with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ShaderStages with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ColorWrites with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend MapMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureFormat with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SampleType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StorageAccess with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FormatAspect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FeatureName with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend Features with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend Limits with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexFormat with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexDataType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexFormatInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureDimension with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureViewDimension with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureAspect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PrimitiveTopology with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FrontFace with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CullMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend IndexFormat with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CompareFunction with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StencilOperation with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BlendFactor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BlendOperation with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend AddressMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FilterMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SamplerBindingType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferBindingType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StorageTextureAccess with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StoreOp with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend LoadOp with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend QueryType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend CompilationMessageType with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DeviceLostReason with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ErrorFilter with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PowerPreference with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BackendKind with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PipelineErrorReason with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ShaderSourceKind with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend VertexStepMode with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DrawArguments with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DrawIndexedArguments with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DispatchArguments with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ErrorKind with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureViewId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SamplerId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ShaderModuleId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupLayoutId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BindGroupId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend PipelineLayoutId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderPipelineId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ComputePipelineId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend QuerySetId with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend FormatInfo with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureViewDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SamplerDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ShaderModuleDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend QuerySetDescriptor with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferBindingLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend SamplerBindingLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend TextureBindingLayout with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend StorageTextureBindingLayout with @debug.Debug::{to_repr}
