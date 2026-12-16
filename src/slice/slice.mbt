// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub using @fixed {type Order}

///|
/// Why a byte slice, cursor, or byte source operation was refused.
#derive(Eq, Debug)
pub(all) suberror Refused {
  OutOfBounds(offset~ : Int32, need~ : Int32, avail~ : Int32) // Needed more bytes than remain from offset.
  NegativeLength(Int32) // A negative length or index was supplied.
  LengthMismatch(expected~ : Int32, got~ : Int32) // Two slice lengths failed to match.
  InvalidRange(start~ : Int32, end~ : Int32, len~ : Int32) // Sub-slice bounds fell outside the parent slice.
  Truncated(offset~ : Int64, need~ : Int32, avail~ : Int32) // A byte source ended before filling the target slice.
  Overflow(String) // An offset or segment sum exceeded representable bounds.
}

///|
/// Render the refusal reason.
pub impl Show for Refused with fn output(self, logger) {
  match self {
    OutOfBounds(offset~, need~, avail~) =>
      logger.write_string(
        "OutOfBounds(offset=\{offset}, need=\{need}, avail=\{avail})",
      )
    NegativeLength(n) => logger.write_string("NegativeLength(\{n})")
    LengthMismatch(expected~, got~) =>
      logger.write_string("LengthMismatch(expected=\{expected}, got=\{got})")
    InvalidRange(start~, end~, len~) =>
      logger.write_string(
        "InvalidRange(start=\{start}, end=\{end}, len=\{len})",
      )
    Truncated(offset~, need~, avail~) =>
      logger.write_string(
        "Truncated(offset=\{offset}, need=\{need}, avail=\{avail})",
      )
    Overflow(msg) => logger.write_string("Overflow(\{msg})")
  }
}

///|
/// Two 64-bit words holding an unsigned 128-bit integer (`hi` most significant).
#derive(Eq, Debug)
pub(all) struct Words128 {
  hi : UInt64
  lo : UInt64
}

