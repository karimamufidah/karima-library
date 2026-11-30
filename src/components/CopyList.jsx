import { useEffect, useState } from "react";
import CopyForm from "./CopyForm";
import { addCopy, deleteCopy, getCopies, updateCopy } from "../services/copies";

const LOCATION_LABELS = { sidoarjo: "Sidoarjo", singapore: "Singapore" };

function describeCopy(copy) {
  const parts = [
    LOCATION_LABELS[copy.location] ?? "Location not set",
    copy.ownership_type === "borrowed" ? "Borrowed" : "Owned",
    copy.condition === "used" ? "Used" : "New",
  ];
  if (copy.is_gifted) parts.push("Gift");
  return parts.join(" · ");
}

function describePurchase(copy) {
  const price =
    copy.price != null
      ? `${(copy.currency ?? "").toUpperCase()} ${Number(copy.price).toLocaleString()}`.trim()
      : null;
  return [price, copy.store, copy.buy_date].filter(Boolean).join(" · ");
}

function CopyList({ bookId }) {
  const [copies, setCopies] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [editingId, setEditingId] = useState(null); // id eksemplar, "new", atau null
  const [confirmingId, setConfirmingId] = useState(null);
  const [saving, setSaving] = useState(false);

  function load() {
    setLoading(true);
    getCopies(bookId)
      .then(setCopies)
      .catch((err) => {
        console.error(err);
        setError("Couldn't load copies.");
      })
      .finally(() => setLoading(false));
  }

  useEffect(() => {
    load();
  }, [bookId]);

  async function handleSave(values) {
    setSaving(true);
    setError(null);
    try {
      if (editingId === "new") {
        await addCopy(bookId, values);
      } else {
        await updateCopy(editingId, values);
      }
      setEditingId(null);
      load();
    } catch (err) {
      console.error(err);
      setError("Couldn't save this copy. Please try again.");
    } finally {
      setSaving(false);
    }
  }

  async function handleDelete(id) {
    setSaving(true);
    setError(null);
    try {
      await deleteCopy(id);
      setConfirmingId(null);
      load();
    } catch (err) {
      console.error(err);
      setError("Couldn't delete this copy. Please try again.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <section className="copy-section" aria-label="My copies">
      <h3>My copies{copies.length > 0 ? ` (${copies.length})` : ""}</h3>

      {loading && <p className="copy-meta">Loading copies...</p>}

      {!loading && copies.length === 0 && editingId !== "new" && (
        <p className="copy-meta">No copies recorded yet.</p>
      )}

      <ul className="copy-list">
        {copies.map((copy, index) => (
          <li key={copy.id} className="copy-item">
            {editingId === copy.id ? (
              <CopyForm
                initial={copy}
                saving={saving}
                onSave={handleSave}
                onCancel={() => setEditingId(null)}
              />
            ) : (
              <>
                <p className="copy-title">Copy {index + 1}</p>
                <p className="copy-meta">{describeCopy(copy)}</p>
                {describePurchase(copy) && (
                  <p className="copy-meta">{describePurchase(copy)}</p>
                )}

                {confirmingId === copy.id ? (
                  <div className="copy-actions">
                    <span className="copy-meta">Delete this copy only?</span>
                    <button
                      type="button"
                      className="button-danger"
                      onClick={() => handleDelete(copy.id)}
                      disabled={saving}
                    >
                      Yes, delete
                    </button>
                    <button
                      type="button"
                      onClick={() => setConfirmingId(null)}
                      disabled={saving}
                    >
                      Keep
                    </button>
                  </div>
                ) : (
                  <div className="copy-actions">
                    <button
                      type="button"
                      onClick={() => {
                        setConfirmingId(null);
                        setEditingId(copy.id);
                      }}
                    >
                      Edit
                    </button>
                    <button
                      type="button"
                      className="button-danger-outline"
                      onClick={() => setConfirmingId(copy.id)}
                    >
                      Delete
                    </button>
                  </div>
                )}
              </>
            )}
          </li>
        ))}
      </ul>

      {editingId === "new" ? (
        <CopyForm
          saving={saving}
          onSave={handleSave}
          onCancel={() => setEditingId(null)}
        />
      ) : (
        <button
          type="button"
          className="copy-add"
          onClick={() => setEditingId("new")}
        >
          + Add a copy
        </button>
      )}

      {error && (
        <p className="form-error" role="alert">
          {error}
        </p>
      )}
    </section>
  );
}

export default CopyList;
