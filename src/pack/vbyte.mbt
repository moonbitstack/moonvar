// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Why a batch integer compression decode or encode was refused.
#derive(Eq, Debug)
pub(all) suberror Refused {
  Truncated(need~ : Int32, avail~ : Int32)
  InvalidWidth(Int32)
  LengthMismatch(expected~ : Int32, got~ : Int32)
}

///|
pub impl Show for Refused with fn output(self, logger) {
  match self {
    Truncated(need~, avail~) =>
      logger.write_string("Truncated(need=\{need}, avail=\{avail})")
    InvalidWidth(w) => logger.write_string("InvalidWidth(\{w})")
    LengthMismatch(expected~, got~) =>
      logger.write_string("LengthMismatch(expected=\{expected}, got=\{got})")
  }
}

///|
/// Maximum encoded data bytes required for `count` 32-bit integers in Stream-VByte.
pub fn max_encoded_len(count : Int32) -> Int32 {
  if count <= 0 {
    return 0
  }
  count * 4
}

///|
/// Number of control bytes required for `count` 32-bit integers (`ceil(count / 4)`).
pub fn ctrl_len(count : Int32) -> Int32 {
  if count <= 0 {
    return 0
  }
  (count + 3) / 4
}

///|
fn vbyte_len(v : UInt32) -> Int32 {
  if v < 1U << 8 {
    1
  } else if v < 1U << 16 {
    2
  } else if v < 1U << 24 {
    3
  } else {
    4
  }
}

///|
/// Encode a sequence of `UInt32` values into separated `(control, data)` Stream-VByte streams.
///
/// Each control byte packs four 2-bit length codes (`0 -> 1 byte .. 3 -> 4 bytes`), allowing
/// decoders to inspect lengths four at a time without data-dependent branch loops.
pub fn encode_u32(values : ArrayView[UInt32]) -> (Bytes, Bytes) {
  let n = values.length()
  if n == 0 {
    return (b"", b"")
  }
  let c_len = ctrl_len(n)
  let ctrl = @buffer.Buffer(capacity=c_len)
  let data = @buffer.Buffer(capacity=n * 2)
  let mut i = 0
  while i < n {
    let mut key = 0
    for lane in 0..<4 {
      if i + lane >= n {
        break
      }
      let v = values[i + lane]
      let len = vbyte_len(v)
      key = key | ((len - 1) << (lane * 2))
      for b in 0..<len {
        data.write_byte(((v >> (b * 8)) & 0xffU).to_byte())
      }
    }
    ctrl.write_byte(key.to_byte())
    i = i + 4
  }
  (ctrl.to_bytes(), data.to_bytes())
}

///|
/// Total data byte count described by one Stream-VByte control byte (`4..=16`).
fn ctrl_byte_data_len(key : Int32) -> Int32 {
  let l0 = (key & 3) + 1
  let l1 = ((key >> 2) & 3) + 1
  let l2 = ((key >> 4) & 3) + 1
  let l3 = ((key >> 6) & 3) + 1
  l0 + l1 + l2 + l3
}

///|
fn read_le_var(data : BytesView, at : Int32, len : Int32) -> UInt32 {
  let mut v = data[at].to_uint()
  if len > 1 {
    v = v | (data[at + 1].to_uint() << 8)
  }
  if len > 2 {
    v = v | (data[at + 2].to_uint() << 16)
  }
  if len > 3 {
    v = v | (data[at + 3].to_uint() << 24)
  }
  v
}

///|
/// Reference scalar Stream-VByte decoder (kept for differential testing against the
/// 4-wide fast path).
pub fn decode_u32_scalar(
  ctrl : BytesView,
  data : BytesView,
  count : Int32,
) -> Array[UInt32] raise Refused {
  if count < 0 {
    raise LengthMismatch(expected=0, got=count)
  }
  if count == 0 {
    return []
  }
  let need_ctrl = ctrl_len(count)
  if ctrl.length() < need_ctrl {
    raise Truncated(need=need_ctrl, avail=ctrl.length())
  }
  let out : Array[UInt32] = Array::make(count, 0U)
  let mut dpos = 0
  let mut i = 0
  let mut ci = 0
  while i < count {
    let key = ctrl[ci].to_int()
    ci = ci + 1
    for lane in 0..<4 {
      if i + lane >= count {
        break
      }
      let len = ((key >> (lane * 2)) & 3) + 1
      if dpos + len > data.length() {
        raise Truncated(need=dpos + len, avail=data.length())
      }
      out[i + lane] = read_le_var(data, dpos, len)
      dpos = dpos + len
    }
    i = i + 4
  }
  out
}

///|
/// Fast 4-lane Stream-VByte decoder processing full quads directly via precomputed group length.
pub fn decode_u32(
  ctrl : BytesView,
  data : BytesView,
  count : Int32,
) -> Array[UInt32] raise Refused {
  if count < 0 {
    raise LengthMismatch(expected=0, got=count)
  }
  if count == 0 {
    return []
  }
  let need_ctrl = ctrl_len(count)
  if ctrl.length() < need_ctrl {
    raise Truncated(need=need_ctrl, avail=ctrl.length())
  }
  let out : Array[UInt32] = Array::make(count, 0U)
  let mut dpos = 0
  let mut i = 0
  let mut ci = 0
  let full_quads = count / 4
  for _q in 0..<full_quads {
    let key = ctrl[ci].to_int()
    ci = ci + 1
    let group_len = ctrl_byte_data_len(key)
    if dpos + group_len > data.length() {
      raise Truncated(need=dpos + group_len, avail=data.length())
    }
    let l0 = (key & 3) + 1
    let l1 = ((key >> 2) & 3) + 1
    let l2 = ((key >> 4) & 3) + 1
    let l3 = ((key >> 6) & 3) + 1
    out[i] = read_le_var(data, dpos, l0)
    dpos = dpos + l0
    out[i + 1] = read_le_var(data, dpos, l1)
    dpos = dpos + l1
    out[i + 2] = read_le_var(data, dpos, l2)
    dpos = dpos + l2
    out[i + 3] = read_le_var(data, dpos, l3)
    dpos = dpos + l3
    i = i + 4
  }
  if i < count {
    let key = ctrl[ci].to_int()
    for lane in 0..<(count - i) {
      let len = ((key >> (lane * 2)) & 3) + 1
      if dpos + len > data.length() {
        raise Truncated(need=dpos + len, avail=data.length())
      }
      out[i + lane] = read_le_var(data, dpos, len)
      dpos = dpos + len
    }
  }
  out
}

///|
/// First-order delta Stream-VByte encoder for monotonic or locally smooth `UInt32` arrays.
pub fn encode_delta_u32(values : ArrayView[UInt32]) -> (Bytes, Bytes) {
  let n = values.length()
  if n == 0 {
    return (b"", b"")
  }
  let deltas : Array[UInt32] = Array::make(n, 0U)
  let mut prev = 0U
  for i in 0..<n {
    deltas[i] = values[i] - prev
    prev = values[i]
  }
  encode_u32(deltas[:])
}

///|
/// First-order delta Stream-VByte decoder reconstructing the original `UInt32` sequence.
pub fn decode_delta_u32(
  ctrl : BytesView,
  data : BytesView,
  count : Int32,
) -> Array[UInt32] raise Refused {
  let out = decode_u32(ctrl, data, count)
  let mut acc = 0U
  for i in 0..<out.length() {
    acc = acc + out[i]
    out[i] = acc
  }
  out
}
