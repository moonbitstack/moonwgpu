// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub impl @hal.Hal for Backend with fn submit(self, commands) -> Unit raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  for cmd in commands {
    match cmd {
      @types.Command::CopyBufferToBuffer(copy) => {
        let src = match self.buffers.get(copy.source.raw()) {
          Some(r) => r
          None => raise @hal.HalError::missing("source buffer")
        }
        let dst = match self.buffers.get(copy.destination.raw()) {
          Some(r) => r
          None => raise @hal.HalError::missing("destination buffer")
        }
        ignore(
          gl_buffer_copy(
            self.context,
            src.handle,
            copy.source_offset,
            dst.handle,
            copy.destination_offset,
            copy.size,
          ),
        )
      }
      @types.Command::RenderPass(rp) =>
        for att in rp.color_attachments {
          if att.load_op == @types.LoadOp::Clear {
            match self.views.get(att.view.raw()) {
              Some(v) =>
                match self.textures.get(v.texture_id) {
                  Some(tex) =>
                    ignore(
                      gl_texture_clear_rgba(
                        self.context,
                        tex.handle,
                        Float::from_double(att.clear_value.r),
                        Float::from_double(att.clear_value.g),
                        Float::from_double(att.clear_value.b),
                        Float::from_double(att.clear_value.a),
                      ),
                    )
                  None => ()
                }
              None => ()
            }
          }
        }
      @types.Command::ComputePass(cp) => {
        let mut cur_prog = 0L
        let bound_bindings : Array[Int32] = []
        let bound_buffers : Array[Int64] = []
        for ccmd in cp.commands {
          match ccmd {
            @types.ComputeCommand::SetPipeline(pid) =>
              match self.compute_pipelines.get(pid.raw()) {
                Some(p) => cur_prog = p.program
                None => raise @hal.HalError::missing("compute pipeline")
              }
            @types.ComputeCommand::SetBindGroup(sg) =>
              match self.bind_groups.get(sg.group.raw()) {
                Some(bg) =>
                  for entry in bg.entries {
                    match entry.resource {
                      @types.BindingResource::Buffer(bb) =>
                        match self.buffers.get(bb.buffer.raw()) {
                          Some(buf) => {
                            bound_bindings.push(entry.binding)
                            bound_buffers.push(buf.handle)
                          }
                          None => ()
                        }
                      _ => ()
                    }
                  }
                None => ()
              }
            @types.ComputeCommand::DispatchWorkgroups(d) =>
              if cur_prog != 0L {
                let n = bound_bindings.length()
                let b_arr = FixedArray::from_array(bound_bindings)
                let h_arr = FixedArray::from_array(bound_buffers)
                if gl_compute_dispatch(
                    self.context,
                    cur_prog,
                    b_arr,
                    h_arr,
                    n,
                    d.x,
                    d.y,
                    d.z,
                  ) ==
                  0 {
                  raise @hal.HalError::failed(last_gl_error())
                }
              }
            _ => ()
          }
        }
      }
      _ => ()
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn wait(self) -> Unit raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason_str)
  }
  if gl_finish(self.context) == 0 {
    raise @hal.HalError::failed("gles: glFinish failed")
  }
}

///|
/// Every texel of one mip level, packed row by row.
pub fn Backend::texture_bytes(
  self : Backend,
  id : @types.TextureId,
  mip_level~ : Int32 = 0,
) -> Array[Byte] raise @hal.HalError {
  let rec = match self.textures.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("texture")
  }
  let extent = @types.Extent3d::new(
    width=rec.descriptor.size.width,
    height=rec.descriptor.size.height,
  )
  let bytes = self.read_texture(id, @types.Origin3d::new(), extent, mip_level)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Every byte of a buffer.
pub fn Backend::buffer_bytes(
  self : Backend,
  id : @types.BufferId,
) -> Array[Byte] raise @hal.HalError {
  let rec = match self.buffers.get(id.raw()) {
    Some(r) => r
    None => raise @hal.HalError::missing("buffer")
  }
  let bytes = self.read_buffer(id, 0, rec.descriptor.size)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Lift the `@hal.Hal` trait methods onto `Backend`.
#doc(hidden)
pub extend Backend with @hal.Hal::{
  name,
  limits,
  features,
  create_buffer,
  destroy_buffer,
  write_buffer,
  read_buffer,
  create_texture,
  adopt_texture,
  destroy_texture,
  create_texture_view,
  create_sampler,
  create_shader_module,
  compilation_info,
  create_bind_group_layout,
  create_bind_group,
  create_pipeline_layout,
  create_render_pipeline,
  create_compute_pipeline,
  create_query_set,
  create_external_texture,
  destroy_external_texture,
  submit,
  wait,
  read_texture,
  write_texture,
}
