///|
fn hex2(b : Byte) -> String {
  let d = "0123456789abcdef"
  let v = b.to_int() & 0xff
  let buf = StringBuilder()
  buf.write_char(d[(v >> 4) & 0xf].to_char().unwrap_or('0'))
  buf.write_char(d[v & 0xf].to_char().unwrap_or('0'))
  buf.to_string()
}

///|
fn run_copy_map(device : @moonwgpu.Device) -> Bytes raise @core.Refused {
  let src = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=16,
      usage=@types.BufferUsages::copy_src() | @types.BufferUsages::copy_dst(),
    ),
  )
  let dst = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=16,
      usage=@types.BufferUsages::copy_dst() | @types.BufferUsages::map_read(),
    ),
  )
  device
  .queue()
  .write_buffer(buffer=src, offset=0, data=b"\xca\xfe\xba\xbe\x20\x26\x12\x07")
  let enc = device.create_command_encoder()
  enc.copy_buffer_to_buffer(
    source=src,
    source_offset=0,
    destination=dst,
    destination_offset=4,
    size=8,
  )
  device.queue().submit(command_buffers=[enc.finish()])
  dst.map_read()
  dst.get_mapped_range(offset=0, size=16)
}

///|
fn run_unaligned(device : @moonwgpu.Device) -> Unit raise @core.Refused {
  let src = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=32,
      usage=@types.BufferUsages::copy_src() | @types.BufferUsages::copy_dst(),
    ),
  )
  let dst = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=32,
      usage=@types.BufferUsages::copy_dst(),
    ),
  )
  let enc = device.create_command_encoder()
  enc.copy_buffer_to_buffer(
    source=src,
    source_offset=3,
    destination=dst,
    destination_offset=0,
    size=4,
  )
  device.queue().submit(command_buffers=[enc.finish()])
}

///|
fn run_out_of_bounds(device : @moonwgpu.Device) -> Unit raise @core.Refused {
  let src = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=16,
      usage=@types.BufferUsages::copy_src(),
    ),
  )
  let dst = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=16,
      usage=@types.BufferUsages::copy_dst(),
    ),
  )
  let enc = device.create_command_encoder()
  enc.copy_buffer_to_buffer(
    source=src,
    source_offset=8,
    destination=dst,
    destination_offset=0,
    size=16,
  )
  device.queue().submit(command_buffers=[enc.finish()])
}

///|
#export_name("run_monolith")
pub fn run_monolith(scenario : String) -> String {
  let backend = @memory.Backend::new()
  let instance = @moonwgpu.Instance::new(backend~)
  let adapter = instance.request_adapter()
  let device = adapter.request_device() catch {
    e => {
      let j : Json = {
        "ok": Json::boolean(false),
        "stage": Json::string("request_device"),
        "log": Json::string(e.message()),
      }
      return j.stringify()
    }
  }

  match scenario {
    "invalid_usage" => {
      let bad_usage = @types.BufferUsages::map_read() |
        @types.BufferUsages::storage()
      let res = Ok(
        device.create_buffer(
          descriptor=@types.BufferDescriptor::new(size=64, usage=bad_usage),
        ),
      ) catch {
        e => Err(e)
      }
      match res {
        Ok(_) => "{\"ok\":true,\"stage\":\"unexpected\",\"log\":\"ok\"}"
        Err(refused) => {
          let j : Json = {
            "ok": Json::boolean(false),
            "stage": Json::string("moonwgpu/core · validate_buffer_descriptor"),
            "log": Json::string(refused.message()),
          }
          j.stringify()
        }
      }
    }
    "unaligned_copy" => {
      let res = Ok(run_unaligned(device)) catch { e => Err(e) }
      match res {
        Ok(_) => "{\"ok\":true,\"stage\":\"unexpected\",\"log\":\"ok\"}"
        Err(refused) => {
          let j : Json = {
            "ok": Json::boolean(false),
            "stage": Json::string("moonwgpu/core · copy_buffer_to_buffer"),
            "log": Json::string(refused.message()),
          }
          j.stringify()
        }
      }
    }
    "out_of_bounds" => {
      let res = Ok(run_out_of_bounds(device)) catch { e => Err(e) }
      match res {
        Ok(_) => "{\"ok\":true,\"stage\":\"unexpected\",\"log\":\"ok\"}"
        Err(refused) => {
          let j : Json = {
            "ok": Json::boolean(false),
            "stage": Json::string("moonwgpu/core · copy_buffer_to_buffer"),
            "log": Json::string(refused.message()),
          }
          j.stringify()
        }
      }
    }
    _ => {
      let res = Ok(run_copy_map(device)) catch { e => Err(e) }
      match res {
        Err(refused) => {
          let j : Json = {
            "ok": Json::boolean(false),
            "stage": Json::string("execution"),
            "log": Json::string(refused.message()),
          }
          j.stringify()
        }
        Ok(mapped) => {
          let dump = StringBuilder()
          let mut i = 0
          while i < mapped.length() {
            if i > 0 {
              dump.write_char(' ')
            }
            dump.write_string(hex2(mapped[i]))
            i = i + 1
          }
          let j : Json = {
            "ok": Json::boolean(true),
            "stage": Json::string(
              "hal/memory · Queue::submit → Buffer::map_read",
            ),
            "log": Json::string(
              "Backend: \{instance.backend_name()}\nMaxBindGroups: \{device.limits().max_bind_groups}\nMapped [0..16]: \{dump.to_string()}",
            ),
          }
          j.stringify()
        }
      }
    }
  }
}
