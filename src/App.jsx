import { useEffect, useState } from "react";
import BookCard from "./components/BookCard";
import LoginForm from "./components/LoginForm";
import { supabase } from "./supabase";
import { getSession, onAuthChange, signOut } from "./services/auth";
import "./App.css";

function App() {
  const [books, setBooks] = useState([]);
  const [search, setSearch] = useState("");
  const [session, setSession] = useState(null);
  const [showLogin, setShowLogin] = useState(false);

  useEffect(() => {
    getBooks();
  }, []);

  useEffect(() => {
    getSession().then(setSession);
    return onAuthChange(setSession);
  }, []);

  async function getBooks() {
    const { data, error } = await supabase.from("books").select("*");
    if (error) {
      console.error(error);
      return;
    }
    setBooks(data);
  }

  const filteredBooks = books.filter((book) =>
    (book.title ?? "").toLowerCase().includes(search.toLowerCase()),
  );

  return (
    <div>
      <header className="top-bar">
        {session ? (
          <>
            <span className="top-bar-user">{session.user.email}</span>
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

      <input
        type="text"
        placeholder="Search books..."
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
            />
          ))
        )}
      </div>
    </div>
  );
}

export default App;
