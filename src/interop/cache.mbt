// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Fixed 4-byte header magic (`"MWPC"`) for serialized pipeline caches.
let cache_magic : Bytes = b"MWPC"

///|
/// Current wire format version for `PipelineCache`.
let cache_version : Int32 = 1

///|
/// Device identity fingerprint that binds a pipeline cache to a compatible driver.
#derive(Eq, Debug)
pub(all) struct CacheFingerprint {
  backend : String
  vendor_id : UInt32
  device_id : UInt32
  driver_version : String
}

///|
/// Deterministic serializable pipeline binary cache with header validation.
///
/// Corrupted or mismatched blobs fall back to an empty cache instead of
/// crashing callers during cold start.
pub struct PipelineCache {
  fingerprint : CacheFingerprint
  entries : Map[String, Bytes]
}

///|
/// Create an empty pipeline cache bound to `fingerprint`.
pub fn PipelineCache::new(fingerprint : CacheFingerprint) -> PipelineCache {
  { fingerprint, entries: Map([]), }
}

///|
/// Number of cached pipeline binaries.
pub fn PipelineCache::length(self : PipelineCache) -> Int32 {
  self.entries.length()
}

///|
/// Store compiled pipeline bytes under `key`.
pub fn PipelineCache::insert(
  self : PipelineCache,
  key : String,
  blob : Bytes,
) -> Unit {
  self.entries[key] = blob
}

///|
/// Look up compiled pipeline bytes by `key`.
pub fn PipelineCache::get(self : PipelineCache, key : String) -> Bytes? {
  self.entries.get(key)
}

///|
/// Clear all cached pipeline entries.
pub fn PipelineCache::clear(self : PipelineCache) -> Unit {
  self.entries.clear()
}

///|
fn write_u32_le(out : Array[Byte], v : UInt32) -> Unit {
  out.push((v & 0xFFU).to_byte())
  out.push(((v >> 8) & 0xFFU).to_byte())
  out.push(((v >> 16) & 0xFFU).to_byte())
  out.push(((v >> 24) & 0xFFU).to_byte())
}

///|
fn read_u32_le(data : BytesView, pos : Int32) -> UInt32? {
  if pos < 0 || pos + 4 > data.length() {
    return None
  }
  let b0 = data[pos].to_uint()
  let b1 = data[pos + 1].to_uint()
  let b2 = data[pos + 2].to_uint()
  let b3 = data[pos + 3].to_uint()
  Some(b0 | (b1 << 8) | (b2 << 16) | (b3 << 24))
}

///|
fn write_len_bytes(out : Array[Byte], bytes : Bytes) -> Unit {
  write_u32_le(out, bytes.length().reinterpret_as_uint())
  for b in bytes {
    out.push(b)
  }
}

///|
fn write_len_string(out : Array[Byte], s : String) -> Unit {
  write_len_bytes(out, @utf8.encode(s[:]))
}

///|
fn read_len_bytes(data : BytesView, pos : Int32) -> (Bytes, Int32)? {
  match read_u32_le(data, pos) {
    None => None
    Some(len_u) => {
      let len = len_u.reinterpret_as_int()
      let start = pos + 4
      if len < 0 || start > data.length() || len > data.length() - start {
        None
      } else {
        let out : Array[Byte] = []
        for i in 0..<len {
          out.push(data[start + i])
        }
        Some((Bytes::from_array(out), start + len))
      }
    }
  }
}

///|
/// Serialize the cache header, fingerprint, and all pipeline entries.
pub fn PipelineCache::save_bytes(self : PipelineCache) -> Bytes {
  let out : Array[Byte] = []
  for b in cache_magic {
    out.push(b)
  }
  write_u32_le(out, cache_version.reinterpret_as_uint())
  write_len_string(out, self.fingerprint.backend)
  write_u32_le(out, self.fingerprint.vendor_id)
  write_u32_le(out, self.fingerprint.device_id)
  write_len_string(out, self.fingerprint.driver_version)
  write_u32_le(out, self.entries.length().reinterpret_as_uint())
  for key, blob in self.entries {
    write_len_string(out, key)
    write_len_bytes(out, blob)
  }
  Bytes::from_array(out)
}

///|
/// Restore a pipeline cache from `data`, returning an empty cache if the
/// header, version, fingerprint, or payload is invalid.
pub fn PipelineCache::load_bytes(
  fingerprint : CacheFingerprint,
  data : BytesView,
) -> (PipelineCache, Bool) {
  let cache = PipelineCache::new(fingerprint)
  if data.length() < 8 {
    return (cache, false)
  }
  for i in 0..<4 {
    if data[i] != cache_magic[i] {
      return (cache, false)
    }
  }
  let ver = match read_u32_le(data, 4) {
    Some(v) => v.reinterpret_as_int()
    None => return (cache, false)
  }
  if ver != cache_version {
    return (cache, false)
  }
  let (backend_b, p1) = match read_len_bytes(data, 8) {
    Some(v) => v
    None => return (cache, false)
  }
  let vendor_id = match read_u32_le(data, p1) {
    Some(v) => v
    None => return (cache, false)
  }
  let device_id = match read_u32_le(data, p1 + 4) {
    Some(v) => v
    None => return (cache, false)
  }
  let (driver_b, p2) = match read_len_bytes(data, p1 + 8) {
    Some(v) => v
    None => return (cache, false)
  }
  if backend_b != @utf8.encode(fingerprint.backend[:]) ||
    vendor_id != fingerprint.vendor_id ||
    device_id != fingerprint.device_id ||
    driver_b != @utf8.encode(fingerprint.driver_version[:]) {
    return (cache, false)
  }
  let count_u = match read_u32_le(data, p2) {
    Some(v) => v
    None => return (cache, false)
  }
  let count = count_u.reinterpret_as_int()
  let mut cursor = p2 + 4
  for _ in 0..<count {
    let (key_b, next_p) = match read_len_bytes(data, cursor) {
      Some(v) => v
      None => {
        cache.clear()
        return (cache, false)
      }
    }
    let (val_b, end_p) = match read_len_bytes(data, next_p) {
      Some(v) => v
      None => {
        cache.clear()
        return (cache, false)
      }
    }
    cache.entries[@utf8.decode_lossy(key_b[:])] = val_b
    cursor = end_p
  }
  (cache, true)
}
