import React from "react";

// Flat product illustrations. `c` is the main colour, white is used for details.
const W = "#ffffff";

const SHAPES = {
  headphones: (c) => (
    <>
      <path d="M14 38v-6a18 18 0 0 1 36 0v6" fill="none" stroke={c} strokeWidth="5" strokeLinecap="round" />
      <rect x="9" y="34" width="11" height="18" rx="5" fill={c} />
      <rect x="44" y="34" width="11" height="18" rx="5" fill={c} />
    </>
  ),
  earbuds: (c) => (
    <>
      <circle cx="21" cy="27" r="9" fill={c} />
      <rect x="17" y="30" width="7" height="22" rx="3.5" fill={c} />
      <circle cx="43" cy="27" r="9" fill={c} />
      <rect x="40" y="30" width="7" height="22" rx="3.5" fill={c} />
      <circle cx="21" cy="27" r="3" fill={W} />
      <circle cx="43" cy="27" r="3" fill={W} />
    </>
  ),
  speaker: (c) => (
    <>
      <rect x="18" y="8" width="28" height="48" rx="7" fill={c} />
      <circle cx="32" cy="19" r="3.5" fill={W} />
      <circle cx="32" cy="38" r="9" fill="none" stroke={W} strokeWidth="5" />
    </>
  ),
  soundbar: (c) => (
    <>
      <rect x="4" y="24" width="56" height="16" rx="8" fill={c} />
      {[14, 22, 30, 38, 46].map((x) => (
        <circle key={x} cx={x + 2} cy="32" r="2.5" fill={W} />
      ))}
    </>
  ),
  mic: (c) => (
    <>
      <rect x="22" y="6" width="20" height="32" rx="10" fill={c} />
      <path d="M15 30a17 17 0 0 0 34 0" fill="none" stroke={c} strokeWidth="5" strokeLinecap="round" />
      <rect x="29.5" y="46" width="5" height="9" fill={c} />
      <rect x="20" y="54" width="24" height="5" rx="2.5" fill={c} />
      <rect x="27" y="14" width="10" height="3" rx="1.5" fill={W} />
      <rect x="27" y="21" width="10" height="3" rx="1.5" fill={W} />
    </>
  ),
  watch: (c) => (
    <>
      <rect x="23" y="4" width="18" height="14" rx="3" fill={c} />
      <rect x="23" y="46" width="18" height="14" rx="3" fill={c} />
      <rect x="15" y="15" width="34" height="34" rx="10" fill={c} />
      <path d="M32 24v9l5 5" fill="none" stroke={W} strokeWidth="4" strokeLinecap="round" strokeLinejoin="round" />
    </>
  ),
  band: (c) => (
    <>
      <rect x="25" y="4" width="14" height="56" rx="7" fill={c} />
      <rect x="21" y="20" width="22" height="24" rx="8" fill={c} />
      <rect x="26" y="25" width="12" height="14" rx="4" fill={W} opacity="0.9" />
      <path d="M28 32h3l2-4 2 8 1-4h1" fill="none" stroke={c} strokeWidth="1.8" strokeLinejoin="round" />
    </>
  ),
  ring: (c) => (
    <>
      <circle cx="32" cy="36" r="17" fill="none" stroke={c} strokeWidth="8" />
      <rect x="25" y="12" width="14" height="10" rx="4" fill={c} />
      <circle cx="32" cy="17" r="2.5" fill={W} />
    </>
  ),
  dock: (c) => (
    <>
      <path d="M10 52h44l-6-14H16z" fill={c} />
      <rect x="22" y="10" width="20" height="26" rx="7" fill={c} />
      <path d="M32 17v7l4 3" fill="none" stroke={W} strokeWidth="3.5" strokeLinecap="round" />
    </>
  ),
  keyboard: (c) => (
    <>
      <rect x="4" y="18" width="56" height="30" rx="6" fill={c} />
      {[0, 1, 2, 3, 4, 5].map((i) => (
        <rect key={i} x={11 + i * 7.6} y="24" width="4.6" height="4.6" rx="1.2" fill={W} />
      ))}
      <rect x="18" y="37" width="28" height="4.6" rx="2.3" fill={W} />
    </>
  ),
  keypad: (c) => (
    <>
      <rect x="14" y="6" width="36" height="52" rx="7" fill={c} />
      {[0, 1, 2].flatMap((col) =>
        [0, 1, 2, 3].map((row) => (
          <rect key={`${col}-${row}`} x={20 + col * 9} y={13 + row * 10} width="6" height="6" rx="1.5" fill={W} />
        ))
      )}
    </>
  ),
  mouse: (c) => (
    <>
      <rect x="17" y="6" width="30" height="52" rx="15" fill={c} />
      <path d="M17 26h30" stroke={W} strokeWidth="3" />
      <rect x="30" y="11" width="4" height="11" rx="2" fill={W} />
    </>
  ),
  hub: (c) => (
    <>
      <rect x="6" y="22" width="44" height="20" rx="6" fill={c} />
      <rect x="49" y="27" width="10" height="10" rx="2" fill={c} />
      {[0, 1, 2].map((i) => (
        <rect key={i} x={13 + i * 10} y="28.5" width="6" height="7" rx="1.5" fill={W} />
      ))}
    </>
  ),
  webcam: (c) => (
    <>
      <circle cx="32" cy="27" r="19" fill={c} />
      <circle cx="32" cy="27" r="9" fill={W} />
      <circle cx="32" cy="27" r="4.5" fill={c} />
      <path d="M22 50h20l3 8H19z" fill={c} />
    </>
  ),
  stand: (c) => (
    <>
      <path d="M8 22l40-10 3 5-40 10z" fill={c} />
      <path d="M44 16l6 34" stroke={c} strokeWidth="5" strokeLinecap="round" />
      <path d="M18 26l8 24" stroke={c} strokeWidth="5" strokeLinecap="round" />
      <rect x="10" y="50" width="48" height="5" rx="2.5" fill={c} />
    </>
  ),
  ssd: (c) => (
    <>
      <rect x="12" y="8" width="40" height="48" rx="8" fill={c} />
      <rect x="20" y="44" width="24" height="5" rx="2.5" fill={W} />
      <circle cx="44" cy="16" r="3" fill={W} />
    </>
  ),
  powerbank: (c) => (
    <>
      <rect x="16" y="6" width="32" height="52" rx="7" fill={c} />
      <path d="M34 18l-8 14h7l-3 14 9-16h-7z" fill={W} />
    </>
  ),
  pad: (c) => (
    <>
      <circle cx="32" cy="34" r="22" fill={c} />
      <path d="M24 30a11 11 0 0 1 16 0M27 35a6 6 0 0 1 10 0" fill="none" stroke={W} strokeWidth="3.5" strokeLinecap="round" />
      <circle cx="32" cy="40" r="2.5" fill={W} />
    </>
  ),
  charger: (c) => (
    <>
      <rect x="20" y="4" width="5" height="12" rx="2" fill={c} />
      <rect x="39" y="4" width="5" height="12" rx="2" fill={c} />
      <rect x="12" y="14" width="40" height="44" rx="9" fill={c} />
      {[0, 1, 2].map((i) => (
        <rect key={i} x="26" y={24 + i * 9} width="12" height="5" rx="1.5" fill={W} />
      ))}
    </>
  ),
  mat: (c) => (
    <>
      <rect x="4" y="16" width="56" height="34" rx="6" fill={c} />
      <rect x="9" y="21" width="46" height="24" rx="3" fill="none" stroke={W} strokeWidth="2" strokeDasharray="4 3" />
    </>
  ),
  box: (c) => (
    <>
      <path d="M32 6l22 11v28L32 58 10 45V17z" fill={c} />
      <path d="M10 17l22 11 22-11M32 28v30" fill="none" stroke={W} strokeWidth="3" />
    </>
  ),
};

