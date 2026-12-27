// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Plain-old-data encoding contract for fixed-size types stored in byte buffers.
///
/// Kept object-safe so callers can pass `&Pod` values uniformly for serialization.
pub(open) trait Pod {
  fn byte_size(Self) -> Int32
  fn encode_le(Self, @slice.MutByteSlice, Int32) -> Unit raise @slice.Refused
  fn encode_be(Self, @slice.MutByteSlice, Int32) -> Unit raise @slice.Refused = _
}

///|
/// Default big-endian encoder delegates to `encode_le` unless overridden by a type.
impl Pod with fn encode_be(self, slice, idx) {
  self.encode_le(slice, idx)
}

///|
/// Companion symmetric decoding contract for fixed-size `Pod` types.
pub(open) trait PodDecode {
  fn decode_le(PodView, Int32) -> Self raise @slice.Refused
  fn decode_be(PodView, Int32) -> Self raise @slice.Refused
}

///|
/// Fixed element byte size and alignment contract for a `Pod` array projection.
#derive(Eq, Debug)
pub(all) struct PodLayout {
  elem_size : Int32
  align : Int32
}

///|
/// Construct a `PodLayout` for elements of `elem_size` bytes with `align`.
pub fn PodLayout::new(elem_size : Int32, align~ : Int32 = 1) -> PodLayout {
  { elem_size, align, }
}

///|
/// Validate `byte_len` against the layout and return the element count.
pub fn PodLayout::validate(
  self : PodLayout,
  byte_len : Int32,
) -> Int32 raise @slice.Refused {
  if self.elem_size <= 0 || self.align <= 0 {
    raise @slice.Refused::NegativeLength(self.elem_size)
  }
  if byte_len < 0 {
    raise @slice.Refused::NegativeLength(byte_len)
  }
  if byte_len % self.elem_size != 0 || self.elem_size % self.align != 0 {
    raise @slice.Refused::LengthMismatch(expected=self.elem_size, got=byte_len)
  }
  byte_len / self.elem_size
}

///|
fn check_index(
  count : Int32,
  elem_size : Int32,
  idx : Int32,
  field_off : Int32,
  need : Int32,
  total_len : Int32,
) -> Int32 raise @slice.Refused {
  if idx < 0 || idx >= count || field_off < 0 || field_off + need > elem_size {
    raise @slice.Refused::OutOfBounds(
      offset=idx * elem_size + field_off,
      need~,
      avail=total_len,
    )
  }
  idx * elem_size + field_off
}

///|
/// Three-component IEEE 754 `Float` vector laid out as 12 contiguous bytes.
#derive(Eq, Debug)
pub(all) struct Vec3F32 {
  x : Float
  y : Float
  z : Float
}

///|
pub impl Pod for Vec3F32 with fn byte_size(_self) {
  12
}

///|
pub impl Pod for Vec3F32 with fn encode_le(self, slice, idx) {
  let mv = PodMutView::cast(slice, 12, align=4)
  mv.set_f32_le(idx, self.x, field_off=0)
  mv.set_f32_le(idx, self.y, field_off=4)
  mv.set_f32_le(idx, self.z, field_off=8)
}

///|
pub impl Pod for Vec3F32 with fn encode_be(self, slice, idx) {
  let mv = PodMutView::cast(slice, 12, align=4)
  mv.set_f32(idx, self.x, field_off=0, order=@fixed.Order::Big)
  mv.set_f32(idx, self.y, field_off=4, order=@fixed.Order::Big)
  mv.set_f32(idx, self.z, field_off=8, order=@fixed.Order::Big)
}

///|
/// Decode a little-endian `Vec3F32` at element index `idx`.
pub fn Vec3F32::decode_le(
  view : PodView,
  idx : Int32,
) -> Vec3F32 raise @slice.Refused {
  {
    x: view.get_f32_le(idx, field_off=0),
    y: view.get_f32_le(idx, field_off=4),
    z: view.get_f32_le(idx, field_off=8),
  }
}

///|
/// Decode a big-endian `Vec3F32` at element index `idx`.
pub fn Vec3F32::decode_be(
  view : PodView,
  idx : Int32,
) -> Vec3F32 raise @slice.Refused {
  {
    x: view.get_f32(idx, field_off=0, order=@fixed.Order::Big),
    y: view.get_f32(idx, field_off=4, order=@fixed.Order::Big),
    z: view.get_f32(idx, field_off=8, order=@fixed.Order::Big),
  }
}

///|
pub impl PodDecode for Vec3F32 with fn decode_le(view, idx) {
  Vec3F32::decode_le(view, idx)
}

///|
pub impl PodDecode for Vec3F32 with fn decode_be(view, idx) {
  Vec3F32::decode_be(view, idx)
}
