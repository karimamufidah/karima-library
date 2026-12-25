import { useEffect, useState } from "react";
import {
  deleteProgress,
  finishBook,
  getProgress,
  logProgress,
} from "../services/progress";

// Owner-only section in the book detail panel for logging pages
function ReadingProgress({ book, onChange }) {
  const [entries, setEntries] = useState([]);
  const [page, setPage] = useState("");
  const [saving, setSaving] = useState(false);
  const [finished, setFinished] = useState(false);
  const [error, setError] = useState(null);

  async function loadEntries() {
    try {
      setEntries(await getProgress(book.id));
    } catch (err) {
      console.error(err);
      setError("Couldn't load your progress.");
    }
  }

  // Load the history whenever a different book is opened
  useEffect(() => {
    loadEntries();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [book.id]);

  const currentPage = entries[0]?.page ?? null;
  const totalPages = book.pageCount;
  const percent =
    currentPage && totalPages
      ? Math.min(100, Math.round((currentPage / totalPages) * 100))
      : null;
  const reachedEnd = Boolean(
    currentPage && totalPages && currentPage >= totalPages,
  );

  async function handleLog(event) {
    event.preventDefault();

    const pageNumber = Number(page);
    if (!Number.isInteger(pageNumber) || pageNumber < 1) {
      setError("Enter a page number above 0.");
      return;
    }

    setError(null);
    setSaving(true);
    try {
      await logProgress(book.id, pageNumber);
      setPage("");
      await loadEntries();
      onChange?.();
    } catch (err) {
      console.error(err);
      setError("Couldn't save the page. Please try again.");
    } finally {
      setSaving(false);
    }
  }

  async function handleFinish() {
    setError(null);
    setSaving(true);
    try {
      await finishBook(book.id);
      setFinished(true);
      onChange?.();
    } catch (err) {
      console.error(err);
      setError("Couldn't mark the book as finished. Please try again.");
    } finally {
      setSaving(false);
    }
  }

  async function handleDelete(entryId) {
    setError(null);
    try {
      await deleteProgress(entryId);
      await loadEntries();
      onChange?.();
    } catch (err) {
      console.error(err);
      setError("Couldn't remove that entry. Please try again.");
    }
  }

  return (
    <section className="reading-progress" aria-label="Reading progress">
      <h3>Reading progress</h3>

      <p className="progress-summary">
        {currentPage
          ? `Page ${currentPage}${totalPages ? ` of ${totalPages} · ${percent}%` : ""}`
          : "No pages logged yet."}
      </p>

      {percent !== null && (
        <div
          className="progress-bar"
          role="progressbar"
          aria-valuemin={0}
          aria-valuemax={100}
          aria-valuenow={percent}
        >
          <div className="progress-bar-fill" style={{ width: `${percent}%` }} />
        </div>
      )}

      {finished ? (
        <p className="progress-done">Marked as finished. Nice one!</p>
      ) : (
        <>
          {reachedEnd && (
            <div className="progress-finish">
              <p>You've reached the last page. Mark this book as finished?</p>
              <button type="button" onClick={handleFinish} disabled={saving}>
                Mark as finished
              </button>
            </div>
          )}

          <form className="progress-form" onSubmit={handleLog}>
            <label>
              Page I'm on
              <input
                type="number"
                inputMode="numeric"
                min="1"
                value={page}
                onChange={(event) => setPage(event.target.value)}
                placeholder={currentPage ? String(currentPage + 1) : "1"}
              />
            </label>
            <button type="submit" disabled={saving || page === ""}>
              {saving ? "Saving..." : "Log page"}
            </button>
          </form>
        </>
      )}

      {error && (
        <p className="form-error" role="alert">
          {error}
        </p>
      )}

      {entries.length > 0 && (
        <details className="progress-history">
          <summary>History ({entries.length})</summary>
          <ul>
            {entries.map((entry) => (
              <li key={entry.id}>
                <span>
                  {new Date(entry.logged_at).toLocaleDateString("en-GB", {
                    day: "numeric",
                    month: "short",
                    year: "numeric",
                  })}{" "}
                  · page {entry.page}
                </span>
                <button
                  type="button"
                  className="progress-remove"
                  onClick={() => handleDelete(entry.id)}
                  aria-label={`Remove page ${entry.page} entry`}
                >
                  Remove
                </button>
              </li>
            ))}
          </ul>
        </details>
      )}
    </section>
  );
}

export default ReadingProgress;
