import { useEffect, useState } from "react";
import BookCard from "./components/BookCard";
import LoginForm from "./components/LoginForm";
import AddBookForm from "./components/AddBookForm";
import { getBooks } from "./services/books";
import { getSession, onAuthChange, signOut } from "./services/auth";
import "./App.css";

function App() {
  const [books, setBooks] = useState([]);
  const [search, setSearch] = useState("");
  const [session, setSession] = useState(null);
  const [showLogin, setShowLogin] = useState(false);
  const [showAddForm, setShowAddForm] = useState(false);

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
      (book.author ?? "").toLowerCase().includes(query)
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
            />
          ))
        )}
      </div>
    </div>
  );
}

export default App;