// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A buffer as this backend holds it.
pub struct BufferRecord {
  handle : Int64
  descriptor : @types.BufferDescriptor
  mut destroyed : Bool
}

///|
/// A texture as this backend holds it, with the layout of each mip level.
///
/// The layout is the one piece of state Vulkan requires a caller to keep: a
/// barrier may only name the layout the subresource is already in, and a wrong
/// answer is undefined behaviour rather than an error the driver reports. So it
/// is kept here, next to the descriptor, and every transition goes through
/// `transition`.
pub struct TextureRecord {
  handle : Int64
  descriptor : @types.TextureDescriptor
  format : Int64
  layouts : Array[Int32]
  mut destroyed : Bool
}

///|
pub struct ViewRecord {
  handle : Int64
  texture : UInt64
  format : Int64
  descriptor : @types.TextureViewDescriptor
}

///|
pub struct SetLayoutRecord {
  handle : Int64
  descriptor : @types.BindGroupLayoutDescriptor
}

///|
pub struct SetRecord {
  handle : Int64
  layout : UInt64
  descriptor : @types.BindGroupDescriptor
}

///|
pub struct PipelineLayoutRecord {
  handle : Int64
  descriptor : @types.PipelineLayoutDescriptor
}

///|
pub struct PipelineRecord {
  handle : Int64
  label : String
  compute : Bool
}

///|
/// A shader module. A module written in WGSL arrives here without a Vulkan
/// module, because compiling WGSL is the shader compiler's job and this
/// backend has none; the messages say so, and a pipeline built on it refuses.
pub struct ShaderRecord {
  handle : Int64
  descriptor : @types.ShaderModuleDescriptor
  messages : Array[@types.CompilationMessage]
}

///|
pub struct QueryRecord {
  handle : Int64
  descriptor : @types.QuerySetDescriptor
}

///|
/// The Vulkan backend.
///
/// One `VkInstance` and one `VkDevice` per `Backend`, created on the first
/// adapter the loader reports. Every object the layer above makes has a record
/// here: the Vulkan handle, the descriptor it came from, and — for a texture —
/// the layout of each subresource.
pub struct Backend {
  mut instance : Int64
  mut device : Int64
  device_name : String
  driver_version : Int64
  api_version : Int64
  dynamic_rendering : Bool
  samplers_anisotropic : Bool
  reason : String
  buffers : Map[UInt64, BufferRecord]
  textures : Map[UInt64, TextureRecord]
  views : Map[UInt64, ViewRecord]
  samplers : Map[UInt64, Int64]
  shaders : Map[UInt64, ShaderRecord]
  set_layouts : Map[UInt64, SetLayoutRecord]
  sets : Map[UInt64, SetRecord]
  pipeline_layouts : Map[UInt64, PipelineLayoutRecord]
  pipelines : Map[UInt64, PipelineRecord]
  queries : Map[UInt64, QueryRecord]
  submissions : Array[Int32]
  mut next_id : UInt64
}

///|
/// Open the backend: the loader, the first device it reports, and the command
/// pool every submission goes through.
///
/// A machine without a Vulkan loader, without a device, or without dynamic
/// rendering gets a backend that says so and refuses every call, rather than a
/// panic at the first draw.
pub fn open() -> Backend {
  let backend = {
    instance: 0L,
    device: 0L,
    device_name: "",
    driver_version: 0L,
    api_version: 0L,
    dynamic_rendering: false,
    samplers_anisotropic: false,
    reason: "",
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
    samplers: Map([]),
    shaders: Map([]),
    set_layouts: Map([]),
    sets: Map([]),
    pipeline_layouts: Map([]),
    pipelines: Map([]),
    queries: Map([]),
    submissions: [],
    next_id: 1UL,
  }
  if vk_available() == 0 {
    return { ..backend, reason: "vulkan: \{last_error()}", }
  }
  let instance = vk_instance_create()
  if instance == 0L {
    return { ..backend, reason: "vulkan: \{last_error()}", }
  }
  if vk_device_count(instance) == 0 {
    vk_instance_destroy(instance)
    return {
      ..backend,
      reason: "vulkan: the loader reports no physical device",
    }
  }
  let info = FixedArray::make(512, b'\x00')
  let length = vk_physical_info(instance, 0, info).to_int()
  let name = if length > 0 {
    let bytes = FixedArray::make(length, b'\x00')
    for i in 0..<length {
      bytes[i] = info[i]
    }
    @utf8.decode_lossy(Bytes::from_array(bytes)[:])
  } else {
    ""
  }
  let numbers = FixedArray::make(4, 0L)
  for i in 0..<4 {
    let mut value = 0L
    for byte in 0..<8 {
      let shift = (byte * 8).to_int()
      value = value | (info[256 + i * 8 + byte].to_int64() << shift)
    }
    numbers[i] = value
  }
  let report = FixedArray::make(32, 0L)
  let device = vk_device_create(instance, 0, report)
  if device == 0L {
    let reason = last_error()
    vk_instance_destroy(instance)
    return { ..backend, reason: "vulkan: \{reason}", }
  }
  {
    ..backend,
    instance,
    device,
    device_name: name,
    driver_version: numbers[1],
    api_version: numbers[0],
    dynamic_rendering: report[0] != 0L,
    samplers_anisotropic: report[1] != 0L,
  }
}

///|
/// Whether this backend can do anything at all.
pub fn Backend::available(self : Backend) -> Bool {
  self.device != 0L
}

///|
/// Why it cannot, in the words of whoever opened it.
pub fn Backend::reason(self : Backend) -> String {
  if self.reason.is_empty() && !self.available() {
    "vulkan: the backend was never opened"
  } else {
    self.reason
  }
}

///|
/// The name the driver gave the device, as in `"llvmpipe (LLVM 21.1.8, 256
/// bits)"`.
pub fn Backend::device_name(self : Backend) -> String {
  self.device_name
}

///|
/// The API version the driver reports, as `major << 22 | minor << 12 | patch`.
pub fn Backend::api_version(self : Backend) -> Int64 {
  self.api_version
}

///|
/// The driver version, whose meaning the vendor decides.
pub fn Backend::driver_version(self : Backend) -> Int64 {
  self.driver_version
}

///|
/// Release everything this backend made, then the device and the instance.
///
/// A WebGPU object has no destructor of its own beyond `destroy`, so this is
/// where a test's resources go when it is finished with them.
pub fn Backend::close(self : Backend) -> Unit {
  if self.device != 0L {
    ignore(vk_device_wait(self.device))
    for _, record in self.pipelines {
      vk_pipeline_destroy(record.handle)
    }
    for _, record in self.sets {
      vk_set_destroy(record.handle)
    }
    for _, record in self.pipeline_layouts {
      vk_pipeline_layout_destroy(record.handle)
    }
    for _, record in self.set_layouts {
      vk_set_layout_destroy(record.handle)
    }
    for _, record in self.shaders {
      if record.handle != 0L {
        vk_shader_destroy(record.handle)
      }
    }
    for _, handle in self.samplers {
      vk_sampler_destroy(handle)
    }
    for _, record in self.views {
      vk_view_destroy(record.handle)
    }
    for _, record in self.textures {
      if !record.destroyed {
        vk_texture_destroy(record.handle)
      }
    }
    for _, record in self.buffers {
      if !record.destroyed {
        vk_buffer_destroy(record.handle)
      }
    }
    for _, record in self.queries {
      vk_queries_destroy(record.handle)
    }
    vk_device_destroy(self.device)
    self.device = 0L
  }
  if self.instance != 0L {
    vk_instance_destroy(self.instance)
    self.instance = 0L
  }
}
