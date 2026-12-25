///|
pub(open) trait Pod {
  fn byte_size(Self) -> Int32
  fn encode_le(Self, @slice.MutByteSlice, Int32) -> Unit raise @slice.Refused
}

///|
#derive(Eq, Debug)
pub(all) struct PodLayout {
  elem_size : Int32
  align : Int32
}

///|
pub fn PodLayout::new(elem_size : Int32, align~ : Int32 = 1) -> PodLayout {
  { elem_size, align, }
}

///|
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
pub struct PodView {
  bytes : BytesView
  layout : PodLayout
  count : Int32
}

///|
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
pub fn PodView::length(self : PodView) -> Int32 {
  self.count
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
pub struct PodMutView {
  slice : @slice.MutByteSlice
  layout : PodLayout
  count : Int32
}

///|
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
pub fn PodMutView::as_view(self : PodMutView) -> PodView raise @slice.Refused {
  PodView::cast(
    self.slice.to_bytes(),
    self.layout.elem_size,
    align=self.layout.align,
  )
}

///|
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
