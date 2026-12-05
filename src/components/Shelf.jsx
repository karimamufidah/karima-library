import { useEffect, useRef, useState } from "react";
import BookSpine from "./BookSpine";

// How long the shelf must be still before we decide it has stopped scrolling
const SCROLL_END_DELAY = 150;
// Matches the width transition in App.css
const OPEN_ANIMATION_MS = 300;
// Wait a moment before opening a book on hover, so a passing cursor doesn't open every book
const HOVER_DELAY = 300;

function Shelf({ name, books, onOpenBook }) {
  const rowRef = useRef(null);
  const [activeId, setActiveId] = useState(null);
  const hoverTimer = useRef(null);
  // Hovering opens a book without moving the shelf under the cursor
  const skipCentering = useRef(false);
  const canHover = window.matchMedia(
    "(hover: hover) and (pointer: fine)",
  ).matches;

  function openOnHover(bookId) {
    clearTimeout(hoverTimer.current);
    hoverTimer.current = setTimeout(() => {
      skipCentering.current = true;
      setActiveId(bookId);
    }, HOVER_DELAY);
  }

  function cancelHover() {
    clearTimeout(hoverTimer.current);
  }
  const countLabel = `${books.length} ${books.length === 1 ? "book" : "books"}`;

  // When the shelf stops scrolling, open the book closest to its middle
  useEffect(() => {
    const row = rowRef.current;
    if (!row) return;
    let timer = null;

    function openCenterBook() {
      const rowBox = row.getBoundingClientRect();
      const center = rowBox.left + rowBox.width / 2;
      let closest = null;
      let closestDistance = Infinity;

      for (const slot of row.querySelectorAll("[data-book-id]")) {
        const box = slot.getBoundingClientRect();
        const distance = Math.abs(box.left + box.width / 2 - center);
        if (distance < closestDistance) {
          closestDistance = distance;
          closest = slot;
        }
      }

      if (closest) setActiveId(Number(closest.dataset.bookId));
    }

    function handleScroll() {
      clearTimeout(timer);
      timer = setTimeout(openCenterBook, SCROLL_END_DELAY);
    }

    openCenterBook();
    row.addEventListener("scroll", handleScroll, { passive: true });
    window.addEventListener("resize", handleScroll);

    return () => {
      clearTimeout(timer);
      row.removeEventListener("scroll", handleScroll);
      window.removeEventListener("resize", handleScroll);
    };
  }, [books]);

  // After the open book has widened, glide it to the middle of the shelf
  useEffect(() => {
    const row = rowRef.current;
    if (!row || activeId === null) return;

    if (skipCentering.current) {
      skipCentering.current = false;
      return;
    }

    const slot = row.querySelector(`[data-book-id="${activeId}"]`);
    if (!slot) return;

    const timer = setTimeout(() => {
      const target =
        slot.offsetLeft + slot.offsetWidth / 2 - row.clientWidth / 2;
      row.scrollTo({ left: target, behavior: "smooth" });
    }, OPEN_ANIMATION_MS);

    return () => clearTimeout(timer);
  }, [activeId]);

  return (
    <section className="shelf" aria-label={`${name}, ${countLabel}`}>
      <div className="shelf-header">
        <h2>{name}</h2>
        <span className="shelf-count">{countLabel}</span>
      </div>

      <div className="shelf-books" ref={rowRef}>
        {books.map((book) => (
          <BookSpine
            key={book.id}
            book={book}
            active={book.id === activeId}
            onSelect={() => setActiveId(book.id)}
            onOpen={onOpenBook ? () => onOpenBook(book) : undefined}
            onHover={canHover ? () => openOnHover(book.id) : undefined}
            onHoverEnd={canHover ? cancelHover : undefined}
          />
        ))}
      </div>
    </section>
  );
}

export default Shelf;
