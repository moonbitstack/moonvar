// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Number of integers in one BP128 block.
pub let block_size : Int32 = 128

///|
/// Minimum bit width (`0..=32`) needed to represent `v`.
pub fn bit_width_u32(v : UInt32) -> Int32 {
  if v == 0U {
    return 0
  }
  let mut w = 0
  let mut x = v
  while x > 0U {
    x = x >> 1
    w = w + 1
  }
  w
}

///|
/// Maximum bit width across all values in `values`.
pub fn max_bit_width(values : ArrayView[UInt32]) -> Int32 {
  let mut best = 0
  for v in values {
    let w = bit_width_u32(v)
    if w > best {
      best = w
    }
  }
  best
}

///|
/// Pack exactly 128 `UInt32` values using `bit_width` bits each (`0..=32`),
/// producing exactly `16 * bit_width` bytes in little-endian 32-bit word layout.
pub fn pack_block128(
  values : ArrayView[UInt32],
  bit_width : Int32,
) -> Bytes raise Refused {
  if values.length() != block_size {
    raise LengthMismatch(expected=block_size, got=values.length())
  }
  if bit_width < 0 || bit_width > 32 {
    raise InvalidWidth(bit_width)
  }
  if bit_width == 0 {
    return b""
  }
  let out_bytes = 16 * bit_width
  let buf = @buffer.Buffer(capacity=out_bytes)
  let mask : UInt64 = if bit_width == 32 {
    0xffff_ffffUL
  } else {
    (1UL << bit_width) - 1UL
  }
  let mut acc = 0UL
  let mut acc_bits = 0
  for i in 0..<block_size {
    acc = acc | ((values[i].to_uint64() & mask) << acc_bits)
    acc_bits = acc_bits + bit_width
    while acc_bits >= 8 {
      buf.write_byte((acc & 0xffUL).to_byte())
      acc = acc >> 8
      acc_bits = acc_bits - 8
    }
  }
  if acc_bits > 0 {
    buf.write_byte((acc & 0xffUL).to_byte())
  }
  buf.to_bytes()
}

///|
/// Unpack exactly `16 * bit_width` bytes into 128 `UInt32` values.
pub fn unpack_block128(
  data : BytesView,
  bit_width : Int32,
) -> Array[UInt32] raise Refused {
  if bit_width < 0 || bit_width > 32 {
    raise InvalidWidth(bit_width)
  }
  if bit_width == 0 {
    return Array::make(block_size, 0U)
  }
  let need = 16 * bit_width
  if data.length() < need {
    raise Truncated(need~, avail=data.length())
  }
  let out : Array[UInt32] = Array::make(block_size, 0U)
  let mask : UInt64 = if bit_width == 32 {
    0xffff_ffffUL
  } else {
    (1UL << bit_width) - 1UL
  }
  let mut pos = 0
  let mut acc = 0UL
  let mut acc_bits = 0
  for i in 0..<block_size {
    while acc_bits < bit_width {
      acc = acc | (data[pos].to_uint64() << acc_bits)
      pos = pos + 1
      acc_bits = acc_bits + 8
    }
    out[i] = (acc & mask).to_uint()
    acc = acc >> bit_width
    acc_bits = acc_bits - bit_width
  }
  out
}

///|
fn write_u32_le(buf : @buffer.Buffer, v : UInt32) -> Unit {
  buf.write_byte((v & 0xffU).to_byte())
  buf.write_byte(((v >> 8) & 0xffU).to_byte())
  buf.write_byte(((v >> 16) & 0xffU).to_byte())
  buf.write_byte(((v >> 24) & 0xffU).to_byte())
}

///|
fn read_u32_le(data : BytesView, at : Int32) -> UInt32 raise Refused {
  if at < 0 || data.length() - at < 4 {
    raise Truncated(
      need=4,
      avail=if data.length() - at < 0 { 0 } else { data.length() - at },
    )
  }
  data[at].to_uint() |
  (data[at + 1].to_uint() << 8) |
  (data[at + 2].to_uint() << 16) |
  (data[at + 3].to_uint() << 24)
}

