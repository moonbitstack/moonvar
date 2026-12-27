// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Two 64-bit words holding an unsigned 128-bit integer (`hi` most significant).
#derive(Eq, Compare, Hash, Default, Debug)
pub(all) struct Words128 {
  hi : UInt64
  lo : UInt64
}

///|
pub impl Show for Words128 with fn output(self, logger) {
  logger.write_string("Words128(hi=\{self.hi}, lo=\{self.lo})")
}

///|
pub impl BitAnd for Words128 with fn land(self, other) {
  { hi: self.hi & other.hi, lo: self.lo & other.lo, }
}

///|
pub impl BitOr for Words128 with fn lor(self, other) {
  { hi: self.hi | other.hi, lo: self.lo | other.lo, }
}

///|
pub impl BitXOr for Words128 with fn lxor(self, other) {
  { hi: self.hi ^ other.hi, lo: self.lo ^ other.lo, }
}

///|
fn swap_bytes_u64(v : UInt64) -> UInt64 {
  let mut out = 0UL
  for i in 0..<8 {
    let b = (v >> (i * 8)) & 0xffUL
    out = out | (b << ((7 - i) * 8))
  }
  out
}

///|
/// Construct a zero `Words128`.
pub fn Words128::zero() -> Words128 {
  { hi: 0UL, lo: 0UL, }
}

///|
/// Lift an unsigned 64-bit integer into `Words128`.
pub fn Words128::from_u64(v : UInt64) -> Words128 {
  { hi: 0UL, lo: v, }
}

///|
/// Whether both 64-bit limbs are zero.
pub fn Words128::is_zero(self : Words128) -> Bool {
  self.hi == 0UL && self.lo == 0UL
}

///|
/// Reverse the byte order of the 128-bit value.
pub fn Words128::swap_bytes(self : Words128) -> Words128 {
  { hi: swap_bytes_u64(self.lo), lo: swap_bytes_u64(self.hi), }
}

///|
/// Fold a two's-complement 128-bit signed value onto an unsigned `Words128`.
pub fn Words128::zigzag(self : Words128) -> Words128 {
  let sign = if (self.hi & 0x8000_0000_0000_0000UL) != 0UL {
    0xffff_ffff_ffff_ffffUL
  } else {
    0UL
  }
  let sh_hi = (self.hi << 1) | (self.lo >> 63)
  let sh_lo = self.lo << 1
  { hi: sh_hi ^ sign, lo: sh_lo ^ sign, }
}

///|
/// Unfold a ZigZag-encoded `Words128` back to two's-complement signed form.
pub fn Words128::unzigzag(self : Words128) -> Words128 {
  let odd = (self.lo & 1UL) != 0UL
  let mask = if odd { 0xffff_ffff_ffff_ffffUL } else { 0UL }
  let sh_lo = (self.lo >> 1) | (self.hi << 63)
  let sh_hi = self.hi >> 1
  { hi: sh_hi ^ mask, lo: sh_lo ^ mask, }
}

///|
/// Encode a `Words128` as unsigned LEB128 (up to 19 octets).
pub fn Words128::encode_leb128(self : Words128) -> Bytes {
  let buf = @buffer.Buffer(capacity=19)
  let mut hi = self.hi
  let mut lo = self.lo
  for ;; {
    let octet = (lo & 0x7fUL).to_int()
    let next_lo = (lo >> 7) | (hi << 57)
    let next_hi = hi >> 7
    if next_hi == 0UL && next_lo == 0UL {
      buf.write_byte(octet.to_byte())
      break
    }
    buf.write_byte((octet | 0x80).to_byte())
    hi = next_hi
    lo = next_lo
  }
  buf.to_bytes()
}

///|
/// Decode an unsigned LEB128 `Words128` from `data` at `at` (max 19 octets).
pub fn Words128::decode_leb128(
  data : BytesView,
  at~ : Int32 = 0,
) -> (Words128, Int32) raise Refused {
  if at < 0 {
    raise NegativeLength(at)
  }
  let mut hi = 0UL
  let mut lo = 0UL
  let mut shift = 0
  let mut used = 0
  for ;; {
    if used >= 19 {
      raise Overflow("128-bit LEB128 exceeded 19 bytes")
    }
    if at + used >= data.length() {
      raise Truncated(offset=(at + used).to_int64(), need=used + 1, avail=used)
    }
    let octet = data[at + used].to_int()
    let payload = (octet & 0x7f).to_uint64()
    used = used + 1
    if shift < 64 {
      lo = lo | (payload << shift)
      if shift > 57 {
        hi = hi | (payload >> (64 - shift))
      }
    } else if shift < 128 {
      hi = hi | (payload << (shift - 64))
    }
    if (octet & 0x80) == 0 {
      break
    }
    shift = shift + 7
  }
  ({ hi, lo, }, used)
}

///|
/// Encode a 128-bit integer into 16 bytes in `order`.
pub fn Words128::encode(self : Words128, order~ : Order = Big) -> Bytes {
  let buf = Buffer(capacity=16)
  self.write(buf, order~)
  buf.to_bytes()
}

