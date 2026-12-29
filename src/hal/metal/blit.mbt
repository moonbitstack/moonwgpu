// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub impl @hal.Hal for Backend with fn submit(self, commands) -> Unit raise @hal.HalError {
  self.require_available()
  if mtl_command_begin(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  errdefer mtl_command_abort(self.queue) |> ignore
  for command in commands {
    match command {
      @types.Command::CopyBufferToBuffer(copy) => {
        let source = self.buffer(copy.source)
        let destination = self.buffer(copy.destination)
        if mtl_blit_copy_buffer(
            self.queue,
            source.handle,
            copy.source_offset.reinterpret_as_uint().to_uint64(),
            destination.handle,
            copy.destination_offset.reinterpret_as_uint().to_uint64(),
            copy.size.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::ClearBuffer(clear) => {
        let buffer = self.buffer(clear.buffer)
        if mtl_blit_fill_buffer(
            self.queue,
            buffer.handle,
            clear.offset.reinterpret_as_uint().to_uint64(),
            clear.size.reinterpret_as_uint().to_uint64(),
            b'\x00',
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::CopyBufferToTexture(copy) => {
        let buffer = self.buffer(copy.source.buffer)
        let texture = self.texture(copy.destination.texture)
        let row_bytes = match copy.source.layout.bytes_per_row {
          Some(value) => value
          None =>
            texture.descriptor.format.bytes_per_row(width=copy.copy_size.width)
        }
        let image_bytes = row_bytes *
          copy.source.layout.rows_per_image.unwrap_or(copy.copy_size.height)
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_copy_buffer_to_texture(
              self.queue,
              buffer.handle,
              copy.source.layout.offset.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
              image_bytes.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
              texture.handle,
              0UL,
              copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let offset = copy.source.layout.offset + layer * image_bytes
            let slice = copy.destination.origin.z + layer
            if mtl_blit_copy_buffer_to_texture(
                self.queue,
                buffer.handle,
                offset.reinterpret_as_uint().to_uint64(),
                row_bytes.reinterpret_as_uint().to_uint64(),
                image_bytes.reinterpret_as_uint().to_uint64(),
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                texture.handle,
                slice.reinterpret_as_uint().to_uint64(),
                copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::CopyTextureToBuffer(copy) => {
        let texture = self.texture(copy.source.texture)
        let buffer = self.buffer(copy.destination.buffer)
        let row_bytes = match copy.destination.layout.bytes_per_row {
          Some(value) => value
          None =>
            texture.descriptor.format.bytes_per_row(width=copy.copy_size.width)
        }
        let image_bytes = row_bytes *
          copy.destination.layout.rows_per_image.unwrap_or(
            copy.copy_size.height,
          )
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_copy_texture_to_buffer(
              self.queue,
              texture.handle,
              0UL,
              copy.source.mip_level.reinterpret_as_uint().to_uint64(),
              copy.source.origin.x.reinterpret_as_uint().to_uint64(),
              copy.source.origin.y.reinterpret_as_uint().to_uint64(),
              copy.source.origin.z.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
              buffer.handle,
              copy.destination.layout.offset.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
              image_bytes.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let offset = copy.destination.layout.offset + layer * image_bytes
            let slice = copy.source.origin.z + layer
            if mtl_blit_copy_texture_to_buffer(
                self.queue,
                texture.handle,
                slice.reinterpret_as_uint().to_uint64(),
                copy.source.mip_level.reinterpret_as_uint().to_uint64(),
                copy.source.origin.x.reinterpret_as_uint().to_uint64(),
                copy.source.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                buffer.handle,
                offset.reinterpret_as_uint().to_uint64(),
                row_bytes.reinterpret_as_uint().to_uint64(),
                image_bytes.reinterpret_as_uint().to_uint64(),
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::CopyTextureToTexture(copy) => {
        let source = self.texture(copy.source.texture)
        let destination = self.texture(copy.destination.texture)
        let src_3d = source.descriptor.dimension == @types.TextureDimension::D3
        let dst_3d = destination.descriptor.dimension ==
          @types.TextureDimension::D3
        if src_3d && dst_3d {
          if mtl_blit_copy_texture_to_texture(
              self.queue,
              source.handle,
              0UL,
              copy.source.mip_level.reinterpret_as_uint().to_uint64(),
              copy.source.origin.x.reinterpret_as_uint().to_uint64(),
              copy.source.origin.y.reinterpret_as_uint().to_uint64(),
              copy.source.origin.z.reinterpret_as_uint().to_uint64(),
              destination.handle,
              0UL,
              copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let src_slice = if src_3d {
              0
            } else {
              copy.source.origin.z + layer
            }
            let src_z = if src_3d { copy.source.origin.z + layer } else { 0 }
            let dst_slice = if dst_3d {
              0
            } else {
              copy.destination.origin.z + layer
            }
            let dst_z = if dst_3d {
              copy.destination.origin.z + layer
            } else {
              0
            }
            if mtl_blit_copy_texture_to_texture(
                self.queue,
                source.handle,
                src_slice.reinterpret_as_uint().to_uint64(),
                copy.source.mip_level.reinterpret_as_uint().to_uint64(),
                copy.source.origin.x.reinterpret_as_uint().to_uint64(),
                copy.source.origin.y.reinterpret_as_uint().to_uint64(),
                src_z.reinterpret_as_uint().to_uint64(),
                destination.handle,
                dst_slice.reinterpret_as_uint().to_uint64(),
                copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
                dst_z.reinterpret_as_uint().to_uint64(),
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::ClearTexture(clear) => {
        let texture = self.texture(clear.texture)
        let row_bytes = texture.descriptor.format.bytes_per_row(
          width=clear.size.width,
        )
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_clear_texture(
              self.queue,
              texture.handle,
              clear.mip_level.reinterpret_as_uint().to_uint64(),
              0UL,
              clear.origin.x.reinterpret_as_uint().to_uint64(),
              clear.origin.y.reinterpret_as_uint().to_uint64(),
              clear.origin.z.reinterpret_as_uint().to_uint64(),
              clear.size.width.reinterpret_as_uint().to_uint64(),
              clear.size.height.reinterpret_as_uint().to_uint64(),
              clear.size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<clear.size.depth_or_array_layers {
            let slice = clear.origin.z + layer
            if mtl_blit_clear_texture(
                self.queue,
                texture.handle,
                clear.mip_level.reinterpret_as_uint().to_uint64(),
                slice.reinterpret_as_uint().to_uint64(),
                clear.origin.x.reinterpret_as_uint().to_uint64(),
                clear.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
                clear.size.width.reinterpret_as_uint().to_uint64(),
                clear.size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                row_bytes.reinterpret_as_uint().to_uint64(),
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::ResolveQuerySet(resolve) => {
        let qs = self.query_set(resolve.query_set)
        let dst = self.buffer(resolve.destination)
        if mtl_blit_resolve_query_set(
            self.queue,
            qs.handle,
            resolve.first_query.reinterpret_as_uint().to_uint64(),
            resolve.query_count.reinterpret_as_uint().to_uint64(),
            dst.handle,
            resolve.destination_offset.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::RenderPass(pass) => self.submit_render_pass(pass)
      @types.Command::ComputePass(pass) => self.submit_compute_pass(pass)
    }
  }
  if mtl_command_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
priv struct RenderEncodingState {
  mut pipeline : RenderPipelineRecord?
  bound_groups : Map[Int32, @types.SetBindGroup]
  mut bindings_dirty : Bool
  immediates : FixedArray[Byte]
  mut immediates_len : Int32
  mut immediates_dirty : Bool
  mut index_buffer : Int64?
  mut index_format : @types.IndexFormat
  mut index_offset : UInt64
}
