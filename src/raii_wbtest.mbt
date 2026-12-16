// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv suberror WgpuBoom

///|
test "with_device, with_buffer, with_texture, with_query_set destroy via defer" {
  let backend = @memory.Backend::with_capabilities({
    limits: @types.Limits::compatibility(),
    features: @types.Features::of(@types.TimestampQuery),
  })
  let adapter = Instance::new(backend~).request_adapter()
  let mut dev_seen : Device? = None
  let res = adapter.with_device(
    descriptor=DeviceDescriptor::new(
      required_features=@types.Features::of(@types.TimestampQuery),
    ),
    fn(dev) raise {
      dev_seen = Some(dev)
      let mut buf_seen : Buffer? = None
      let out = dev.with_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_dst(),
        ),
        fn(buf) {
          buf_seen = Some(buf)
          buf.size()
        },
      )
      assert_true(buf_seen.unwrap().destroyed)

      let mut tex_seen : Texture? = None
      let thrown = try {
        let _ : Unit = dev.with_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Rgba8unorm,
            usage=@types.TextureUsages::texture_binding(),
          ),
          fn(tex) raise {
            tex_seen = Some(tex)
            raise WgpuBoom
          },
        )
        false
      } catch {
        WgpuBoom => true
        _ => false
      }
      assert_true(thrown)
      assert_true(tex_seen.unwrap().destroyed)

      let qs_out = dev.with_query_set(
        descriptor=@types.QuerySetDescriptor::new(
          kind=@types.QueryType::Timestamp,
          count=2,
        ),
        fn(qs) { qs.count() },
      )
      out + qs_out
    },
  )
  assert_eq(res, 18)
  assert_true(dev_seen.unwrap().destroyed())
}
