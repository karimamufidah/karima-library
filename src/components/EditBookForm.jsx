import { useState } from "react";
// NEW: updateSynopsis added here (one import line per file, no duplicates)
import { deleteBook, updateBook, updateSynopsis } from "../services/books";
import CopyList from "./CopyList";
import { NOT_ON_GOODREADS } from "../constants";
import { setNotOnGoodreads } from "../services/tags";

function EditBookForm({ book, onDone, onCancel }) {
  const [form, setForm] = useState({
    title: book.title ?? "",
    authors: book.authorList.join(", "),
    cover: book.cover ?? "",
    bookType: book.bookType ?? "fiction",
    language: book.language ?? "",
    status: book.statusCode ?? "to_read",
    notOnGoodreads: book.tags?.includes(NOT_ON_GOODREADS) ?? false,
    blurb: book.blurb ?? "", // NEW
    blurbSource: book.blurbSource ?? "", // NEW
  });
  const [error, setError] = useState(null);
  const [saving, setSaving] = useState(false);
  const [confirmingDelete, setConfirmingDelete] = useState(false);

  function update(field) {
    return (event) => {
      const { type, checked, value } = event.target;
      setForm((current) => ({
        ...current,
        [field]: type === "checkbox" ? checked : value,
      }));
    };
  }

  async function handleSubmit(event) {
    event.preventDefault();

    const authors = form.authors
      .split(",")
      .map((name) => name.trim())
      .filter(Boolean);

    if (!form.title.trim() || authors.length === 0) {
      setError("Title and at least one author are required.");
      return;
    }

    setError(null);
    setSaving(true);
    try {
      await updateBook(book.id, { ...form, authors });

      // NEW: only touch the synopsis if it actually changed
      if (
        form.blurb !== (book.blurb ?? "") ||
        form.blurbSource !== (book.blurbSource ?? "")
      ) {
        await updateSynopsis(book.id, form.blurb, form.blurbSource);
      }

      const wasNotOnGoodreads = book.tags?.includes(NOT_ON_GOODREADS) ?? false;
      if (form.notOnGoodreads !== wasNotOnGoodreads) {
        await setNotOnGoodreads(book.id, form.notOnGoodreads);
      }

      // Close the editor and reload the list once everything is saved
      onDone();
    } catch (err) {
      console.error(err);
      setError("Couldn't save changes. Please try again.");
    } finally {
      // Runs after success or failure, so the button never stays stuck
      setSaving(false);
    }
  }

  async function handleDelete() {
    setError(null);
    setSaving(true);
    try {
      await deleteBook(book.id);
      onDone();
    } catch (err) {
      console.error(err);
      setError("Couldn't delete the book. Please try again.");
      setSaving(false);
    }
  }

  const knownLanguages = ["", "id", "en", "ko"];

  return (
    <form className="book-form" onSubmit={handleSubmit}>
      <h2>Edit book</h2>

      <fieldset>
        <label>
          Title *
          <input value={form.title} onChange={update("title")} required />
        </label>

        <label>
          Author(s) *
          <input
            value={form.authors}
            onChange={update("authors")}
            placeholder="Separate multiple authors with commas"
            required
          />
        </label>

        <label>
          Cover image URL
          <input
            type="url"
            value={form.cover}
            onChange={update("cover")}
            placeholder="https://..."
          />
        </label>

        <label>
          Type
          <select value={form.bookType} onChange={update("bookType")}>
            <option value="fiction">Fiction</option>
            <option value="non_fiction">Non-fiction</option>
          </select>
        </label>

        <label>
          Language
          <select value={form.language} onChange={update("language")}>
            <option value="">Not set</option>
            <option value="id">Bahasa Indonesia</option>
            <option value="en">English</option>
            <option value="ko">Korean</option>
            {!knownLanguages.includes(form.language) && (
              <option value={form.language}>{form.language}</option>
            )}
          </select>
        </label>

        {/* NEW: synopsis fields */}
        <label>
          Synopsis
          <textarea rows={6} value={form.blurb} onChange={update("blurb")} />
        </label>

        <label>
          Synopsis source
          <input
            value={form.blurbSource}
            onChange={update("blurbSource")}
            placeholder="e.g. Goodreads, back cover"
          />
        </label>

        <label>
          Reading status
          <select value={form.status} onChange={update("status")}>
            <option value="to_read">To Be Read</option>
            <option value="currently_reading">Reading</option>
            <option value="read">Read</option>
            <option value="dnf">Did not finish</option>
          </select>
        </label>

        <label className="checkbox-label">
          <input
            type="checkbox"
            checked={form.notOnGoodreads}
            onChange={update("notOnGoodreads")}
          />
          Not listed on Goodreads
        </label>
      </fieldset>

      {error && (
        <p className="form-error" role="alert">
          {error}
        </p>
      )}

      <div className="form-actions">
        <button type="submit" disabled={saving}>
          {saving ? "Saving..." : "Save changes"}
        </button>
        <button type="button" onClick={onCancel} disabled={saving}>
          Cancel
        </button>
      </div>

      <CopyList bookId={book.id} />

      <div className="danger-zone">
        {confirmingDelete ? (
          <>
            <p>
              Delete “{book.title}” together with all its copies, reviews and
              reading status? This can’t be undone.
            </p>
            <div className="form-actions">
              <button
                type="button"
                className="button-danger"
                onClick={handleDelete}
                disabled={saving}
              >
                Yes, delete
              </button>
              <button
                type="button"
                onClick={() => setConfirmingDelete(false)}
                disabled={saving}
              >
                Keep it
              </button>
            </div>
          </>
        ) : (
          <button
            type="button"
            className="button-danger-outline"
            onClick={() => setConfirmingDelete(true)}
          >
            Delete book
          </button>
        )}
      </div>
    </form>
  );
}

export default EditBookForm;
