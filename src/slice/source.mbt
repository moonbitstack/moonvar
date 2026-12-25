// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Random-access, positional byte source backed by 64-bit offsets.
///
/// Streaming readers (`mooncsv`, container demuxers, protocol parsers) read chunks
/// directly into caller-owned `MutByteSlice` windows without forcing whole-payload copies.
pub(open) trait ByteSource {
  fn length(Self) -> Int64
  fn read_at(Self, offset : Int64, dst : MutByteSlice) -> Int32 raise Refused
}

///|
/// Read up to `dst.length()` bytes into `dst` starting at `offset`, raising `Truncated`
/// only when fewer bytes exist before EOF than `dst.length()`.
pub fn read_exact_at(
  src : &ByteSource,
  offset : Int64,
  dst : MutByteSlice,
) -> Unit raise Refused {
  if offset < 0L {
    raise OutOfBounds(offset=-1, need=dst.length(), avail=0)
  }
  let mut filled = 0
  let total_need = dst.length()
  while filled < total_need {
    let window = dst.sub(filled, end=total_need)
    let got = src.read_at(offset + filled.to_int64(), window)
    if got == 0 {
      raise Truncated(
        offset=offset + filled.to_int64(),
        need=total_need,
        avail=filled,
      )
    }
    filled = filled + got
  }
}

///|
/// Copy `len` bytes from `src` starting at `offset` into an immutable `Bytes`.
pub fn read_bytes_at(
  src : &ByteSource,
  offset : Int64,
  len : Int32,
) -> Bytes raise Refused {
  if len < 0 {
    raise NegativeLength(len)
  }
  if len == 0 {
    if offset < 0L {
      raise OutOfBounds(offset=-1, need=0, avail=0)
    }
    return b""
  }
  let dst = MutByteSlice::alloc(len)
  read_exact_at(src, offset, dst)
  dst.to_bytes()
}

///|
/// Read an unsigned 16-bit integer from `src` at 64-bit `offset` using `order`.
pub fn read_u16_at(
  src : &ByteSource,
  offset : Int64,
  order~ : @fixed.Order = Little,
) -> Int32 raise Refused {
  let raw = read_bytes_at(src, offset, 2)
  match @fixed.read_u16(raw[:], at=0, order~) {
    Some(v) => v
    None => raise Truncated(offset~, need=2, avail=raw.length())
  }
}

///|
/// Read a signed 32-bit integer from `src` at 64-bit `offset` using `order`.
pub fn read_i32_at(
  src : &ByteSource,
  offset : Int64,
  order~ : @fixed.Order = Little,
) -> Int32 raise Refused {
  let raw = read_bytes_at(src, offset, 4)
  match @fixed.read_i32(raw[:], at=0, order~) {
    Some(v) => v
    None => raise Truncated(offset~, need=4, avail=raw.length())
  }
}

///|
/// Read an unsigned 32-bit integer from `src` at 64-bit `offset` using `order`.
pub fn read_u32_at(
  src : &ByteSource,
  offset : Int64,
  order~ : @fixed.Order = Little,
) -> UInt32 raise Refused {
  let raw = read_bytes_at(src, offset, 4)
  match @fixed.read_u32(raw[:], at=0, order~) {
    Some(v) => v
    None => raise Truncated(offset~, need=4, avail=raw.length())
  }
}

///|
/// Read a signed 64-bit integer from `src` at 64-bit `offset` using `order`.
pub fn read_i64_at(
  src : &ByteSource,
  offset : Int64,
  order~ : @fixed.Order = Little,
) -> Int64 raise Refused {
  let raw = read_bytes_at(src, offset, 8)
  match @fixed.read_i64(raw[:], at=0, order~) {
    Some(v) => v
    None => raise Truncated(offset~, need=8, avail=raw.length())
  }
}

///|
/// Read an unsigned 64-bit integer from `src` at 64-bit `offset` using `order`.
pub fn read_u64_at(
  src : &ByteSource,
  offset : Int64,
  order~ : @fixed.Order = Little,
) -> UInt64 raise Refused {
  let raw = read_bytes_at(src, offset, 8)
  match @fixed.read_u64(raw[:], at=0, order~) {
    Some(v) => v
    None => raise Truncated(offset~, need=8, avail=raw.length())
  }
}

///|
/// Single contiguous byte buffer implementing `ByteSource`.
struct BytesSource {
  data : BytesView
}

///|
/// Wrap immutable bytes as a positional `ByteSource`.
pub fn BytesSource::of(data : BytesView) -> BytesSource {
  { data, }
}

///|
pub impl ByteSource for BytesSource with fn length(self) {
  self.data.length().to_int64()
}

///|
pub impl ByteSource for BytesSource with fn read_at(self, offset, dst) {
  if offset < 0L {
    raise OutOfBounds(offset=-1, need=dst.length(), avail=0)
  }
  let total = self.data.length().to_int64()
  if offset >= total || dst.is_empty() {
    return 0
  }
  let start = offset.to_int()
  let avail = self.data.length() - start
  let count = if avail < dst.length() { avail } else { dst.length() }
  dst.copy_from(self.data[start:start + count])
  count
}

///|
/// Discontiguous sequence of byte views presented as one virtual 64-bit `ByteSource`.
///
/// Uses binary search over cumulative 64-bit end offsets so cross-segment reads run in
/// `O(log segments + copied_bytes)` without flattening the segments first.
struct SegmentedSource {
  segments : Array[BytesView]
  ends : Array[Int64]
  total : Int64
}

///|
/// Construct a `SegmentedSource` over ordered byte chunks.
pub fn SegmentedSource::of(
  segments : Array[BytesView],
) -> SegmentedSource raise Refused {
  let ends : Array[Int64] = Array::make(segments.length(), 0L)
  let mut acc = 0L
  for i, seg in segments {
    let seg_len = seg.length().to_int64()
    if 9223372036854775807L - acc < seg_len {
      raise Overflow("segment lengths exceed Int64")
    }
    acc = acc + seg_len
    ends[i] = acc
  }
  { segments, ends, total: acc, }
}

///|
pub impl ByteSource for SegmentedSource with fn length(self) {
  self.total
}

///|
fn SegmentedSource::find_segment(
  self : SegmentedSource,
  offset : Int64,
) -> Int32 {
  let mut lo = 0
  let mut hi = self.ends.length() - 1
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if self.ends[mid] <= offset {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  lo
}

///|
pub impl ByteSource for SegmentedSource with fn read_at(self, offset, dst) {
  if offset < 0L {
    raise OutOfBounds(offset=-1, need=dst.length(), avail=0)
  }
  if offset >= self.total || dst.is_empty() {
    return 0
  }
  let mut idx = self.find_segment(offset)
  let mut pos = offset
  let mut copied = 0
  let target_len = dst.length()
  while copied < target_len && idx < self.segments.length() {
    let seg = self.segments[idx]
    let seg_end = self.ends[idx]
    let seg_start = seg_end - seg.length().to_int64()
    if pos < seg_end {
      let in_seg = (pos - seg_start).to_int()
      let avail = seg.length() - in_seg
      let want = target_len - copied
      let take = if avail < want { avail } else { want }
      dst.copy_from(seg[in_seg:in_seg + take], at=copied)
      copied = copied + take
      pos = pos + take.to_int64()
    }
    idx = idx + 1
  }
  copied
}
