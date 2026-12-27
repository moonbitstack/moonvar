// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Why a prefix varint decode or encode was refused.
#derive(Eq, Debug)
pub(all) suberror Refused {
  Truncated(need~ : Int32, avail~ : Int32)
  Overflow(String)
  InvalidMarker(String)
}

///|
pub impl Show for Refused with fn output(self, logger) {
  match self {
    Truncated(need~, avail~) =>
      logger.write_string("Truncated(need=\{need}, avail=\{avail})")
    Overflow(msg) => logger.write_string("Overflow(\{msg})")
    InvalidMarker(msg) => logger.write_string("InvalidMarker(\{msg})")
  }
}

///|
/// Maximum value encodable in an 8-byte RFC 8794 EBML VINT (56 payload bits).
pub let ebml_max : UInt64 = 0x00ff_ffff_ffff_ffffUL

///|
/// Trailing-zero count of a non-zero low byte (0..=7), or 8 when `b == 0`.
fn ctz_byte(b : Int32) -> Int32 {
  if b == 0 {
    return 8
  }
  let mut n = 0
  let mut x = b
  while (x & 1) == 0 {
    x = x >> 1
    n = n + 1
  }
  n
}

///|
/// Leading-zero count of a non-zero low byte (0..=7), or 8 when `b == 0`.
fn clz_byte(b : Int32) -> Int32 {
  if b == 0 {
    return 8
  }
  let mut n = 0
  let mut mask = 0x80
  while (b & mask) == 0 {
    mask = mask >> 1
    n = n + 1
  }
  n
}

///|
/// Encoded length in bytes (1..=9) of `v` in trailing-zero prefix varint form.
pub fn size(v : UInt64) -> Int32 {
  if v < 1UL << 7 {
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
}

///|
/// Encode `v` in branchless trailing-zero prefix varint form (little-endian payload).
///
/// The number of trailing zero bits in the first byte equals the number of following bytes:
/// lengths `1..=8` store `7 * len` bits; `0x00` signals 8 following raw payload bytes.
pub fn encode(v : UInt64) -> Bytes {
  let buf = @buffer.Buffer(capacity=9)
  write(buf, v)
  buf.to_bytes()
}

///|
/// Append a trailing-zero prefix varint to `buf`.
pub fn write(buf : @buffer.Buffer, v : UInt64) -> Unit {
  let n = size(v)
  if n == 9 {
    buf.write_byte(b'\x00')
    for i in 0..<8 {
      buf.write_byte(((v >> (i * 8)) & 0xffUL).to_byte())
    }
    return
  }
  let shift = n - 1
  let encoded = (v << (shift + 1)) | (1UL << shift)
  for i in 0..<n {
    buf.write_byte(((encoded >> (i * 8)) & 0xffUL).to_byte())
  }
}

///|
/// Write a trailing-zero prefix varint into a caller-owned `FixedArray[Byte]` at `at`,
/// returning the number of bytes written (1..=9).
pub fn write_slice(
  dst : FixedArray[Byte],
  at : Int32,
  v : UInt64,
) -> Int32 raise Refused {
  let n = size(v)
  let avail = dst.length() - at
  if at < 0 || avail < n {
    raise Truncated(need=n, avail=if avail < 0 { 0 } else { avail })
  }
  if n == 9 {
    dst[at] = b'\x00'
    for i in 0..<8 {
      dst[at + 1 + i] = ((v >> (i * 8)) & 0xffUL).to_byte()
    }
    return 9
  }
  let shift = n - 1
  let encoded = (v << (shift + 1)) | (1UL << shift)
  for i in 0..<n {
    dst[at + i] = ((encoded >> (i * 8)) & 0xffUL).to_byte()
  }
  n
}

///|
/// Decode a trailing-zero prefix varint from `b` at `at`, returning `(value, bytes_used)`.
pub fn decode(b : BytesView, at~ : Int32 = 0) -> (UInt64, Int32) raise Refused {
  if at < 0 {
    raise Overflow("negative offset \{at}")
  }
  let avail = b.length() - at
  if avail <= 0 {
    raise Truncated(need=1, avail=if avail < 0 { 0 } else { avail })
  }
  let first = b[at].to_int()
  let tz = ctz_byte(first)
  let len = tz + 1
  if avail < len {
    raise Truncated(need=len, avail~)
  }
  if len == 9 {
    let mut val = 0UL
    for i in 0..<8 {
      val = val | (b[at + 1 + i].to_uint64() << (i * 8))
    }
    return (val, 9)
  }
  let mut raw = 0UL
  for i in 0..<len {
    raw = raw | (b[at + i].to_uint64() << (i * 8))
  }
  (raw >> len, len)
}

///|
/// Encoded length in bytes (1..=8) of `v` in RFC 8794 EBML VINT form.
pub fn size_ebml(v : UInt64) -> Int32 raise Refused {
  if v < 1UL << 7 {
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
  } else if v <= ebml_max {
    8
  } else {
    raise Overflow("EBML VINT exceeds 56 bits")
  }
}

///|
/// Encode `v` as an RFC 8794 EBML VINT (leading-zero marker, big-endian payload).
pub fn encode_ebml(v : UInt64) -> Bytes raise Refused {
  let n = size_ebml(v)
  let buf = @buffer.Buffer(capacity=n)
  let marker = 0x80 >> (n - 1)
  let top_shift = (n - 1) * 8
  buf.write_byte((marker | ((v >> top_shift) & 0xffUL).to_int()).to_byte())
  for i = n - 2; i >= 0; i = i - 1 {
    buf.write_byte(((v >> (i * 8)) & 0xffUL).to_byte())
  }
  buf.to_bytes()
}

///|
/// Decode an RFC 8794 EBML VINT from `b` at `at`, returning `(value, bytes_used)`.
pub fn decode_ebml(
  b : BytesView,
  at~ : Int32 = 0,
) -> (UInt64, Int32) raise Refused {
  if at < 0 {
    raise Overflow("negative offset \{at}")
  }
  let avail = b.length() - at
  if avail <= 0 {
    raise Truncated(need=1, avail=if avail < 0 { 0 } else { avail })
  }
  let first = b[at].to_int()
  let lz = clz_byte(first)
  if lz >= 8 {
    raise InvalidMarker("EBML VINT leading octet cannot be 0x00")
  }
  let len = lz + 1
  if avail < len {
    raise Truncated(need=len, avail~)
  }
  let mask = (0x80 >> lz) - 1
  let mut val = (first & mask).to_uint64()
  for i = 1; i < len; i = i + 1 {
    val = (val << 8) | b[at + i].to_uint64()
  }
  (val, len)
}
