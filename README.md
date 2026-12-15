<h1 align="center">moonvar</h1>

<p align="center"><b>A number, written down as octets.</b></p>

<p align="center">
  Fixed widths, and the variable-length integers that QUIC, HPACK, protobuf and MySQL<br>
  each spell differently — for MoonBit, one package per encoding.
</p>

<p align="center">
  <a href="https://moonbitstack.github.io/moonvar/">Home</a> ·
  <a href="https://moonbitstack.github.io/moonvar/guide.html">Guide</a> ·
  <a href="https://moonbitstack.github.io/moonvar/api.html">API</a> ·
  <a href="https://mooncakes.io/docs/moonbitstack/moonvar">mooncakes</a>
</p>

---

```moonbit
// The fixed widths, either way round, reading nothing it was not given.
let buf = Buffer()
@fixed.write_u32(buf, 0x12345678)
@fixed.write_u16(buf, 0x1234, order=Little)
let wire = buf.to_bytes()
assert_eq(wire, b"\x12\x34\x56\x78\x34\x12")
assert_eq(@fixed.read_u32(wire[:]), Some(305419896))
assert_eq(@fixed.read_u32(wire[:], at=10), None) // the view is shorter

// A number the format gives no width to: the fewest octets that hold it.
assert_eq(@fixed.encode(1337UL), b"\x05\x39")
assert_eq(@fixed.decode(b"\x05\x39"[:]), Some(1337))

// One number, in each protocol's own spelling.
assert_eq(@quic.encode(1337UL), b"\x45\x39")
assert_eq(@prefix.encode(1337, prefix=5), b"\x1f\x9a\x0a")
assert_eq(@leb128.encode(1337UL), b"\xb9\x0a")
assert_eq(@lenenc.encode(1337UL), b"\xfc\x39\x05")

// Signed values have two spellings, and they are not the same octets: protobuf folds the
// sign onto an unsigned value, DWARF and WebAssembly keep it in the last group.
assert_eq(@leb128.encode(@leb128.zigzag(-2L)), b"\x03")
assert_eq(@leb128.encode_signed(-2L), b"\x7e")

// Zero-copy mutable slice writing, bounded cursor reading, and segmented streaming source.
let s = @slice.MutByteSlice::alloc(4)
let w = @slice.SliceWriter::of(s)
w.write_u16(0x1234)
w.write_u16(0xabcd, order=Little)
let cur = @slice.Cursor::of(w.written().to_bytes()[:])
assert_eq(cur.read_u16(), 0x1234)
assert_eq(cur.read_u16(order=Little), 0xabcd)
```

## Packages