///|
/// Append a 128-bit integer as 16 bytes into `buf`.
pub fn Words128::write(
  self : Words128,
  buf : @buffer.Buffer,
  order~ : Order = Big,
) -> Unit {
  match order {
    Big => {
      @fixed.write_u64(buf, self.hi, order=Big)
      @fixed.write_u64(buf, self.lo, order=Big)
    }
    Little => {
      @fixed.write_u64(buf, self.lo, order=Little)
      @fixed.write_u64(buf, self.hi, order=Little)
    }
  }
}

///|
/// Decode 16 bytes from `data` at `at` into a `Words128`.
pub fn Words128::decode(
  data : BytesView,
  at~ : Int32 = 0,
  order~ : Order = Big,
) -> Words128 raise Refused {
  if at < 0 {
    raise NegativeLength(at)
  }
  let avail = data.length() - at
  if avail < 16 {
    raise OutOfBounds(
      offset=at,
      need=16,
      avail=if avail < 0 { 0 } else { avail },
    )
  }
  match
    (
      @fixed.read_u64(data, at~, order~),
      @fixed.read_u64(data, at=at + 8, order~),
    ) {
    (Some(first), Some(second)) =>
      match order {
        Big => { hi: first, lo: second, }
        Little => { hi: second, lo: first, }
      }
    _ => raise OutOfBounds(offset=at, need=16, avail~)
  }
}

///|
/// Four 64-bit words holding an unsigned 256-bit integer (`w3` most significant).
#derive(Eq, Compare, Hash, Default, Debug)
pub(all) struct Words256 {
  w3 : UInt64
  w2 : UInt64
  w1 : UInt64
  w0 : UInt64
}

///|
pub impl Show for Words256 with fn output(self, logger) {
  logger.write_string(
    "Words256(w3=\{self.w3}, w2=\{self.w2}, w1=\{self.w1}, w0=\{self.w0})",
  )
}

///|
pub impl BitAnd for Words256 with fn land(self, other) {
  {
    w3: self.w3 & other.w3,
    w2: self.w2 & other.w2,
    w1: self.w1 & other.w1,
    w0: self.w0 & other.w0,
  }
}

///|
pub impl BitOr for Words256 with fn lor(self, other) {
  {
    w3: self.w3 | other.w3,
    w2: self.w2 | other.w2,
    w1: self.w1 | other.w1,
    w0: self.w0 | other.w0,
  }
}

///|
pub impl BitXOr for Words256 with fn lxor(self, other) {
  {
    w3: self.w3 ^ other.w3,
    w2: self.w2 ^ other.w2,
    w1: self.w1 ^ other.w1,
    w0: self.w0 ^ other.w0,
  }
}

///|
/// Construct a zero `Words256`.
pub fn Words256::zero() -> Words256 {
  { w3: 0UL, w2: 0UL, w1: 0UL, w0: 0UL, }
}

///|
/// Whether all four 64-bit limbs are zero.
pub fn Words256::is_zero(self : Words256) -> Bool {
  self.w3 == 0UL && self.w2 == 0UL && self.w1 == 0UL && self.w0 == 0UL
}

///|
/// Reverse the byte order of the 256-bit value.
pub fn Words256::swap_bytes(self : Words256) -> Words256 {
  {
    w3: swap_bytes_u64(self.w0),
    w2: swap_bytes_u64(self.w1),
    w1: swap_bytes_u64(self.w2),
    w0: swap_bytes_u64(self.w3),
  }
}

///|
/// Encode a 256-bit integer into 32 bytes in `order`.
pub fn Words256::encode(self : Words256, order~ : Order = Big) -> Bytes {
  let buf = Buffer(capacity=32)
  self.write(buf, order~)
  buf.to_bytes()
}

///|
/// Append a 256-bit integer as 32 bytes into `buf`.
pub fn Words256::write(
  self : Words256,
  buf : @buffer.Buffer,
  order~ : Order = Big,
) -> Unit {
  match order {
    Big => {
      @fixed.write_u64(buf, self.w3, order=Big)
      @fixed.write_u64(buf, self.w2, order=Big)
      @fixed.write_u64(buf, self.w1, order=Big)
      @fixed.write_u64(buf, self.w0, order=Big)
    }
    Little => {
      @fixed.write_u64(buf, self.w0, order=Little)
      @fixed.write_u64(buf, self.w1, order=Little)
      @fixed.write_u64(buf, self.w2, order=Little)
      @fixed.write_u64(buf, self.w3, order=Little)
    }
  }
}

///|
/// Decode 32 bytes from `data` at `at` into a `Words256`.
pub fn Words256::decode(
  data : BytesView,
  at~ : Int32 = 0,
  order~ : Order = Big,
) -> Words256 raise Refused {
  if at < 0 {
    raise NegativeLength(at)
  }
  let avail = data.length() - at
  if avail < 32 {
    raise OutOfBounds(
      offset=at,
      need=32,
      avail=if avail < 0 { 0 } else { avail },
    )
  }
  match
    (
      @fixed.read_u64(data, at~, order~),
      @fixed.read_u64(data, at=at + 8, order~),
      @fixed.read_u64(data, at=at + 16, order~),
      @fixed.read_u64(data, at=at + 24, order~),
    ) {
    (Some(a), Some(b), Some(c), Some(d)) =>
      match order {
        Big => { w3: a, w2: b, w1: c, w0: d, }
        Little => { w3: d, w2: c, w1: b, w0: a, }
      }
    _ => raise OutOfBounds(offset=at, need=32, avail~)
  }
}
