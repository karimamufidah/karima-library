import { useState } from "react";
import { LOCATION_LABELS } from "../constants";

function BookCard({
  title,
  author,
  rating,
  cover,
  status,
  locations,
  tags,
  isBorrowed,
  onEdit,
}) {
  const [imageFailed, setImageFailed] = useState(false);
  const showCover = cover && !imageFailed;

  return (
    <article className="book-card">
      {showCover ? (
        <img
          className="book-cover"
          src={cover}
          alt={`Cover of ${title}`}
          onError={() => setImageFailed(true)}
        />
      ) : (
        <div className="book-cover-placeholder" aria-hidden="true">
          {title}
        </div>
      )}

      <h2>{title}</h2>

      {author && <p className="book-author">{author}</p>}

      {status && <p className="book-status">{status}</p>}

      {locations?.length > 0 && (
        <p className="book-locations">
          {locations.map((code) => LOCATION_LABELS[code] ?? code).join(" · ")}
        </p>
      )}

      {(isBorrowed || tags?.length > 0) && (
        <ul className="book-badges" aria-label="Labels">
          {isBorrowed && <li className="book-badge">Borrowed</li>}
          {tags?.map((tag) => (
            <li key={tag} className="book-badge">
              {tag}
            </li>
          ))}
        </ul>
      )}

      {rating > 0 && (
        <p className="book-rating" aria-label={`${rating} out of 5 stars`}>
          ★ {Number(rating)}
        </p>
      )}

      {onEdit && (
        <button
          type="button"
          className="card-edit"
          onClick={onEdit}
          aria-label={`Edit ${title}`}
        >
          Edit
        </button>
      )}
    </article>
  );
}

export default BookCard;
