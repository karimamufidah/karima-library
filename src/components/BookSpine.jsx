import { useState } from "react";
import ProgressBar from "./ProgressBar"; // NEW

const COVER_WIDTH = 130;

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

function BookSpine({ book, active, onSelect, onOpen, onHover, onHoverEnd }) {
  const [coverFailed, setCoverFailed] = useState(false);
  const { look, width, height, tilted } = spineLook(book);
  const label = book.author ? `${book.title} by ${book.author}` : book.title;

  const titleStyle = {
    fontFamily: look.font,
    fontSize: look.size,
    letterSpacing: look.spacing ?? "0",
    fontWeight: look.weight ?? 400,
    fontStyle: look.italic ? "italic" : "normal",
    textTransform: look.upper ? "uppercase" : "none",
    maxHeight: height - 20,
  };

  const coverContent =
    book.cover && !coverFailed ? (
      <img src={book.cover} alt="" onError={() => setCoverFailed(true)} />
    ) : (
      <span
        className="generated-cover"
        style={{ background: look.bg, color: look.fg }}
      >
        <span className="generated-cover-title">{book.title}</span>
        {book.author && (
          <span className="generated-cover-author">{book.author}</span>
        )}
      </span>
    );

  return (
    <div
      className={tilted && !active ? "book-slot book-slot-tilted" : "book-slot"}
      style={{ width: active ? COVER_WIDTH : width }}
      data-book-id={book.id}
    >
      {active ? (
        <>
          {onOpen ? (
            <button
              type="button"
              className="book-cover-face"
              onClick={onOpen}
              aria-label={`Open ${label}`}
            >
              {coverContent}
            </button>
          ) : (
            <div className="book-cover-face" role="img" aria-label={label}>
              {coverContent}
            </div>
          )}

          {/* NEW: thin progress bar under the open cover (owner-only data) */}
          {book.statusCode === "currently_reading" && (
            <ProgressBar
              currentPage={book.currentPage}
              totalPages={book.pageCount}
            />
          )}
        </>
      ) : (
        <button
          type="button"
          className="spine"
          style={{ width, height, background: look.bg, color: look.fg }}
          onClick={onSelect}
          onMouseEnter={onHover}
          onMouseLeave={onHoverEnd}
          aria-label={`Show ${label}`}
          title={label}
        >
          <span className="spine-title" style={titleStyle}>
            {book.title}
          </span>
        </button>
      )}
    </div>
  );
}

export default BookSpine;
