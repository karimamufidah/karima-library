import { useEffect, useState } from "react";
import BookCard from "./components/BookCard";
import "./App.css";
import { supabase } from "./supabase";

function App() {
  const [books, setBooks] = useState([]);
  const [search, setSearch] = useState("");

  useEffect(() => {
    getBooks();
  }, []);

  async function getBooks() {
    const { data, error } = await supabase.from("books").select("*");

    console.log("DATA:", data);
    console.log("ERROR:", error);

    if (error) {
      console.error(error);
      return;
    }

    setBooks(data);
  }
  const filteredBooks = books.filter((book) =>
    book.title.toLowerCase().includes(search.toLowerCase()),
  );
  return (
    <div>
      <h1>My Digital Library 📚</h1>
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
