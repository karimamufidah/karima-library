const SPINE_COLORS = [
  { bg: "#2F4858", text: "#F3EDE3" },
  { bg: "#8C3B2E", text: "#F7E9DC" },
  { bg: "#C9A227", text: "#2A2210" },
  { bg: "#5B6E4F", text: "#F1F0E6" },
  { bg: "#3D3A63", text: "#ECE9FA" },
  { bg: "#B5654A", text: "#FFF3EA" },
  { bg: "#E3D5BF", text: "#3B3226" },
  { bg: "#4E2F3F", text: "#F6E8EF" },
];

function spineLook(id) {
  return {
    color: SPINE_COLORS[id % SPINE_COLORS.length],
    width: 34 + ((id * 7) % 14), // 34–47px
    height: 160 + ((id * 13) % 34), // 160–193px
  };
}

function BookSpine({ book, onEdit }) {
  const { color, width, height } = spineLook(book.id);
  const label = book.author ? `${book.title} by ${book.author}` : book.title;
  const style = { width, height, background: color.bg, color: color.text };

  if (onEdit) {
    return (
      <button
        type="button"
        className="spine"
        style={style}
        onClick={onEdit}
        aria-label={`Edit ${label}`}
        title={label}
      >
        <span className="spine-title">{book.title}</span>
      </button>
    );
  }

  return (
    <div className="spine" style={style} title={label}>
      <span className="spine-title">{book.title}</span>
    </div>
  );
}

export default BookSpine;
