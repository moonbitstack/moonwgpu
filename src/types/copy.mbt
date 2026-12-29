// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#doc(hidden)
pub extend MapState with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend MapState with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend ResolveQuerySet with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DrawIndirect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DrawIndexedIndirect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend DispatchIndirect with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend RenderBundle with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend BufferUsages with BitOr::{lor}

///|
#doc(hidden)
pub extend BufferUsages with BitAnd::{land}

///|
#doc(hidden)
pub extend BufferUsages with Sub::{sub}

///|
#doc(hidden)
pub extend TextureUsages with BitOr::{lor}

///|
#doc(hidden)
pub extend TextureUsages with BitAnd::{land}

///|
#doc(hidden)
pub extend TextureUsages with Sub::{sub}

///|
#doc(hidden)
pub extend ShaderStages with BitOr::{lor}

///|
#doc(hidden)
pub extend ShaderStages with BitAnd::{land}

///|
#doc(hidden)
pub extend ColorWrites with BitOr::{lor}

///|
#doc(hidden)
pub extend ColorWrites with BitAnd::{land}

///|
#doc(hidden)
pub extend MapMode with BitOr::{lor}

///|
#doc(hidden)
pub extend MapMode with BitAnd::{land}

///|
#doc(hidden)
pub extend Features with BitOr::{lor}

///|
#doc(hidden)
pub extend Features with BitAnd::{land}

///|
#doc(hidden)
pub extend Extent3d with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend Extent3d with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend Origin3d with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend Origin3d with @debug.Debug::{to_repr}

///|
#doc(hidden)
pub extend Color with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend Color with @debug.Debug::{to_repr}

// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// A derived implementation of `Eq`, `Debug` or `Show` is also reachable as a
// method of the type, which the toolchain reports as a deprecated form of
// promotion unless it is declared here. The declarations stay out of the API
// reference: `==`, `Debug` and interpolation are the ways in.

///|
#doc(hidden)
pub extend BufferUsages with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureUsages with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ShaderStages with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ColorWrites with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend MapMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureFormat with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend SampleType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend StorageAccess with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend FormatAspect with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend FeatureName with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend Features with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend Limits with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend VertexFormat with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend VertexDataType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend VertexFormatInfo with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureDimension with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureViewDimension with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureAspect with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend PrimitiveTopology with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend FrontFace with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CullMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend IndexFormat with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CompareFunction with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend StencilOperation with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BlendFactor with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BlendOperation with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend AddressMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend FilterMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend SamplerBindingType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BufferBindingType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend StorageTextureAccess with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend StoreOp with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend LoadOp with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend QueryType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend CompilationMessageType with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend DeviceLostReason with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ErrorFilter with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend PowerPreference with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BackendKind with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend PipelineErrorReason with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ShaderSourceKind with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend VertexStepMode with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend DrawArguments with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend DrawIndexedArguments with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend DispatchArguments with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend ErrorKind with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend BufferId with Eq::{equal, not_equal}

///|
#doc(hidden)
pub extend TextureId with Eq::{equal, not_equal}
