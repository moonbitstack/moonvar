///|
#coverage.skip
fn main {
  let buf = FixedArray::make(24, b'\x00')
  let mut_slice = @slice.MutByteSlice::of(buf)
  let v0 : @mpod.Vec3F32 = { x: 1.5, y: -2.0, z: 3.25, }
  let v1 : @mpod.Vec3F32 = { x: 4.0, y: 5.5, z: -6.5, }

  try {
    let layout = @mpod.PodLayout::new(12, align=4)
    let count = layout.validate(mut_slice.length())
    println("validated elements: \{count}")

    (v0 as &@mpod.Pod).encode_le(mut_slice, 0)
    (v1 as &@mpod.Pod).encode_le(mut_slice, 1)

    let mut_view = @mpod.PodMutView::cast(mut_slice, 12, align=4)
    mut_view.set_f32_le(1, 7.5, field_off=8)

    let view = mut_view.as_view()
    let p0 = @mpod.Vec3F32::decode_le(view, 0)
    let p1 = @mpod.Vec3F32::decode_le(view, 1)
    println("count: \{view.length()}")
    println("v0: (\{p0.x}, \{p0.y}, \{p0.z})")
    println("v1: (\{p1.x}, \{p1.y}, \{p1.z})")
  } catch {
    err => println("error: \{err}")
  }
}
