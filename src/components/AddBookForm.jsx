import { useState } from "react";
import { addBook } from "../services/books";

const EMPTY_FORM = {
  title: "",
  authors: "",
  cover: "",
  bookType: "fiction",
  language: "id",
  status: "to_read",
  location: "singapore",
  ownershipType: "self_owned",
  condition: "new",
  isGifted: false,
  price: "",
  currency: "sgd",
  buyDate: "",
  store: "",
};

function AddBookForm({ onSaved, onCancel }) {
  const [form, setForm] = useState(EMPTY_FORM);
  const [error, setError] = useState(null);
  const [saving, setSaving] = useState(false);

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
      await addBook({ ...form, authors });
      setForm(EMPTY_FORM);
      onSaved();
    } catch (err) {
      console.error(err);
      setError(
        "Couldn't save the book. Please check the fields and try again.",
      );
    } finally {
      setSaving(false);
    }
  }

  return (
    <form className="book-form" onSubmit={handleSubmit}>
      <h2>Add a book</h2>

      <fieldset>
        <legend>Book</legend>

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
            <option value="id">Bahasa Indonesia</option>
            <option value="en">English</option>
            <option value="ko">Korean</option>
          </select>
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
      </fieldset>

      <fieldset>
        <legend>My copy</legend>

        <label>
          Location
          <select value={form.location} onChange={update("location")}>
            <option value="singapore">Singapore</option>
            <option value="sidoarjo">Sidoarjo</option>
          </select>
        </label>

        <label>
          Ownership
          <select value={form.ownershipType} onChange={update("ownershipType")}>
            <option value="self_owned">I own it</option>
            <option value="borrowed">Borrowed (e.g. NLB)</option>
          </select>
        </label>

        <label>
          Condition
          <select value={form.condition} onChange={update("condition")}>
            <option value="new">New</option>
            <option value="used">Used</option>
          </select>
        </label>

        <label className="checkbox-label">
          <input
            type="checkbox"
            checked={form.isGifted}
            onChange={update("isGifted")}
          />
          This was a gift
        </label>
      </fieldset>

      <fieldset>
        <legend>Purchase details (private)</legend>

        <label>
          Price
          <input
            type="number"
            inputMode="decimal"
            min="0"
            step="0.01"
            value={form.price}
            onChange={update("price")}
          />
        </label>

        <label>
          Currency
          <select value={form.currency} onChange={update("currency")}>
            <option value="sgd">SGD</option>
            <option value="idr">IDR</option>
            <option value="krw">KRW</option>
            <option value="thb">THB</option>
          </select>
        </label>

        <label>
          Purchase date
          <input
            type="date"
            value={form.buyDate}
            onChange={update("buyDate")}
          />
        </label>

        <label>
          Store
          <input value={form.store} onChange={update("store")} />
        </label>
      </fieldset>

      {error && (
        <p className="form-error" role="alert">
          {error}
        </p>
      )}

      <div className="form-actions">
        <button type="submit" disabled={saving}>
          {saving ? "Saving..." : "Save book"}
        </button>
        <button type="button" onClick={onCancel}>
          Cancel
        </button>
      </div>
    </form>
  );
}

export default AddBookForm;
