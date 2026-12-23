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
