import BookSpine from "./BookSpine";

function Shelf({ name, books, onEditBook }) {
  const countLabel = `${books.length} ${books.length === 1 ? "book" : "books"}`;

  return (
    <section className="shelf" aria-label={`${name}, ${countLabel}`}>
      <div className="shelf-header">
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

      <div className="shelf-ledge" aria-hidden="true" />
    </section>
  );
}

export default Shelf;
