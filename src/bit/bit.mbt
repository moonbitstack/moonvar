// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Bit packing direction within each octet.
#derive(Eq, Debug)
pub(all) enum BitOrder {
  Msb // Most-significant bit first (network, JPEG, H.264/HEVC).
  Lsb // Least-significant bit first (DEFLATE, Zstd, WebP).
}

///|
/// Why a bit stream read or write was refused.
#derive(Eq, Debug)
pub(all) suberror Refused {
  Truncated(need~ : Int32, avail~ : Int32)
  InvalidWidth(Int32)
  Overflow(String)
}

///|
pub impl Show for Refused with fn output(self, logger) {
  match self {
    Truncated(need~, avail~) =>
      logger.write_string("Truncated(need=\{need}, avail=\{avail})")
    InvalidWidth(w) => logger.write_string("InvalidWidth(\{w})")
    Overflow(msg) => logger.write_string("Overflow(\{msg})")
  }
}

///|
fn low_mask(n : Int32) -> UInt64 {
  if n <= 0 {
    0UL
  } else if n >= 64 {
    0xffff_ffff_ffff_ffffUL
  } else {
    (1UL << n) - 1UL
  }
}

///|
/// Register-buffered reader supporting both MSB-first and LSB-first bit streams.
pub struct BitReader {
  data : BytesView
  order : BitOrder
  mut byte_pos : Int32
  mut acc : UInt64
  mut acc_bits : Int32
}

///|
/// Construct a `BitReader` over `data` using `order` (default `Msb`).
pub fn BitReader::of(data : BytesView, order~ : BitOrder = Msb) -> BitReader {
  { data, order, byte_pos: 0, acc: 0UL, acc_bits: 0, }
}

///|
/// Total number of bits consumed so far.
pub fn BitReader::pos_bits(self : BitReader) -> Int32 {
  self.byte_pos * 8 - self.acc_bits
}

///|
/// Number of unread bits remaining.
pub fn BitReader::bits_remaining(self : BitReader) -> Int32 {
  (self.data.length() - self.byte_pos) * 8 + self.acc_bits
}

///|
/// Whether zero bits remain in the reader.
pub fn BitReader::is_empty(self : BitReader) -> Bool {
  self.byte_pos >= self.data.length() && self.acc_bits == 0
}

///|
fn BitReader::refill(self : BitReader) -> Unit {
  while self.acc_bits <= 56 && self.byte_pos < self.data.length() {
    let b = self.data[self.byte_pos].to_uint64()
    self.byte_pos = self.byte_pos + 1
    match self.order {
      Msb => self.acc = (self.acc << 8) | b
      Lsb => self.acc = self.acc | (b << self.acc_bits)
    }
    self.acc_bits = self.acc_bits + 8
  }
}

///|
/// Peek the next `n` bits (`1..=56`) without advancing the reader.
pub fn BitReader::peek_bits(
  self : BitReader,
  n : Int32,
) -> UInt64 raise Refused {
  if n < 1 || n > 56 {
    raise InvalidWidth(n)
  }
  self.refill()
  if self.acc_bits < n {
    raise Truncated(need=n, avail=self.bits_remaining())
  }
  match self.order {
    Msb => (self.acc >> (self.acc_bits - n)) & low_mask(n)
    Lsb => self.acc & low_mask(n)
  }
}

///|
/// Read the next `n` bits (`1..=64`) and advance the reader.
pub fn BitReader::read_bits(
  self : BitReader,
  n : Int32,
) -> UInt64 raise Refused {
  if n < 1 || n > 64 {
    raise InvalidWidth(n)
  }
  if n > 56 {
    let hi_n = n - 32
    let hi = self.read_bits(hi_n)
    let lo = self.read_bits(32)
    return match self.order {
      Msb => (hi << 32) | lo
      Lsb => hi | (lo << hi_n)
    }
  }
  let v = self.peek_bits(n)
  self.consume(n)
  v
}

///|
fn BitReader::consume(self : BitReader, n : Int32) -> Unit {
  self.acc_bits = self.acc_bits - n
  match self.order {
    Msb => self.acc = self.acc & low_mask(self.acc_bits)
    Lsb => self.acc = self.acc >> n
  }
}

///|
/// Read a single bit as a `Bool`.
pub fn BitReader::read_bool(self : BitReader) -> Bool raise Refused {
  self.read_bits(1) != 0UL
}

///|
/// Skip `n` bits forward.
pub fn BitReader::skip_bits(self : BitReader, n : Int32) -> Unit raise Refused {
  if n < 0 {
    raise InvalidWidth(n)
  }
  let mut left = n
  while left > 0 {
    let step = if left > 56 { 56 } else { left }
    let _ = self.read_bits(step)
    left = left - step
  }
}

///|
/// Discard trailing bits to align to the next byte boundary.
pub fn BitReader::align(self : BitReader) -> Unit {
  let rem = self.acc_bits % 8
  if rem > 0 {
    self.consume(rem)
  }
}

