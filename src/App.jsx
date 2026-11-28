import { useEffect, useState } from "react";
import BookCard from "./components/BookCard";
import LoginForm from "./components/LoginForm";
import AddBookForm from "./components/AddBookForm";
import { getBooks } from "./services/books";
import { getSession, onAuthChange, signOut } from "./services/auth";
import "./App.css";
import EditBookForm from "./components/EditBookForm";

function App() {
  const [books, setBooks] = useState([]);
  const [search, setSearch] = useState("");
  const [session, setSession] = useState(null);
  const [showLogin, setShowLogin] = useState(false);
  const [showAddForm, setShowAddForm] = useState(false);
  const [editingBook, setEditingBook] = useState(null);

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

      <h1>My Digital Library 📚</h1>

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
        type="text"
        placeholder="Search title or author..."
        value={search}
        onChange={(e) => setSearch(e.target.value)}
      />

      <div className="book-list">
        {filteredBooks.length === 0 ? (
          <p>No books found 📚</p>
        ) : (
          filteredBooks.map((book) => (
            <BookCard
              key={book.id}
              title={book.title}
              author={book.author}
              rating={book.rating}
              cover={book.cover}
              status={book.status}
              onEdit={session ? () => setEditingBook(book) : undefined}
            />
          ))
        )}
      </div>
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
