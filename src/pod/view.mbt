// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Bounds- and alignment-checked read-only view over packed `Pod` elements.
pub struct PodView {
  bytes : BytesView
  layout : PodLayout
  count : Int32
}

///|
/// Validate `bytes` as an array of elements of `elem_size` bytes aligned to `align`.
pub fn PodView::cast(
  bytes : BytesView,
  elem_size : Int32,
  align~ : Int32 = 1,
) -> PodView raise @slice.Refused {
  let layout = PodLayout::new(elem_size, align~)
  let count = layout.validate(bytes.length())
  { bytes, layout, count, }
}

///|
/// Number of elements in the view.
pub fn PodView::length(self : PodView) -> Int32 {
  self.count
}

///|
/// Return the raw byte window of element `idx`.
pub fn PodView::elem_slice(
  self : PodView,
  idx : Int32,
) -> BytesView raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    0,
    self.layout.elem_size,
    self.bytes.length(),
  )
  self.bytes[off:off + self.layout.elem_size]
}

///|
pub fn PodView::get_u16(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Int32 raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    2,
    self.bytes.length(),
  )
  match @fixed.read_u16(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=2,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_u16_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Int32 raise @slice.Refused {
  self.get_u16(idx, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodView::get_u16_be(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Int32 raise @slice.Refused {
  self.get_u16(idx, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodView::get_i32(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Int32 raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.bytes.length(),
  )
  match @fixed.read_i32(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=4,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_i32_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Int32 raise @slice.Refused {
  self.get_i32(idx, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodView::get_i32_be(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Int32 raise @slice.Refused {
  self.get_i32(idx, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodView::get_u32(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> UInt32 raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.bytes.length(),
  )
  match @fixed.read_u32(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=4,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_u32_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> UInt32 raise @slice.Refused {
  self.get_u32(idx, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodView::get_u32_be(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> UInt32 raise @slice.Refused {
  self.get_u32(idx, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodView::get_u64(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> UInt64 raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    8,
    self.bytes.length(),
  )
  match @fixed.read_u64(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=8,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_u64_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> UInt64 raise @slice.Refused {
  self.get_u64(idx, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodView::get_u64_be(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> UInt64 raise @slice.Refused {
  self.get_u64(idx, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodView::get_f32(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Float raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.bytes.length(),
  )
  match @fixed.read_f32(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=4,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_f32_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Float raise @slice.Refused {
  self.get_f32(idx, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodView::get_f64(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Double raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    8,
    self.bytes.length(),
  )
  match @fixed.read_f64(self.bytes, at=off, order~) {
    Some(v) => v
    None =>
      raise @slice.Refused::OutOfBounds(
        offset=off,
        need=8,
        avail=self.bytes.length(),
      )
  }
}

///|
pub fn PodView::get_f64_le(
  self : PodView,
  idx : Int32,
  field_off~ : Int32 = 0,
) -> Double raise @slice.Refused {
  self.get_f64(idx, field_off~, order=@fixed.Order::Little)
}

///|
/// Typed zero-copy read-only projection over a `PodView`.
pub struct PodSlice[T] {
  view : PodView
  decode : (PodView, Int32) -> T raise @slice.Refused
}

///|
/// Construct a `PodSlice[T]` over `view` with an explicit element decoder.
pub fn[T] PodSlice::of(
  view : PodView,
  decode : (PodView, Int32) -> T raise @slice.Refused,
) -> PodSlice[T] {
  { view, decode, }
}

///|
/// Construct a little-endian `PodSlice[T]` for any `PodDecode` type.
pub fn[T : PodDecode] PodSlice::of_le(
  bytes : BytesView,
  elem_size : Int32,
  align~ : Int32 = 1,
) -> PodSlice[T] raise @slice.Refused {
  let view = PodView::cast(bytes, elem_size, align~)
  { view, decode: (v, i) => T::decode_le(v, i), }
}

///|
/// Number of typed elements in the slice.
pub fn[T] PodSlice::length(self : PodSlice[T]) -> Int32 {
  self.view.length()
}

///|
/// Whether the slice has zero elements.
pub fn[T] PodSlice::is_empty(self : PodSlice[T]) -> Bool {
  self.view.length() == 0
}

///|
/// Decode element `idx` directly from the backing bytes with bounds checking.
pub fn[T] PodSlice::get(
  self : PodSlice[T],
  idx : Int32,
) -> T raise @slice.Refused {
  (self.decode)(self.view, idx)
}

///|
/// Index element `idx` (`slice[i]`), aborting on out-of-bounds access.
#alias("_[_]")
pub fn[T] PodSlice::at(self : PodSlice[T], idx : Int32) -> T {
  (self.decode)(self.view, idx) catch {
    err => abort("moonvar: PodSlice[\{idx}] failed: \{err}")
  }
}

///|
/// Lazily iterate over all elements without allocating an intermediate array.
pub fn[T] PodSlice::iter(self : PodSlice[T]) -> Iter[T] {
  let mut idx = 0
  let total = self.view.length()
  Iter(
    fn() {
      if idx >= total {
        return None
      }
      let cur = idx
      idx = idx + 1
      Some((self.decode)(self.view, cur)) catch {
        _ => None
      }
    },
    size_hint=total,
  )
}
