// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "to_glsl_es310 translates moonnaga GLSL 450 compute shader into GLSL ES 3.10" {
  let wgsl =
    #|@group(0) @binding(0) var<storage, read> inp: array<u32>;
    #|@group(0) @binding(1) var<storage, read_write> outp: array<u32>;
    #|@compute @workgroup_size(4)
    #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
    #|  let i = id.x;
    #|  outp[i] = inp[i] + 1u;
    #|}
  let shader = @compile.parse(wgsl).unwrap()
  let info = @valid.validate(shader, capabilities=@valid.capabilities_all).unwrap()
  let glsl450 = @glsl.write_module(shader, info)
  let es = @gles.to_glsl_es310(glsl450)
  assert_true(es.contains("#version 310 es"))
  assert_true(es.contains("precision highp float;"))
  assert_true(es.contains("precision highp int;"))
  assert_true(es.contains("layout(binding = 0, std430)"))
  assert_false(es.contains("set = 0"))
  assert_true(es.contains("gl_GlobalInvocationID"))
  assert_true(es.contains("outp_data"))
}