///|
/// Read an unsigned Exp-Golomb coded integer (`ue(v)` per H.264/HEVC §9.1).
pub fn BitReader::read_ue(self : BitReader) -> UInt64 raise Refused {
  let mut zeros = 0
  while !self.read_bool() {
    zeros = zeros + 1
    if zeros >= 64 {
      raise Overflow("Exp-Golomb leading zeros exceed 63")
    }
  }
  if zeros == 0 {
    return 0UL
  }
  let suffix = self.read_bits(zeros)
  (1UL << zeros) - 1UL + suffix
}

///|
/// Read a signed Exp-Golomb coded integer (`se(v)` per H.264/HEVC §9.1).
pub fn BitReader::read_se(self : BitReader) -> Int64 raise Refused {
  let code = self.read_ue()
  if code == 0UL {
    return 0L
  }
  let mag = ((code + 1UL) >> 1).reinterpret_as_int64()
  if (code & 1UL) == 1UL {
    mag
  } else {
    -mag
  }
}

///|
/// Register-buffered writer supporting both MSB-first and LSB-first bit streams.
pub struct BitWriter {
  buf : @buffer.Buffer
  order : BitOrder
  mut acc : UInt64
  mut acc_bits : Int32
  mut total_bits : Int32
}

///|
/// Construct a new `BitWriter` using `order` (default `Msb`).
pub fn BitWriter::of(
  order~ : BitOrder = Msb,
  capacity~ : Int32 = 64,
) -> BitWriter {
  {
    buf: @buffer.Buffer(capacity~),
    order,
    acc: 0UL,
    acc_bits: 0,
    total_bits: 0,
  }
}

///|
/// Total number of bits written (including buffered bits not yet flushed).
pub fn BitWriter::bits_written(self : BitWriter) -> Int32 {
  self.total_bits
}

///|
fn BitWriter::flush_full_bytes(self : BitWriter) -> Unit {
  while self.acc_bits >= 8 {
    match self.order {
      Msb => {
        let shift = self.acc_bits - 8
        self.buf.write_byte(((self.acc >> shift) & 0xffUL).to_byte())
        self.acc_bits = shift
        self.acc = self.acc & low_mask(shift)
      }
      Lsb => {
        self.buf.write_byte((self.acc & 0xffUL).to_byte())
        self.acc = self.acc >> 8
        self.acc_bits = self.acc_bits - 8
      }
    }
  }
}

///|
/// Write the lowest `n` bits (`1..=64`) of `value` into the stream.
pub fn BitWriter::write_bits(
  self : BitWriter,
  value : UInt64,
  n : Int32,
) -> Unit raise Refused {
  if n < 1 || n > 64 {
    raise InvalidWidth(n)
  }
  if n > 56 {
    let hi_n = n - 32
    match self.order {
      Msb => {
        self.write_bits(value >> 32, hi_n)
        self.write_bits(value & 0xffff_ffffUL, 32)
      }
      Lsb => {
        self.write_bits(value & low_mask(hi_n), hi_n)
        self.write_bits(value >> hi_n, 32)
      }
    }
    return
  }
  let masked = value & low_mask(n)
  match self.order {
    Msb => self.acc = (self.acc << n) | masked
    Lsb => self.acc = self.acc | (masked << self.acc_bits)
  }
  self.acc_bits = self.acc_bits + n
  self.total_bits = self.total_bits + n
  self.flush_full_bytes()
}

///|
/// Write a single boolean bit.
pub fn BitWriter::write_bool(self : BitWriter, v : Bool) -> Unit raise Refused {
  self.write_bits(if v { 1UL } else { 0UL }, 1)
}

///|
/// Pad with zero bits up to the next byte boundary.
pub fn BitWriter::align(self : BitWriter) -> Unit {
  if self.acc_bits == 0 {
    return
  }
  let pad = 8 - self.acc_bits
  match self.order {
    Msb => self.buf.write_byte(((self.acc << pad) & 0xffUL).to_byte())
    Lsb => self.buf.write_byte((self.acc & 0xffUL).to_byte())
  }
  self.acc = 0UL
  self.acc_bits = 0
  self.total_bits = self.total_bits + pad
}

///|
/// Return the written bytes (flushing any partial final byte with zero padding).
pub fn BitWriter::to_bytes(self : BitWriter) -> Bytes {
  self.align()
  self.buf.to_bytes()
}

///|
/// Write an unsigned Exp-Golomb coded integer (`ue(v)` per H.264/HEVC §9.1).
pub fn BitWriter::write_ue(self : BitWriter, v : UInt64) -> Unit raise Refused {
  let code = v + 1UL
  if code == 0UL {
    raise Overflow("Exp-Golomb code overflow")
  }
  let mut bits = 0
  let mut tmp = code
  while tmp > 0UL {
    tmp = tmp >> 1
    bits = bits + 1
  }
  let zeros = bits - 1
  if zeros > 0 {
    self.write_bits(0UL, zeros)
  }
  self.write_bits(code, bits)
}

///|
/// Write a signed Exp-Golomb coded integer (`se(v)` per H.264/HEVC §9.1).
pub fn BitWriter::write_se(self : BitWriter, v : Int64) -> Unit raise Refused {
  let code = if v == 0L {
    0UL
  } else if v > 0L {
    (v.reinterpret_as_uint64() << 1) - 1UL
  } else {
    (-v).reinterpret_as_uint64() << 1
  }
  self.write_ue(code)
}
