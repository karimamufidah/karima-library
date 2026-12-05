import BookSpine from "./BookSpine";

function Shelf({ number, name, books, onEditBook }) {
  const countLabel = `${books.length} ${books.length === 1 ? "book" : "books"}`;
  const shelfLabel = `Shelf ${String(number).padStart(2, "0")}`;

  return (
    <section className="shelf" aria-label={`${name}, ${countLabel}`}>
      <div className="shelf-header">
        <span className="shelf-label">{shelfLabel}</span>
        <h2>{name}</h2>
        <span className="shelf-count">{countLabel}</span>
      </div>

      <div className="shelf-books">
        {books.map((book) => (
          <BookSpine
            key={book.id}
            book={book}
            onEdit={onEditBook ? () => onEditBook(book) : undefined}
          />
        ))}
      </div>
    </section>
  );
}

export default Shelf;