///|
pub impl Show for Words128 with fn output(self, logger) {
  logger.write_string("Words128(hi=\{self.hi}, lo=\{self.lo})")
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
#derive(Eq, Debug)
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
/// Construct a zero `Words256`.
pub fn Words256::zero() -> Words256 {
  { w3: 0UL, w2: 0UL, w1: 0UL, w0: 0UL, }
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

///|
/// Zero-copy mutable view over a contiguous `FixedArray[Byte]` window.
pub struct MutByteSlice {
  priv buf : FixedArray[Byte]
  priv offset : Int32
  priv len : Int32
}

///|
/// Wrap an entire `FixedArray[Byte]` as a `MutByteSlice` without copying.
pub fn MutByteSlice::of(buf : FixedArray[Byte]) -> MutByteSlice {
  { buf, offset: 0, len: buf.length(), }
}

///|
/// Allocate a new mutable slice of `len` bytes initialized to `fill`.
pub fn MutByteSlice::alloc(
  len : Int32,
  fill~ : Byte = b'\x00',
) -> MutByteSlice raise Refused {
  if len < 0 {
    raise NegativeLength(len)
  }
  { buf: FixedArray::make(len, fill), offset: 0, len, }
}

///|
/// Copy immutable bytes into a fresh mutable slice.
pub fn MutByteSlice::from_bytes(bytes : BytesView) -> MutByteSlice {
  let len = bytes.length()
  let buf = FixedArray::makei(len, i => bytes[i])
  { buf, offset: 0, len, }
}

///|
/// Length of the mutable slice in bytes.
pub fn MutByteSlice::length(self : MutByteSlice) -> Int32 {
  self.len
}

///|
/// Whether the slice has zero bytes.
pub fn MutByteSlice::is_empty(self : MutByteSlice) -> Bool {
  self.len == 0
}

///|
/// Return a zero-copy sub-slice covering `[start, end)`.
pub fn MutByteSlice::sub(
  self : MutByteSlice,
  start : Int32,
  end? : Int32,
) -> MutByteSlice raise Refused {
  let actual_end = match end {
    Some(e) => e
    None => self.len
  }
  if start < 0 || actual_end < start || actual_end > self.len {
    raise InvalidRange(start~, end=actual_end, len=self.len)
  }
  { buf: self.buf, offset: self.offset + start, len: actual_end - start, }
}

///|
/// Copy the active slice window into an immutable `Bytes`.
pub fn MutByteSlice::to_bytes(self : MutByteSlice) -> Bytes {
  Bytes::makei(self.len, i => self.buf[self.offset + i])
}

///|
/// Copy the active slice window into a fresh `FixedArray[Byte]`.
pub fn MutByteSlice::to_array(self : MutByteSlice) -> FixedArray[Byte] {
  FixedArray::makei(self.len, i => self.buf[self.offset + i])
}

///|
fn MutByteSlice::check_window(
  self : MutByteSlice,
  at : Int32,
  need : Int32,
) -> Int32 raise Refused {
  if at < 0 {
    raise NegativeLength(at)
  }
  if need < 0 {
    raise NegativeLength(need)
  }
  let avail = self.len - at
  if avail < need {
    raise OutOfBounds(offset=at, need~, avail=if avail < 0 { 0 } else { avail })
  }
  self.offset + at
}

///|
/// Read a single byte at `index` with bounds checking.
pub fn MutByteSlice::get(
  self : MutByteSlice,
  index : Int32,
) -> Byte raise Refused {
  let pos = self.check_window(index, 1)
  self.buf[pos]
}

///|
/// Read a single byte at `index` (`slice[i]`), aborting if out of bounds.
#alias("_[_]")
pub fn MutByteSlice::at(self : MutByteSlice, index : Int32) -> Byte {
  if index < 0 || index >= self.len {
    abort("moonvar: MutByteSlice index \{index} out of bounds 0..\{self.len}")
  }
  self.buf[self.offset + index]
}

///|
/// Write a single byte at `index` with bounds checking.
pub fn MutByteSlice::set(
  self : MutByteSlice,
  index : Int32,
  val : Byte,
) -> Unit raise Refused {
  let pos = self.check_window(index, 1)
  self.buf[pos] = val
}

///|
/// Write a single byte at `index` (`slice[i] = b`), aborting if out of bounds.
#alias("_[_]=_")
pub fn MutByteSlice::set_at(
  self : MutByteSlice,
  index : Int32,
  val : Byte,
) -> Unit {
  if index < 0 || index >= self.len {
    abort("moonvar: MutByteSlice index \{index} out of bounds 0..\{self.len}")
  }
  self.buf[self.offset + index] = val
}

///|
/// Return a clamped zero-copy sub-slice (`slice[start:end]`).
#alias("_[_:_]")
pub fn MutByteSlice::view(
  self : MutByteSlice,
  start~ : Int32 = 0,
  end? : Int32,
) -> MutByteSlice {
  let lo = if start < 0 {
    0
  } else if start > self.len {
    self.len
  } else {
    start
  }
  let hi_raw = match end {
    Some(e) => e
    None => self.len
  }
  let hi = if hi_raw < lo {
    lo
  } else if hi_raw > self.len {
    self.len
  } else {
    hi_raw
  }
  { buf: self.buf, offset: self.offset + lo, len: hi - lo, }
}

///|
/// Fill every byte in the slice with `val`.
pub fn MutByteSlice::fill(self : MutByteSlice, val : Byte) -> Unit {
  for i in 0..<self.len {
    self.buf[self.offset + i] = val
  }
}

///|
/// Copy `src` bytes into `self` starting at `at`.
pub fn MutByteSlice::copy_from(
  self : MutByteSlice,
  src : BytesView,
  at~ : Int32 = 0,
) -> Unit raise Refused {
  let base = self.check_window(at, src.length())
  for i in 0..<src.length() {
    self.buf[base + i] = src[i]
  }
}

///|
/// Overlap-safe copy (memmove semantics) from `src` into `self` starting at `at`.
pub fn MutByteSlice::copy_from_slice(
  self : MutByteSlice,
  src : MutByteSlice,
  at~ : Int32 = 0,
) -> Unit raise Refused {
  let dst_base = self.check_window(at, src.len)
  let src_base = src.offset
  let n = src.len
  // Copying backward when destination offset exceeds source offset preserves
  // aliasing overlaps on identical backing storage without needing pointer identity.
  if dst_base > src_base {
    for i = n - 1; i >= 0; i = i - 1 {
      self.buf[dst_base + i] = src.buf[src_base + i]
    }
  } else {
    for i in 0..<n {
      self.buf[dst_base + i] = src.buf[src_base + i]
    }
  }
}

///|
/// Read an unsigned 8-bit integer at `at`.
pub fn MutByteSlice::get_u8(
  self : MutByteSlice,
  at : Int32,
) -> Int32 raise Refused {
  let p = self.check_window(at, 1)
  self.buf[p].to_int()
}

///|
/// Write an unsigned 8-bit integer at `at`.
pub fn MutByteSlice::put_u8(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
) -> Unit raise Refused {
  let p = self.check_window(at, 1)
  self.buf[p] = (v & 0xff).to_byte()
}

///|
/// Read a signed 8-bit integer at `at` as `Int`.
pub fn MutByteSlice::get_i8(
  self : MutByteSlice,
  at : Int32,
) -> Int32 raise Refused {
  let p = self.check_window(at, 1)
  let v = self.buf[p].to_int()
  if v >= 128 {
    v - 256
  } else {
    v
  }
}

///|
/// Write a signed 8-bit integer at `at`.
pub fn MutByteSlice::put_i8(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
) -> Unit raise Refused {
  let p = self.check_window(at, 1)
  self.buf[p] = (v & 0xff).to_byte()
}

///|
/// Read an unsigned 16-bit integer at `at`.
pub fn MutByteSlice::get_u16(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let p = self.check_window(at, 2)
  let b0 = self.buf[p].to_int()
  let b1 = self.buf[p + 1].to_int()
  match order {
    Big => (b0 << 8) | b1
    Little => b0 | (b1 << 8)
  }
}

///|
/// Write an unsigned 16-bit integer at `at`.
pub fn MutByteSlice::put_u16(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  let p = self.check_window(at, 2)
  match order {
    Big => {
      self.buf[p] = ((v >> 8) & 0xff).to_byte()
      self.buf[p + 1] = (v & 0xff).to_byte()
    }
    Little => {
      self.buf[p] = (v & 0xff).to_byte()
      self.buf[p + 1] = ((v >> 8) & 0xff).to_byte()
    }
  }
}

///|
/// Read a signed 16-bit integer at `at`.
pub fn MutByteSlice::get_i16(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let v = self.get_u16(at, order~)
  if v >= 0x8000 {
    v - 0x10000
  } else {
    v
  }
}

///|
/// Write a signed 16-bit integer at `at`.
pub fn MutByteSlice::put_i16(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.put_u16(at, v, order~)
}

///|
/// Read an unsigned 24-bit integer at `at`.
pub fn MutByteSlice::get_u24(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let p = self.check_window(at, 3)
  let b0 = self.buf[p].to_int()
  let b1 = self.buf[p + 1].to_int()
  let b2 = self.buf[p + 2].to_int()
  match order {
    Big => (b0 << 16) | (b1 << 8) | b2
    Little => b0 | (b1 << 8) | (b2 << 16)
  }
}

///|
/// Write an unsigned 24-bit integer at `at`.
pub fn MutByteSlice::put_u24(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  let p = self.check_window(at, 3)
  match order {
    Big => {
      self.buf[p] = ((v >> 16) & 0xff).to_byte()
      self.buf[p + 1] = ((v >> 8) & 0xff).to_byte()
      self.buf[p + 2] = (v & 0xff).to_byte()
    }
    Little => {
      self.buf[p] = (v & 0xff).to_byte()
      self.buf[p + 1] = ((v >> 8) & 0xff).to_byte()
      self.buf[p + 2] = ((v >> 16) & 0xff).to_byte()
    }
  }
}

///|
/// Read an unsigned 32-bit integer at `at`.
pub fn MutByteSlice::get_u32(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> UInt32 raise Refused {
  let p = self.check_window(at, 4)
  let b0 = self.buf[p].to_uint()
  let b1 = self.buf[p + 1].to_uint()
  let b2 = self.buf[p + 2].to_uint()
  let b3 = self.buf[p + 3].to_uint()
  match order {
    Big => (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
    Little => b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)
  }
}

///|
/// Write an unsigned 32-bit integer at `at`.
pub fn MutByteSlice::put_u32(
  self : MutByteSlice,
  at : Int32,
  v : UInt32,
  order~ : Order = Big,
) -> Unit raise Refused {
  let p = self.check_window(at, 4)
  match order {
    Big => {
      self.buf[p] = ((v >> 24) & 0xffU).to_byte()
      self.buf[p + 1] = ((v >> 16) & 0xffU).to_byte()
      self.buf[p + 2] = ((v >> 8) & 0xffU).to_byte()
      self.buf[p + 3] = (v & 0xffU).to_byte()
    }
    Little => {
      self.buf[p] = (v & 0xffU).to_byte()
      self.buf[p + 1] = ((v >> 8) & 0xffU).to_byte()
      self.buf[p + 2] = ((v >> 16) & 0xffU).to_byte()
      self.buf[p + 3] = ((v >> 24) & 0xffU).to_byte()
    }
  }
}

///|
/// Read a signed 32-bit integer at `at`.
pub fn MutByteSlice::get_i32(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Int32 raise Refused {
  self.get_u32(at, order~).reinterpret_as_int()
}

///|
/// Write a signed 32-bit integer at `at`.
pub fn MutByteSlice::put_i32(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.put_u32(at, v.reinterpret_as_uint(), order~)
}

///|
/// Read an unsigned 64-bit integer at `at`.
pub fn MutByteSlice::get_u64(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> UInt64 raise Refused {
  let p = self.check_window(at, 8)
  match order {
    Big => {
      let mut acc = 0UL
      for i in 0..<8 {
        acc = (acc << 8) | self.buf[p + i].to_uint64()
      }
      acc
    }
    Little => {
      let mut acc = 0UL
      for i in 0..<8 {
        acc = acc | (self.buf[p + i].to_uint64() << (i * 8))
      }
      acc
    }
  }
}

///|
/// Write an unsigned 64-bit integer at `at`.
pub fn MutByteSlice::put_u64(
  self : MutByteSlice,
  at : Int32,
  v : UInt64,
  order~ : Order = Big,
) -> Unit raise Refused {
  let p = self.check_window(at, 8)
  match order {
    Big =>
      for i in 0..<8 {
        self.buf[p + i] = ((v >> ((7 - i) * 8)) & 0xffUL).to_byte()
      }
    Little =>
      for i in 0..<8 {
        self.buf[p + i] = ((v >> (i * 8)) & 0xffUL).to_byte()
      }
  }
}

///|
/// Read a signed 64-bit integer at `at`.
pub fn MutByteSlice::get_i64(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Int64 raise Refused {
  self.get_u64(at, order~).reinterpret_as_int64()
}

///|
/// Write a signed 64-bit integer at `at`.
pub fn MutByteSlice::put_i64(
  self : MutByteSlice,
  at : Int32,
  v : Int64,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.put_u64(at, v.reinterpret_as_uint64(), order~)
}

///|
/// Read an IEEE 754 32-bit float at `at`.
pub fn MutByteSlice::get_f32(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Float raise Refused {
  Float::reinterpret_from_uint(self.get_u32(at, order~))
}

///|
/// Write an IEEE 754 32-bit float at `at`.
pub fn MutByteSlice::put_f32(
  self : MutByteSlice,
  at : Int32,
  v : Float,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.put_u32(at, v.reinterpret_as_uint(), order~)
}

///|
/// Read an IEEE 754 64-bit double at `at`.
pub fn MutByteSlice::get_f64(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Double raise Refused {
  self.get_u64(at, order~).reinterpret_as_double()
}

///|
/// Write an IEEE 754 64-bit double at `at`.
pub fn MutByteSlice::put_f64(
  self : MutByteSlice,
  at : Int32,
  v : Double,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.put_u64(at, v.reinterpret_as_uint64(), order~)
}

///|
/// Read a 128-bit integer (`Words128`) at `at`.
pub fn MutByteSlice::get_u128(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Words128 raise Refused {
  let _ = self.check_window(at, 16)
  let first = self.get_u64(at, order~)
  let second = self.get_u64(at + 8, order~)
  match order {
    Big => { hi: first, lo: second, }
    Little => { hi: second, lo: first, }
  }
}

///|
/// Write a 128-bit integer (`Words128`) at `at`.
pub fn MutByteSlice::put_u128(
  self : MutByteSlice,
  at : Int32,
  v : Words128,
  order~ : Order = Big,
) -> Unit raise Refused {
  let _ = self.check_window(at, 16)
  match order {
    Big => {
      self.put_u64(at, v.hi, order=Big)
      self.put_u64(at + 8, v.lo, order=Big)
    }
    Little => {
      self.put_u64(at, v.lo, order=Little)
      self.put_u64(at + 8, v.hi, order=Little)
    }
  }
}

///|
/// Read a 256-bit integer (`Words256`) at `at`.
pub fn MutByteSlice::get_u256(
  self : MutByteSlice,
  at : Int32,
  order~ : Order = Big,
) -> Words256 raise Refused {
  let _ = self.check_window(at, 32)
  let a = self.get_u64(at, order~)
  let b = self.get_u64(at + 8, order~)
  let c = self.get_u64(at + 16, order~)
  let d = self.get_u64(at + 24, order~)
  match order {
    Big => { w3: a, w2: b, w1: c, w0: d, }
    Little => { w3: d, w2: c, w1: b, w0: a, }
  }
}

///|
/// Write a 256-bit integer (`Words256`) at `at`.
pub fn MutByteSlice::put_u256(
  self : MutByteSlice,
  at : Int32,
  v : Words256,
  order~ : Order = Big,
) -> Unit raise Refused {
  let _ = self.check_window(at, 32)
  match order {
    Big => {
      self.put_u64(at, v.w3, order=Big)
      self.put_u64(at + 8, v.w2, order=Big)
      self.put_u64(at + 16, v.w1, order=Big)
      self.put_u64(at + 24, v.w0, order=Big)
    }
    Little => {
      self.put_u64(at, v.w0, order=Little)
      self.put_u64(at + 8, v.w1, order=Little)
      self.put_u64(at + 16, v.w2, order=Little)
      self.put_u64(at + 24, v.w3, order=Little)
    }
  }
}
