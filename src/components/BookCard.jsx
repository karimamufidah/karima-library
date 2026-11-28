function BookCard({ title, author, rating, cover }) {
  return (
    <div className="book-card">
      <img src={cover} alt={title} />
      <h2>{title}</h2>
      <p>{author}</p>
      <p>⭐ {rating}</p>
    </div>
  );
}

export default BookCard;
