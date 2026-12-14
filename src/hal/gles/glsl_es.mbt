// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Convert Vulkan GLSL 450 emitted by `moonnaga/back/glsl` into OpenGL ES 3.1 GLSL.
pub fn to_glsl_es310(glsl450 : String) -> String {
  let lines = glsl450.split("\n").collect()
  let out : Array[String] = []
  for raw in lines {
    let line = raw.to_owned()
    if line.has_prefix("#version 450") {
      out.push("#version 310 es")
      out.push("precision highp float;")
      out.push("precision highp int;")
    } else if line.contains("layout(set = ") {
      // Strip `set = N, ` because OpenGL ES 3.1 does not accept descriptor set qualifiers.
      let idx = line.find("set = ").unwrap_or(-1)
      let b_idx = line.find("binding = ").unwrap_or(-1)
      if idx >= 0 && b_idx > idx {
        let prefix = line[0:idx].to_owned()
        let suffix = line[b_idx:].to_owned()
        out.push(prefix + suffix)
      } else {
        out.push(line)
      }
    } else {
      out.push(line)
    }
  }
  out.join("\n")
}
