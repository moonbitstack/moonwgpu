// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Layered device configuration resolved through `@moonknob.Merge`.
#derive(Eq, Debug)
pub(all) struct DeviceConfig {
  preset : LimitsPreset
  label : String?
  default_queue_label : String?
  required_features : Features?
  native_features : NativeFeatures?
  limits : Limits?
}

///|
pub fn DeviceConfig::new(
  preset~ : LimitsPreset = LimitsPreset::WebGpu,
  label? : String,
  default_queue_label? : String,
  required_features? : Features,
  native_features? : NativeFeatures,
  limits? : Limits,
) -> DeviceConfig {
  {
    preset,
    label,
    default_queue_label,
    required_features,
    native_features,
    limits,
  }
}

///|
/// Merge two `DeviceConfig` layers using `@moonknob.Merge`.
pub fn DeviceConfig::merge(
  base : DeviceConfig,
  extra : DeviceConfig,
  merge~ : @moonknob.Merge = @moonknob.Merge::new(@moonknob.Wins::Extra),
) -> DeviceConfig {
  let preset = merge.pick("device.preset", base.preset, Some(extra.preset))
  let label = match extra.label {
    Some(v) =>
      Some(merge.pick("device.label", base.label.unwrap_or(""), Some(v)))
    None => base.label
  }
  let default_queue_label = match extra.default_queue_label {
    Some(v) =>
      Some(
        merge.pick(
          "device.default_queue_label",
          base.default_queue_label.unwrap_or(""),
          Some(v),
        ),
      )
    None => base.default_queue_label
  }
  let required_features = match
    (base.required_features, extra.required_features) {
    (Some(b), Some(e)) =>
      Some(merge.pick("device.required_features", b, Some(e)))
    (None, Some(e)) => Some(e)
    (b, None) => b
  }
  let native_features = match (base.native_features, extra.native_features) {
    (Some(b), Some(e)) => Some(merge.pick("device.native_features", b, Some(e)))
    (None, Some(e)) => Some(e)
    (b, None) => b
  }
  let limits = match (base.limits, extra.limits) {
    (Some(b), Some(e)) => Some(Limits::merge(b, e, merge~))
    (None, Some(e)) => Some(e)
    (b, None) => b
  }
  {
    preset,
    label,
    default_queue_label,
    required_features,
    native_features,
    limits,
  }
}

///|
pub impl @moonknob.Mergeable for DeviceConfig with fn merge_into(
  self,
  other,
  merge,
  _prefix,
) {
  DeviceConfig::merge(self, other, merge~)
}

///|
/// Resolve `DeviceConfig` across `preset < config < flat` using `@moonknob`.
pub fn DeviceConfig::resolve(
  preset~ : LimitsPreset = LimitsPreset::WebGpu,
  config? : DeviceConfig,
  flat? : DeviceConfig,
  wins~ : @moonknob.Wins = @moonknob.Wins::Extra,
) -> (DeviceConfig, @moonknob.Provenance) {
  let base = DeviceConfig::new(preset~, limits=preset.limits())
  let chain = @moonknob.Chain::of(base, origin=preset.origin())
  let chain = match config {
    Some(cfg) =>
      chain.layer(@moonknob.Origin::Record("config"), (cur, merge, prov) => {
        prov.record("device.config", @moonknob.Origin::Record("config"), "set")
        DeviceConfig::merge(cur, cfg, merge~)
      })
    None => chain
  }
  let chain = match flat {
    Some(ov) =>
      chain.layer(
        @moonknob.Origin::Flat(param="flat", loc="DeviceConfig::resolve"),
        (cur, merge, prov) => {
          prov.record(
            "device.flat",
            @moonknob.Origin::Flat(param="flat", loc="DeviceConfig::resolve"),
            "set",
          )
          DeviceConfig::merge(cur, ov, merge~)
        },
      )
    None => chain
  }
  chain.settle(wins~, site="moonwgpu.device")
}
