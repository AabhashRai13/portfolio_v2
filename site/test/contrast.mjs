function brightnessOf(colour) {
  const [red, green, blue] = colour
    .map((part) => part / 255)
    .map((part) => (part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055) ** 2.4));
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

/** Of two colours as [red, green, blue], up to 255 each. */
export function contrast(one, other) {
  const [darker, lighter] = [brightnessOf(one), brightnessOf(other)].sort((a, b) => a - b);
  return (lighter + 0.05) / (darker + 0.05);
}

export const partsOf = (hex) => [1, 3, 5].map((start) => parseInt(hex.slice(start, start + 2), 16));
