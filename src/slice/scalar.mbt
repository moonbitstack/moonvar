// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Read an unsigned 8-bit integer at `at`.
pub fn MutByteSlice::get_u8(
  self : MutByteSlice,
  at : Int32,
) -> Int32 raise Refused {
  self.buf[self.check_window(at, 1)].to_int()
}

///|
/// Write an unsigned 8-bit integer at `at`.
pub fn MutByteSlice::put_u8(
  self : MutByteSlice,
  at : Int32,
  v : Int32,
) -> Unit raise Refused {
  self.buf[self.check_window(at, 1)] = (v & 0xff).to_byte()
}

///|
/// Read a signed 8-bit integer at `at`.
pub fn MutByteSlice::get_i8(
  self : MutByteSlice,
  at : Int32,
) -> Int32 raise Refused {
  let v = self.get_u8(at)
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
  self.put_u8(at, v)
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
  let mut acc = 0UL
  match order {
    Big =>
      for i in 0..<8 {
        acc = (acc << 8) | self.buf[p + i].to_uint64()
      }
    Little =>
      for i in 0..<8 {
        acc = acc | (self.buf[p + i].to_uint64() << (i * 8))
      }
  }
  acc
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
