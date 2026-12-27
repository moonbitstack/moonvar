///|
pub fn law_pod_elem_offset_bounds(
  idx : Int32,
  elem_size : Int32,
  count : Int32,
  total : Int32,
) -> Bool where {
  proof_require: elem_size > 0 &&
  count >= 0 &&
  idx >= 0 &&
  idx < count &&
  total == count * elem_size,
  proof_ensure: res => res == true,
} {
  idx >= 0 && idx < count
}

///|
pub fn law_layout_size_positive(
  elem_size : Int32,
) -> Bool where {
  proof_require: elem_size > 0,
  proof_ensure: res => res == true,
} {
  elem_size >= 1
}

///|
pub fn law_align_positive(
  align : Int32,
) -> Bool where {
  proof_require: align >= 1,
  proof_ensure: res => res == true,
} {
  align >= 1
}

///|
pub fn law_pod_index_in_range(
  idx : Int32,
  count : Int32,
) -> Bool where {
  proof_require: idx >= 0 && idx < count,
  proof_ensure: res => res == true,
} {
  idx >= 0 && idx < count
}

///|
pub fn law_slice_subrange_ordered(
  start : Int32,
  end_pos : Int32,
  cap : Int32,
) -> Bool where {
  proof_require: start >= 0 && start <= end_pos && end_pos <= cap,
  proof_ensure: res => res == true,
} {
  start <= cap && end_pos - start >= 0
}

///|
pub fn law_varint_len_bounded(
  len : Int32,
) -> Bool where {
  proof_require: len >= 1 && len <= 10,
  proof_ensure: res => res,
} {
  len >= 1 && len <= 10
}

///|
pub fn law_zigzag_bijection(
  v : Int64,
) -> Bool where {
  proof_require: v >= -4611686018427387904L && v <= 4611686018427387903L,
  proof_ensure: res => res == true,
} {
  let zz = if v >= 0L { 2L * v } else { -2L * v - 1L }
  let back = if zz % 2L == 0L { zz / 2L } else { -((zz + 1L) / 2L) }
  back == v
}

///|
pub fn law_quic_tag_partition(
  tag : Int32,
) -> Bool where {
  proof_require: tag >= 0 && tag <= 3,
  proof_ensure: res => res == true,
} {
  let len = if tag == 0 {
    1
  } else if tag == 1 {
    2
  } else if tag == 2 {
    4
  } else {
    8
  }
  len == 1 || len == 2 || len == 4 || len == 8
}

///|
pub fn law_vint_ctz_length(
  tz : Int32,
) -> Bool where {
  proof_require: tz >= 0 && tz <= 8,
  proof_ensure: res => res == true,
} {
  let len = tz + 1
  len >= 1 && len <= 9
}

///|
pub fn law_bit_cursor_advance(
  pos : Int32,
  step : Int32,
  total : Int32,
) -> Bool where {
  proof_require: pos >= 0 && step >= 0 && pos <= total && step <= total - pos,
  proof_ensure: res => res == true,
} {
  let next = pos + step
  next >= pos && next <= total
}

///|
pub fn law_bp128_block_bytes(
  bit_width : Int32,
) -> Bool where {
  proof_require: bit_width >= 0 && bit_width <= 32,
  proof_ensure: res => res == true,
} {
  let bytes = 16 * bit_width
  bytes >= 0 && bytes <= 512 && bytes % 16 == 0
}
