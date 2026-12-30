// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The queue work is submitted to.
///
/// Writes through the queue happen before the next submission, which is why
/// `write_buffer` and `write_texture` take effect without a command buffer.
/// https://www.w3.org/TR/webgpu/#gpiqueue
pub struct Queue {
  device : Device
  label : String
}

///|
/// The queue's label.
pub fn Queue::label(self : Queue) -> String {
  self.label
}

///|
/// Write bytes into a buffer before the next submission.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-writebuffer
pub fn Queue::write_buffer(
  self : Queue,
  buffer~ : Buffer,
  offset~ : Int32,
  data~ : Bytes,
) -> Unit raise @core.Refused {
  self.device.hub.check_device(buffer.device.hub, "buffer")
  self.device.hub.write_buffer(buffer.id, offset, data)
}

///|
/// Write a `BytesView` slice into a buffer before the next submission.
pub fn Queue::write_buffer_view(
  self : Queue,
  buffer~ : Buffer,
  offset~ : Int32,
  data~ : BytesView,
) -> Unit raise @core.Refused {
  self.device.hub.check_device(buffer.device.hub, "buffer")
  self.device.hub.write_buffer(buffer.id, offset, data.to_owned())
}

///|
/// Write texels into a texture before the next submission. Unlike a copy
/// through a buffer, these rows need no 256-byte stride.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-writetexture
pub fn Queue::write_texture(
  self : Queue,
  destination~ : @types.TexelCopyTextureInfo,
  data~ : Bytes,
  layout~ : @types.TexelCopyBufferLayout = @types.TexelCopyBufferLayout::new(),
) -> Unit raise @core.Refused {
  self.device.hub.write_texture(destination, data, layout)
}

///|
/// Write a `BytesView` texel slice into a texture before the next submission.
pub fn Queue::write_texture_view(
  self : Queue,
  destination~ : @types.TexelCopyTextureInfo,
  data~ : BytesView,
  layout~ : @types.TexelCopyBufferLayout = @types.TexelCopyBufferLayout::new(),
) -> Unit raise @core.Refused {
  self.device.hub.write_texture(destination, data.to_owned(), layout)
}

///|
/// `copyExternalImageToTexture`: move the pixels of a decoded frame into a
/// texture, before the next submission.
///
/// The rows need no alignment of their own: the frame is copied texel by texel,
/// which is why the specification allows it on a queue rather than through a
/// buffer.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-copyexternalimagetotexture
pub fn Queue::copy_external_image_to_texture(
  self : Queue,
  source~ : @types.CopyExternalImageSourceInfo,
  destination~ : @types.CopyExternalImageDestInfo,
  copy_size~ : @types.Extent3d,
) -> Unit raise @core.Refused {
  self.device.hub.copy_external_image_to_texture(source, destination, copy_size)
}

///|
/// Wait until everything submitted so far has finished.
///
/// The specification returns a promise here because a real device works later.
/// This library keeps that wait explicit: synchronous backends return at once
/// and asynchronous backends block until their submitted work has completed.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-onsubmittedworkdone
pub fn Queue::on_submitted_work_done(self : Queue) -> Unit raise @core.Refused {
  self.device.hub.wait()
}

///|
/// Submit command buffers from this device in order. Every submission attempt
/// consumes all supplied buffers, even if validation fails. Record new buffers
/// to retry. The host receives the batch only after every command is valid.
/// https://www.w3.org/TR/webgpu/#dom-gpuqueue-submit
pub fn Queue::submit(
  self : Queue,
  command_buffers~ : Array[CommandBuffer],
) -> Unit raise @core.Refused {
  self.device.hub.submit_buffers(command_buffers)
}