const COLORS = { violet: "#5a3fd8", sun: "#1c1a4a", blue: "#2f55e4" };

export function ProductIcon({ name, tone = "blue", size = 64 }) {
  const draw = SHAPES[name] || SHAPES.box;
  return (
    <svg viewBox="0 0 64 64" width={size} height={size} aria-hidden="true" className="product-icon">
      {draw(COLORS[tone] || COLORS.blue)}
    </svg>
  );
}

export const Ui = {
  search: () => (
    <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">
      <circle cx="10.5" cy="10.5" r="6.5" fill="none" stroke="currentColor" strokeWidth="2.4" />
      <path d="M15.5 15.5L21 21" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" />
    </svg>
  ),
  cart: () => (
    <svg viewBox="0 0 32 32" width="34" height="34" aria-hidden="true">
      <path d="M2 5h4l3.5 15h15L28 10H8" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
      <circle cx="12" cy="26" r="2.2" fill="currentColor" />
      <circle cx="23" cy="26" r="2.2" fill="currentColor" />
    </svg>
  ),
  trash: () => (
    <svg viewBox="0 0 24 24" width="16" height="16" aria-hidden="true">
      <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13" fill="currentColor" stroke="currentColor" strokeWidth="2" strokeLinejoin="round" />
      <path d="M10 10v7M14 10v7" stroke="#fff" strokeWidth="1.6" />
    </svg>
  ),
  sparkle: () => (
    <svg viewBox="0 0 200 200" className="hero-star" aria-hidden="true">
      <defs>
        <radialGradient id="glow" cx="50%" cy="50%" r="50%">
          <stop offset="0%" stopColor="#ffcc29" stopOpacity="0.45" />
          <stop offset="100%" stopColor="#ffcc29" stopOpacity="0" />
        </radialGradient>
      </defs>
      <circle cx="100" cy="100" r="70" fill="url(#glow)" />
      <path d="M100 0C106 70 120 92 200 100C120 108 106 130 100 200C94 130 80 108 0 100C80 92 94 70 100 0Z" fill="#ffcb2b" />
    </svg>
  ),
};
