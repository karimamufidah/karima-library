import { useEffect, useRef, useState } from "react";
import { LANGUAGE_LABELS } from "../constants";
import ReadingProgress from "./ReadingProgress"; // NEW

const SYNOPSIS_PREVIEW_LENGTH = 280;

function formatDate(value) {
  if (!value) return null;
  return new Date(value).toLocaleDateString("en-GB", {
    day: "numeric",
    month: "short",
    year: "numeric",
  });
}

// NEW: isOwner and onProgressChange props
function BookDetail({ book, onClose, onEdit, isOwner, onProgressChange }) {
  const closeButtonRef = useRef(null);
  const onCloseRef = useRef(onClose);
  const [showFullSynopsis, setShowFullSynopsis] = useState(false);
  const [coverFailed, setCoverFailed] = useState(false);

  onCloseRef.current = onClose;

  // On open: focus the close button, stop the page behind from scrolling, close on Esc
  useEffect(() => {
    closeButtonRef.current?.focus();

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";

    function handleKeyDown(event) {
      if (event.key === "Escape") onCloseRef.current();
    }
    window.addEventListener("keydown", handleKeyDown);

    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", handleKeyDown);
    };
  }, []);

  const facts = [
    book.rating > 0 && `★ ${Number(book.rating)}`,
    book.pageCount && `${book.pageCount} pages`,
    LANGUAGE_LABELS[book.language],
    book.readAt && `Read ${formatDate(book.readAt)}`,
  ].filter(Boolean);

  const reviewMeta = [
    book.rating > 0 && `★ ${Number(book.rating)}`,
    book.readAt && `Read on ${formatDate(book.readAt)}`,
  ]
    .filter(Boolean)
    .join(" · ");

  const synopsisIsLong = (book.blurb?.length ?? 0) > SYNOPSIS_PREVIEW_LENGTH;

  // NEW: progress logging is for the owner, on books currently being read
  const showProgress = isOwner && book.statusCode === "currently_reading";

  return (
    <div className="detail-backdrop" onClick={onClose}>
      <section
        className="detail-sheet"
        role="dialog"
        aria-modal="true"
        aria-labelledby="book-detail-title"
        onClick={(event) => event.stopPropagation()}
      >
        <div className="detail-top">
          <span className="detail-status">{book.status ?? ""}</span>
          <button
            ref={closeButtonRef}
            type="button"
            className="detail-close"
            aria-label="Close"
            onClick={onClose}
          >
            ×
          </button>
        </div>

        <div className="detail-heading">
          <div className="detail-cover">
            {book.cover && !coverFailed ? (
              <img
                src={book.cover}
                alt=""
                onError={() => setCoverFailed(true)}
              />
            ) : (
              <span className="detail-cover-placeholder">{book.title}</span>
            )}
          </div>
          <div>
            <h2 id="book-detail-title">{book.title}</h2>
            {book.author && <p className="detail-author">{book.author}</p>}
          </div>
        </div>

        {facts.length > 0 && (
          <ul className="detail-facts">
            {facts.map((fact) => (
              <li key={fact}>{fact}</li>
            ))}
          </ul>
        )}

        {/* NEW: reading progress, above the synopsis so it is quick to reach */}
        {showProgress && (
          <ReadingProgress book={book} onChange={onProgressChange} />
        )}

        <div className="detail-section">
          <h3>Synopsis</h3>
          {book.blurb ? (
            <>
              <p
                className={
                  showFullSynopsis || !synopsisIsLong
                    ? "detail-synopsis"
                    : "detail-synopsis detail-synopsis-clamped"
                }
              >
                {book.blurb}
              </p>
              {synopsisIsLong && (
                <button
                  type="button"
                  className="detail-more"
                  onClick={() => setShowFullSynopsis((shown) => !shown)}
                >
                  {showFullSynopsis ? "Show less" : "Read more"}
                </button>
              )}
              {book.blurbSource && (
                <p className="detail-note">Source: {book.blurbSource}</p>
              )}
            </>
          ) : (
            <p className="detail-note">No synopsis yet.</p>
          )}
        </div>

        {book.review && (
          <div className="detail-review">
            <h3>My review</h3>
            <blockquote>{book.review}</blockquote>
            {reviewMeta && <p className="detail-note">{reviewMeta}</p>}
          </div>
        )}

        <div className="detail-actions">
          {book.goodreadsLink && (
            <a
              href={book.goodreadsLink}
              target="_blank"
              rel="noopener noreferrer"
            >
              View on Goodreads ↗
            </a>
          )}
          {onEdit && (
            <button type="button" onClick={onEdit}>
              Edit book
            </button>
          )}
        </div>
      </section>
    </div>
  );
}

export default BookDetail;
