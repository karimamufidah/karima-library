import { useEffect, useState } from "react";
import Shelf from "./components/Shelf";
import LoginForm from "./components/LoginForm";
import AddBookForm from "./components/AddBookForm";
import EditBookForm from "./components/EditBookForm";
import { getBooks } from "./services/books";
import { getSession, onAuthChange, signOut } from "./services/auth";
import "./App.css";
import BookCard from "./components/BookCard";

const SHELVES = [
  { code: "currently_reading", name: "Currently Reading" },
  { code: "read", name: "Read" },
  { code: "to_read", name: "To Be Read" },
  { code: "dnf", name: "Did Not Finish" },
  { code: null, name: "No Status Yet" },
];

function App() {
  const [books, setBooks] = useState([]);
  const [search, setSearch] = useState("");
  const [session, setSession] = useState(null);
  const [showLogin, setShowLogin] = useState(false);
  const [showAddForm, setShowAddForm] = useState(false);
  const [editingBook, setEditingBook] = useState(null);
  const [view, setView] = useState("shelf");

  function loadBooks() {
    getBooks()
      .then(setBooks)
      .catch((error) => console.error(error));
  }

  useEffect(() => {
    loadBooks();
  }, []);

  useEffect(() => {
    getSession().then(setSession);
    return onAuthChange(setSession);
  }, []);

  const query = search.toLowerCase();
  const filteredBooks = books.filter(
    (book) =>
      (book.title ?? "").toLowerCase().includes(query) ||
      (book.author ?? "").toLowerCase().includes(query),
  );

  const shelves = SHELVES.map((shelf) => ({
    ...shelf,
    books: filteredBooks.filter(
      (book) => (book.statusCode ?? null) === shelf.code,
    ),
  })).filter((shelf) => shelf.books.length > 0);

  const showCatalog = session && view === "catalog";

  return (
    <div>
      <header className="top-bar">
        {session ? (
          <>
            <span className="top-bar-user">{session.user.email}</span>
            {!showAddForm && (
              <button type="button" onClick={() => setShowAddForm(true)}>
                + Add book
              </button>
            )}
            <button type="button" onClick={signOut}>
              Log out
            </button>
          </>
        ) : (
          !showLogin && (
            <button type="button" onClick={() => setShowLogin(true)}>
              Log in
            </button>
          )
        )}
      </header>

      <div className="page-intro">
        <h1>Karima Library</h1>
        <p>{books.length} books on the shelves</p>
      </div>

      {showLogin && <LoginForm onClose={() => setShowLogin(false)} />}

      {session && showAddForm && (
        <AddBookForm
          onSaved={() => {
            setShowAddForm(false);
            loadBooks();
          }}
          onCancel={() => setShowAddForm(false)}
        />
      )}

      <input
        type="search"
        className="search-input"
        placeholder="Search title or author..."
        aria-label="Search books"
        value={search}
        onChange={(e) => setSearch(e.target.value)}
      />

      {session && (
        <div className="view-controls">
          <div className="view-toggle" role="group" aria-label="Choose view">
            <button
              type="button"
              aria-pressed={view === "shelf"}
              onClick={() => setView("shelf")}
            >
              Shelf
            </button>
            <button
              type="button"
              aria-pressed={view === "catalog"}
              onClick={() => setView("catalog")}
            >
              Catalog
            </button>
          </div>
        </div>
      )}

      {showCatalog ? (
        <div className="book-list">
          {filteredBooks.length === 0 ? (
            <p className="empty-state">No books found.</p>
          ) : (
            filteredBooks.map((book) => (
              <BookCard
                key={book.id}
                title={book.title}
                author={book.author}
                rating={book.rating}
                cover={book.cover}
                status={book.status}
                onEdit={() => setEditingBook(book)}
              />
            ))
          )}
        </div>
      ) : (
        <div className="bookshelf">
          {shelves.length === 0 ? (
            <p className="empty-state">No books found.</p>
          ) : (
            shelves.map((shelf) => (
              <Shelf
                key={shelf.name}
                name={shelf.name}
                books={shelf.books}
                onEditBook={session ? setEditingBook : undefined}
              />
            ))
          )}
        </div>
      )}

      {session && editingBook && (
        <div className="modal-backdrop">
          <div
            className="modal"
            role="dialog"
            aria-modal="true"
            aria-label={`Edit ${editingBook.title}`}
          >
            <EditBookForm
              book={editingBook}
              onDone={() => {
                setEditingBook(null);
                loadBooks();
              }}
              onCancel={() => setEditingBook(null)}
            />
          </div>
        </div>
      )}
    </div>
  );
}

export default App;
