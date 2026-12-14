// Presentation metadata for products. The API returns id, name, description, price and
// (for newer seed items) category; anything missing is inferred from the product name.

export const CATEGORIES = [
  { key: "Audio", slug: "audio", label: "Audio", tone: "violet" },
  { key: "Wearables", slug: "wearables", label: "Wearables", tone: "sun" },
  { key: "Computer accessories", slug: "computer-accessories", label: "Computer accessories", tone: "blue" },
];

const ICON_RULES = [
  [/earbud|earphone/i, "earbuds"],
  [/headphone/i, "headphones"],
  [/soundbar/i, "soundbar"],
  [/speaker/i, "speaker"],
  [/micro?phone|\bmic\b/i, "mic"],
  [/ring/i, "ring"],
  [/band/i, "band"],
  [/dock/i, "dock"],
  [/watch/i, "watch"],
  [/keypad/i, "keypad"],
  [/keyboard/i, "keyboard"],
  [/mouse/i, "mouse"],
  [/hub/i, "hub"],
  [/webcam|camera/i, "webcam"],
  [/stand/i, "stand"],
  [/ssd|drive/i, "ssd"],
  [/power ?bank/i, "powerbank"],
  [/wireless charger/i, "pad"],
  [/charger/i, "charger"],
  [/mat/i, "mat"],
];

const CATEGORY_BY_ICON = {
  headphones: "Audio",
  earbuds: "Audio",
  speaker: "Audio",
  soundbar: "Audio",
  mic: "Audio",
  watch: "Wearables",
  band: "Wearables",
  ring: "Wearables",
  dock: "Wearables",
};

export function iconFor(product) {
  const rule = ICON_RULES.find(([re]) => re.test(product.name || ""));
  return rule ? rule[1] : "box";
}

export function categoryOf(product) {
  if (CATEGORIES.some((c) => c.key === product.category)) return product.category;
  return CATEGORY_BY_ICON[iconFor(product)] || "Computer accessories";
}

export function toneOf(product) {
  return CATEGORIES.find((c) => c.key === categoryOf(product))?.tone || "blue";
}
