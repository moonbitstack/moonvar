// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Forward bounded writer into a caller-owned `MutByteSlice`.
struct SliceWriter {
  slice : MutByteSlice
  mut pos : Int32
}

///|
/// Create a `SliceWriter` positioned at byte 0 of `slice`.
pub fn SliceWriter::of(slice : MutByteSlice) -> SliceWriter {
  { slice, pos: 0, }
}

///|
/// Current write offset in bytes.
pub fn SliceWriter::pos(self : SliceWriter) -> Int32 {
  self.pos
}

///|
/// Writable capacity remaining in bytes.
pub fn SliceWriter::remaining(self : SliceWriter) -> Int32 {
  self.slice.length() - self.pos
}

///|
/// Return the written prefix `[0, pos)` as a `MutByteSlice`.
pub fn SliceWriter::written(self : SliceWriter) -> MutByteSlice {
  { buf: self.slice.buf, offset: self.slice.offset, len: self.pos, }
}

///|
/// Move the write position to `pos`.
pub fn SliceWriter::seek(self : SliceWriter, pos : Int32) -> Unit raise Refused {
  if pos < 0 {
    raise NegativeLength(pos)
  }
  if pos > self.slice.length() {
    raise OutOfBounds(offset=pos, need=0, avail=self.slice.length())
  }
  self.pos = pos
}

///|
/// Write `src` bytes sequentially into the backing slice.
pub fn SliceWriter::write_bytes(
  self : SliceWriter,
  src : BytesView,
) -> Unit raise Refused {
  self.slice.copy_from(src, at=self.pos)
  self.pos = self.pos + src.length()
}

///|
/// Write `src` slice sequentially into the backing slice.
pub fn SliceWriter::write_slice(
  self : SliceWriter,
  src : MutByteSlice,
) -> Unit raise Refused {
  self.slice.copy_from_slice(src, at=self.pos)
  self.pos = self.pos + src.length()
}

///|
/// Write an unsigned 8-bit integer.
pub fn SliceWriter::write_u8(
  self : SliceWriter,
  v : Int32,
) -> Unit raise Refused {
  self.slice.put_u8(self.pos, v)
  self.pos = self.pos + 1
}

///|
/// Write a signed 8-bit integer.
pub fn SliceWriter::write_i8(
  self : SliceWriter,
  v : Int32,
) -> Unit raise Refused {
  self.slice.put_i8(self.pos, v)
  self.pos = self.pos + 1
}

///|
/// Write an unsigned 16-bit integer.
pub fn SliceWriter::write_u16(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u16(self.pos, v, order~)
  self.pos = self.pos + 2
}

///|
/// Write a signed 16-bit integer.
pub fn SliceWriter::write_i16(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i16(self.pos, v, order~)
  self.pos = self.pos + 2
}

///|
/// Write an unsigned 24-bit integer.
pub fn SliceWriter::write_u24(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u24(self.pos, v, order~)
  self.pos = self.pos + 3
}

