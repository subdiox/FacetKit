import Foundation

// Native 5-r.5 accumulates fractional digits in single precision. Rounding only
// once after parsing a decimal changes the trajectories of long chains.
func rigNumbers(_ data: Data) -> Data {
  var result = Data()
  result.reserveCapacity(data.count)
  var quoted = false
  var escaped = false
  var i = data.startIndex
  while i < data.endIndex {
    let b = data[i]
    if !quoted && (48...57).contains(b) {
      let start = i
      var value: Float = 0
      var place: Float = 0
      while i < data.endIndex {
        let c = data[i]
        if c == 46 && place == 0 {
          place = 0.1
        } else if (48...57).contains(c) {
          let digit = Float(c - 48)
          if place == 0 {
            value = fmaf(value, 10, digit)
          } else {
            value = fmaf(digit, place, value)
            place *= 0.1
          }
        } else {
          break
        }
        i += 1
      }
      if place == 0 || (i < data.endIndex && (data[i] == 69 || data[i] == 101)) {
        result.append(data[start..<i])
      } else {
        result.append(contentsOf: String(value).utf8)
      }
      continue
    }
    if escaped {
      escaped = false
    } else if b == 92 && quoted {
      escaped = true
    } else if b == 34 {
      quoted.toggle()
    }
    result.append(b)
    i += 1
  }
  return result
}