| | Encoding | Written by |
|:--|:--|:--|
| `fixed` | Byte order for `u8`…`u64`, `i8`…`i64`, `f32`, `f64`, the 24-bit length protocols use, a width carried in a variable, and the fewest octets a value fits | Everything |
| `quic` | Two bits name the width, sixty-two carry the value — [RFC 9000 §16](https://www.rfc-editor.org/rfc/rfc9000#section-16) | QUIC, HTTP/3 |
| `prefix` | A value in the low N bits, continuing when it does not fit — [RFC 7541 §5.1](https://www.rfc-editor.org/rfc/rfc7541#section-5.1) | HPACK, QPACK |
| `leb128` | Seven bits an octet, least significant first; zigzag for protobuf's signed values, and the signed form DWARF and WebAssembly write | protobuf, DWARF, WebAssembly |
| `lenenc` | One octet below 251, otherwise a marker and two, three or eight little-endian octets | MySQL, MariaDB |
| `slice` | Zero-copy mutable byte slices, 128/256-bit multi-word integers, bounded binary cursors/writers, and 64-bit segmented byte sources | Binary parsers, streaming demuxers |
| `pod` | Validated `PodLayout`, zero-copy `PodView` / `PodMutView` over byte buffers, and `Pod` records such as `Vec3F32` | Vertex buffers, binary tables, IPC |

Each encoding package is separate, so wanting protobuf's varint does not mean linking QUIC's; `slice` builds on `fixed`.

## The same number, five ways

1337, as each package writes it:

| `fixed` | `quic` | `prefix(5)` | `leb128` | `lenenc` |
|:--|:--|:--|:--|:--|
| `05 39` | `45 39` | `1f 9a 0a` | `b9 0a` | `fc 39 05` |

Two octets, two, three, two, three — and each one is the length some wire already
expects. `quic` spends two bits on the width; `prefix` spends five on being a value that
shares an octet with flags; `leb128` spends one bit per octet on saying "another
follows"; `lenenc` spends a whole octet on a marker; `fixed` spends nothing and pays for
it with width.

## Reading is half of it

- **Nothing read past the end.** Every fixed reader checks the width it needs and answers
  `None` when the view is short. The variable-length readers raise a `Refused` that names
  the fault: `Truncated`, or past the ceiling the encoding allows.
- **A width without writing it.** Every package has `size()`: how many octets a value
  takes, without producing them. A length field has to be measured before the payload it
  describes is written.
- **Signed values stay short.** `leb128.zigzag` folds a negative onto an unsigned value,
  so `-1` costs one octet rather than ten. `leb128.encode_signed` is the other spelling:
  the sign in the last group, which is what DWARF and WebAssembly write.
- **A value with no width agreed.** `fixed.encode` writes the fewest octets that hold a
  number and `fixed.decode` reads a run as one — the pair for a length the format does not
  put a width in front of.

## Typed POD views

`moonvar/pod` validates element stride and alignment with `PodLayout`, casts raw
buffers into `PodView` or `PodMutView`, and reads or writes `Pod` records such
as `Vec3F32` without extra allocations.

```moonbit
test "pod view and mut view" {
  let buf = FixedArray::make(24, b'\x00')
  let mut_slice = @slice.MutByteSlice::of(buf)
  let v0 : @pod.Vec3F32 = { x: 1.5, y: -2.0, z: 3.25 }
  let v1 : @pod.Vec3F32 = { x: 4.0, y: 5.5, z: -6.5 }
  (v0 as &@pod.Pod).encode_le(mut_slice, 0)
  (v1 as &@pod.Pod).encode_le(mut_slice, 1)

  let mut_view = @pod.PodMutView::cast(mut_slice, 12, align=4)
  mut_view.set_f32_le(1, 7.5, field_off=8)
  let view = mut_view.as_view()
  assert_eq(view.length(), 2)
  assert_eq(@pod.Vec3F32::decode_le(view, 0), v0)
  assert_eq(@pod.Vec3F32::decode_le(view, 1), { x: 4.0, y: 5.5, z: 7.5 })
}
```

## Install

```bash
moon add moonbitstack/moonvar
```

Then import the package whose wire you speak:

```moonbit
import {
  "moonbitstack/moonvar/quic",
}
```

## Examples

| | |
|:--|:--|
| [`src/examples/tour`](src/examples/tour/main.mbt) | The whole surface in one run: every encoding, both directions, and the octet count each costs |
| [`src/examples/frame`](src/examples/frame/main.mbt) | A length-prefixed frame — a varint length, then a payload — with the truncated case refused rather than half-read |
| [`src/examples/pod`](src/examples/pod/main.mbt) | Validated `PodLayout`, `PodMutView` / `PodView` casting, and `Vec3F32` encode/decode over a byte buffer |

```bash
moon run src/examples/tour
moon run src/examples/frame
moon run src/examples/pod
```

## Conformance

`scripts/verify_formal.py` proves 6 Z3 SMT invariants (`MutByteSlice` bounds safety and forward/backward `memmove` non-aliasing, `Words128` BE/LE bijections, `SegmentedSource` interval uniqueness), and `scripts/gen_vectors.py check` verifies IEEE-754/endian reference vectors in the `conformance` CI job.

## Licence

Apache-2.0. See [LICENSE](LICENSE).
