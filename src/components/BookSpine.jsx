// Each book gets a stable look based on its id, so it never changes between visits
const SPINE_LOOKS = [
  {
    bg: "#E8553B",
    fg: "#FFF4EC",
    font: "'Bebas Neue', sans-serif",
    size: 22,
    spacing: "0.04em",
  },
  { bg: "#1F3A6B", fg: "#F4F1EA", font: "'Instrument Serif', serif", size: 17 },
  {
    bg: "#F2A7C6",
    fg: "#4A1630",
    font: "Inter, sans-serif",
    size: 11,
    spacing: "0.06em",
    weight: 800,
    upper: true,
  },
  {
    bg: "#F4B533",
    fg: "#2B2108",
    font: "'IBM Plex Mono', monospace",
    size: 11,
  },
  {
    bg: "#2B2B2B",
    fg: "#F4F1EA",
    font: "'Instrument Serif', serif",
    size: 18,
    italic: true,
  },
  {
    bg: "#D9D3C7",
    fg: "#1F1D1A",
    font: "'Bebas Neue', sans-serif",
    size: 26,
    spacing: "0.02em",
  },
  {
    bg: "#3E6B48",
    fg: "#EEF3E6",
    font: "Inter, sans-serif",
    size: 11,
    spacing: "0.1em",
    weight: 700,
    upper: true,
  },
  { bg: "#C8372D", fg: "#FFF0EC", font: "'Instrument Serif', serif", size: 16 },
  {
    bg: "#6B4E9B",
    fg: "#F2ECFA",
    font: "'IBM Plex Mono', monospace",
    size: 10,
    spacing: "0.04em",
  },
  {
    bg: "#EFE7D6",
    fg: "#3A2F1E",
    font: "Inter, sans-serif",
    size: 12,
    weight: 500,
  },
];

function spineLook(book) {
  const look = SPINE_LOOKS[book.id % SPINE_LOOKS.length];
  // Thicker books get thicker spines; books without a page count get a default width
  const width = book.pageCount
    ? Math.min(64, Math.max(22, Math.round(18 + book.pageCount / 18)))
    : 34;
  const height = 170 + ((book.id * 13) % 60); // 170–229px
  const tilted = book.id % 11 === 0; // roughly one in eleven books leans

  return { look, width, height, tilted };
}

function BookSpine({ book, onEdit }) {
  const { look, width, height, tilted } = spineLook(book);
  const label = book.author ? `${book.title} by ${book.author}` : book.title;

  const style = {
    width,
    height,
    background: look.bg,
    color: look.fg,
  };

  const titleStyle = {
    fontFamily: look.font,
    fontSize: look.size,
    letterSpacing: look.spacing ?? "0",
    fontWeight: look.weight ?? 400,
    fontStyle: look.italic ? "italic" : "normal",
    textTransform: look.upper ? "uppercase" : "none",
    maxHeight: height - 20,
  };

  const className = tilted ? "spine spine-tilted" : "spine";
  const content = (
    <span className="spine-title" style={titleStyle}>
      {book.title}
    </span>
  );

  if (onEdit) {
    return (
      <button
        type="button"
        className={className}
        style={style}
        onClick={onEdit}
        aria-label={`Edit ${label}`}
        title={label}
      >
        {content}
      </button>
    );
  }

  return (
    <div className={className} style={style} title={label}>
      {content}
    </div>
  );
}

export default BookSpine;