///|
/// Write an unsigned 32-bit integer.
pub fn SliceWriter::write_u32(
  self : SliceWriter,
  v : UInt32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write a signed 32-bit integer.
pub fn SliceWriter::write_i32(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write an unsigned 64-bit integer.
pub fn SliceWriter::write_u64(
  self : SliceWriter,
  v : UInt64,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write a signed 64-bit integer.
pub fn SliceWriter::write_i64(
  self : SliceWriter,
  v : Int64,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write an IEEE 754 32-bit float.
pub fn SliceWriter::write_f32(
  self : SliceWriter,
  v : Float,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_f32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write an IEEE 754 64-bit double.
pub fn SliceWriter::write_f64(
  self : SliceWriter,
  v : Double,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_f64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write a 128-bit integer (`Words128`).
pub fn SliceWriter::write_u128(
  self : SliceWriter,
  v : Words128,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u128(self.pos, v, order~)
  self.pos = self.pos + 16
}

///|
/// Write a 256-bit integer (`Words256`).
pub fn SliceWriter::write_u256(
  self : SliceWriter,
  v : Words256,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u256(self.pos, v, order~)
  self.pos = self.pos + 32
}

///|
/// Write an unsigned 64-bit value in LEB128 form without heap allocation.
pub fn SliceWriter::write_leb128(
  self : SliceWriter,
  v : UInt64,
) -> Unit raise Refused {
  let mut rest = v
  let mut need = 1
  let mut probe = v >> 7
  while probe > 0UL {
    need = need + 1
    probe = probe >> 7
  }
  let _ = self.slice.check_window(self.pos, need)
  while rest >= 0x80UL {
    self.slice.put_u8(self.pos, ((rest & 0x7fUL) | 0x80UL).to_int())
    self.pos = self.pos + 1
    rest = rest >> 7
  }
  self.slice.put_u8(self.pos, rest.to_int())
  self.pos = self.pos + 1
}

///|
/// Write a signed 64-bit value in two's-complement SLEB128 form without allocation.
pub fn SliceWriter::write_leb128_signed(
  self : SliceWriter,
  v : Int64,
) -> Unit raise Refused {
  let mut need = 1
  let mut probe = v
  for ;; {
    let sign = (probe & 0x40L) != 0L
    probe = probe >> 7
    if (probe == 0L && !sign) || (probe == -1L && sign) {
      break
    }
    need = need + 1
  }
  let _ = self.slice.check_window(self.pos, need)
  let mut rest = v
  let mut more = true
  while more {
    let octet = (rest & 0x7fL).to_int()
    rest = rest >> 7
    let sign = (octet & 0x40) != 0
    more = !((rest == 0L && !sign) || (rest == -1L && sign))
    self.slice.put_u8(self.pos, if more { octet | 0x80 } else { octet })
    self.pos = self.pos + 1
  }
}

///|
/// Write an RFC 9000 §16 QUIC variable-length integer in place without allocation.
pub fn SliceWriter::write_quic(
  self : SliceWriter,
  v : UInt64,
) -> Unit raise Refused {
  if v <= 0x3fUL {
    let _ = self.slice.check_window(self.pos, 1)
    self.slice.put_u8(self.pos, v.to_int())
    self.pos = self.pos + 1
  } else if v <= 0x3fffUL {
    self.write_u16(0x4000 | v.to_int(), order=Big)
  } else if v <= 0x3fffffffUL {
    self.write_u32(0x8000_0000U | v.to_uint(), order=Big)
  } else if v <= 0x3fff_ffff_ffff_ffffUL {
    self.write_u64(0xc000_0000_0000_0000UL | v, order=Big)
  } else {
    raise Overflow("QUIC varint exceeds 62 bits")
  }
}

///|
/// Write a trailing-zero prefix varint (vint64 style, 1..=9 bytes) without allocation.
pub fn SliceWriter::write_vint(
  self : SliceWriter,
  v : UInt64,
) -> Unit raise Refused {
  let n = if v < 1UL << 7 {
    1
  } else if v < 1UL << 14 {
    2
  } else if v < 1UL << 21 {
    3
  } else if v < 1UL << 28 {
    4
  } else if v < 1UL << 35 {
    5
  } else if v < 1UL << 42 {
    6
  } else if v < 1UL << 49 {
    7
  } else if v < 1UL << 56 {
    8
  } else {
    9
  }
  let _ = self.slice.check_window(self.pos, n)
  if n == 9 {
    self.slice.put_u8(self.pos, 0)
    self.pos = self.pos + 1
    self.write_u64(v, order=Little)
    return
  }
  let shift = n - 1
  let encoded = (v << (shift + 1)) | (1UL << shift)
  for i in 0..<n {
    self.slice.put_u8(self.pos, ((encoded >> (i * 8)) & 0xffUL).to_int())
    self.pos = self.pos + 1
  }
}
