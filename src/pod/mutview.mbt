// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Bounds- and alignment-checked mutable view over packed `Pod` elements.
pub struct PodMutView {
  slice : @slice.MutByteSlice
  layout : PodLayout
  count : Int32
}

///|
/// Validate `slice` as a mutable array of elements of `elem_size` bytes aligned to `align`.
pub fn PodMutView::cast(
  slice : @slice.MutByteSlice,
  elem_size : Int32,
  align~ : Int32 = 1,
) -> PodMutView raise @slice.Refused {
  let layout = PodLayout::new(elem_size, align~)
  let count = layout.validate(slice.length())
  { slice, layout, count, }
}

///|
/// Number of elements in the view.
pub fn PodMutView::length(self : PodMutView) -> Int32 {
  self.count
}

///|
pub fn PodMutView::set_u16(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    2,
    self.slice.length(),
  )
  self.slice.put_u16(off, val, order~)
}

///|
pub fn PodMutView::set_u16_le(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u16(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodMutView::set_u16_be(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u16(idx, val, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodMutView::set_i32(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.slice.length(),
  )
  self.slice.put_i32(off, val, order~)
}

///|
pub fn PodMutView::set_i32_le(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_i32(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodMutView::set_i32_be(
  self : PodMutView,
  idx : Int32,
  val : Int32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_i32(idx, val, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodMutView::set_u32(
  self : PodMutView,
  idx : Int32,
  val : UInt32,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.slice.length(),
  )
  self.slice.put_u32(off, val, order~)
}

///|
pub fn PodMutView::set_u32_le(
  self : PodMutView,
  idx : Int32,
  val : UInt32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u32(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodMutView::set_u32_be(
  self : PodMutView,
  idx : Int32,
  val : UInt32,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u32(idx, val, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodMutView::set_u64(
  self : PodMutView,
  idx : Int32,
  val : UInt64,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    8,
    self.slice.length(),
  )
  self.slice.put_u64(off, val, order~)
}

///|
pub fn PodMutView::set_u64_le(
  self : PodMutView,
  idx : Int32,
  val : UInt64,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u64(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodMutView::set_u64_be(
  self : PodMutView,
  idx : Int32,
  val : UInt64,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_u64(idx, val, field_off~, order=@fixed.Order::Big)
}

///|
pub fn PodMutView::set_f32(
  self : PodMutView,
  idx : Int32,
  val : Float,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    4,
    self.slice.length(),
  )
  self.slice.put_f32(off, val, order~)
}

///|
pub fn PodMutView::set_f32_le(
  self : PodMutView,
  idx : Int32,
  val : Float,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_f32(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
pub fn PodMutView::set_f64(
  self : PodMutView,
  idx : Int32,
  val : Double,
  field_off~ : Int32 = 0,
  order~ : @fixed.Order = Little,
) -> Unit raise @slice.Refused {
  let off = check_index(
    self.count,
    self.layout.elem_size,
    idx,
    field_off,
    8,
    self.slice.length(),
  )
  self.slice.put_f64(off, val, order~)
}

///|
pub fn PodMutView::set_f64_le(
  self : PodMutView,
  idx : Int32,
  val : Double,
  field_off~ : Int32 = 0,
) -> Unit raise @slice.Refused {
  self.set_f64(idx, val, field_off~, order=@fixed.Order::Little)
}

///|
/// Snapshot the mutable view as an immutable `PodView`.
pub fn PodMutView::as_view(self : PodMutView) -> PodView raise @slice.Refused {
  PodView::cast(
    self.slice.to_bytes(),
    self.layout.elem_size,
    align=self.layout.align,
  )
}

///|
/// Typed mutable zero-copy projection over a `PodMutView`.
pub struct PodMutSlice[T] {
  mv : PodMutView
  encode : (T, @slice.MutByteSlice, Int32) -> Unit raise @slice.Refused
  decode : (PodView, Int32) -> T raise @slice.Refused
}

///|
/// Construct a `PodMutSlice[T]` with explicit element codec callbacks.
pub fn[T] PodMutSlice::of(
  mv : PodMutView,
  encode : (T, @slice.MutByteSlice, Int32) -> Unit raise @slice.Refused,
  decode : (PodView, Int32) -> T raise @slice.Refused,
) -> PodMutSlice[T] {
  { mv, encode, decode, }
}

///|
/// Number of typed elements in the mutable slice.
pub fn[T] PodMutSlice::length(self : PodMutSlice[T]) -> Int32 {
  self.mv.length()
}

///|
/// Whether the mutable slice has zero elements.
pub fn[T] PodMutSlice::is_empty(self : PodMutSlice[T]) -> Bool {
  self.mv.length() == 0
}

///|
/// Write `val` at element index `idx`.
pub fn[T] PodMutSlice::set(
  self : PodMutSlice[T],
  idx : Int32,
  val : T,
) -> Unit raise @slice.Refused {
  let _ = check_index(
    self.mv.count,
    self.mv.layout.elem_size,
    idx,
    0,
    self.mv.layout.elem_size,
    self.mv.slice.length(),
  )
  (self.encode)(val, self.mv.slice, idx)
}

///|
/// Read element `idx` from the backing mutable slice.
pub fn[T] PodMutSlice::get(
  self : PodMutSlice[T],
  idx : Int32,
) -> T raise @slice.Refused {
  let view = self.mv.as_view()
  (self.decode)(view, idx)
}

///|
/// Index element `idx` (`ms[i]`), aborting on out-of-bounds access.
#alias("_[_]")
pub fn[T] PodMutSlice::at(self : PodMutSlice[T], idx : Int32) -> T {
  self.get(idx) catch {
    err => abort("moonvar: PodMutSlice[\{idx}] failed: \{err}")
  }
}

///|
/// Assign element `idx` (`ms[i] = v`), aborting on out-of-bounds access.
#alias("_[_]=_")
pub fn[T] PodMutSlice::set_at(
  self : PodMutSlice[T],
  idx : Int32,
  val : T,
) -> Unit {
  self.set(idx, val) catch {
    err => abort("moonvar: PodMutSlice[\{idx}]= failed: \{err}")
  }
}

///|
/// Snapshot as an immutable typed `PodSlice[T]`.
pub fn[T] PodMutSlice::as_slice(
  self : PodMutSlice[T],
) -> PodSlice[T] raise @slice.Refused {
  PodSlice::of(self.mv.as_view(), self.decode)
}