///|
/// Encode an arbitrary-length `UInt32` array using 128-integer BP128 blocks plus tail.
pub fn encode_bp128(values : ArrayView[UInt32]) -> Bytes {
  let n = values.length()
  let buf = @buffer.Buffer(capacity=4 + n * 2)
  write_u32_le(buf, n.reinterpret_as_uint())
  let mut off = 0
  while off + block_size <= n {
    let blk = values[off:off + block_size]
    let bw = max_bit_width(blk)
    buf.write_byte(bw.to_byte())
    let packed = pack_block128(blk, bw) catch {
      _ => abort("moonvar: unreachable BP128 pack error")
    }
    buf.write_bytesview(packed[:])
    off = off + block_size
  }
  let tail = n - off
  if tail > 0 {
    let padded : Array[UInt32] = Array::make(block_size, 0U)
    for i in 0..<tail {
      padded[i] = values[off + i]
    }
    let bw = max_bit_width(padded[0:tail])
    buf.write_byte(bw.to_byte())
    let packed = pack_block128(padded[:], bw) catch {
      _ => abort("moonvar: unreachable BP128 tail pack error")
    }
    buf.write_bytesview(packed[:])
  }
  buf.to_bytes()
}

///|
/// Decode a BP128-encoded byte stream produced by `encode_bp128`.
pub fn decode_bp128(data : BytesView) -> Array[UInt32] raise Refused {
  let n = read_u32_le(data, 0).reinterpret_as_int()
  if n < 0 {
    raise LengthMismatch(expected=0, got=n)
  }
  if n == 0 {
    return []
  }
  let out : Array[UInt32] = Array::make(n, 0U)
  let mut pos = 4
  let mut written = 0
  while written < n {
    if pos >= data.length() {
      raise Truncated(need=pos + 1, avail=data.length())
    }
    let bw = data[pos].to_int()
    pos = pos + 1
    let need = 16 * bw
    if data.length() - pos < need {
      raise Truncated(need=pos + need, avail=data.length())
    }
    let blk = unpack_block128(data[pos:pos + need], bw)
    pos = pos + need
    let take = if n - written < block_size { n - written } else { block_size }
    for i in 0..<take {
      out[written + i] = blk[i]
    }
    written = written + take
  }
  out
}

///|
/// Encode a `UInt32` array using first-order delta followed by BP128 block packing.
pub fn encode_delta_bp128(values : ArrayView[UInt32]) -> Bytes {
  let n = values.length()
  if n == 0 {
    return encode_bp128([])
  }
  let deltas : Array[UInt32] = Array::make(n, 0U)
  let mut prev = 0U
  for i in 0..<n {
    deltas[i] = values[i] - prev
    prev = values[i]
  }
  encode_bp128(deltas[:])
}

///|
/// Decode a delta-BP128 byte stream back to the original `UInt32` sequence.
pub fn decode_delta_bp128(data : BytesView) -> Array[UInt32] raise Refused {
  let out = decode_bp128(data)
  let mut acc = 0U
  for i in 0..<out.length() {
    acc = acc + out[i]
    out[i] = acc
  }
  out
}

///|
/// Encode a `UInt32` array using Frame-of-Reference (subtract minimum) plus BP128 packing.
pub fn encode_for_bp128(values : ArrayView[UInt32]) -> Bytes {
  let n = values.length()
  if n == 0 {
    let buf = @buffer.Buffer(capacity=8)
    write_u32_le(buf, 0U)
    write_u32_le(buf, 0U)
    return buf.to_bytes()
  }
  let mut base = values[0]
  for i in 1..<n {
    if values[i] < base {
      base = values[i]
    }
  }
  let shifted : Array[UInt32] = Array::make(n, 0U)
  for i in 0..<n {
    shifted[i] = values[i] - base
  }
  let body = encode_bp128(shifted[:])
  let buf = @buffer.Buffer(capacity=4 + body.length())
  write_u32_le(buf, base)
  buf.write_bytesview(body[:])
  buf.to_bytes()
}

///|
/// Decode a Frame-of-Reference BP128 byte stream back to the original `UInt32` sequence.
pub fn decode_for_bp128(data : BytesView) -> Array[UInt32] raise Refused {
  let base = read_u32_le(data, 0)
  let out = decode_bp128(data[4:data.length()])
  for i in 0..<out.length() {
    out[i] = out[i] + base
  }
  out
}
