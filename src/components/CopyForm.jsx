import { useState } from "react";

const KNOWN_CURRENCIES = ["sgd", "idr", "krw", "thb"];

function toFormValues(copy) {
  if (!copy) {
    return {
      location: "singapore",
      ownershipType: "self_owned",
      condition: "new",
      isGifted: false,
      price: "",
      currency: "sgd",
      buyDate: "",
      store: "",
    };
  }
  return {
    location: copy.location ?? "",
    ownershipType: copy.ownership_type,
    condition: copy.condition,
    isGifted: copy.is_gifted,
    price: copy.price ?? "",
    currency: copy.currency ?? "sgd",
    buyDate: copy.buy_date ?? "",
    store: copy.store ?? "",
  };
}

function CopyForm({ initial, saving, onSave, onCancel }) {
  const [values, setValues] = useState(() => toFormValues(initial));

  function update(field) {
    return (event) => {
      const { type, checked, value } = event.target;
      setValues((current) => ({
        ...current,
        [field]: type === "checkbox" ? checked : value,
      }));
    };
  }

  // Enter di dalam kolom ini menyimpan eksemplar, bukan form buku di luarnya
  function handleKeyDown(event) {
    if (event.key === "Enter" && event.target.tagName === "INPUT") {
      event.preventDefault();
      onSave(values);
    }
  }

  return (
    <div className="copy-form" onKeyDown={handleKeyDown}>
      <label>
        Location
        <select value={values.location} onChange={update("location")}>
          {!initial ? null : <option value="">Not set</option>}
          <option value="singapore">Singapore</option>
          <option value="sidoarjo">Sidoarjo</option>
        </select>
      </label>

      <label>
        Ownership
        <select value={values.ownershipType} onChange={update("ownershipType")}>
          <option value="self_owned">I own it</option>
          <option value="borrowed">Borrowed (e.g. NLB)</option>
        </select>
      </label>

      <label>
        Condition
        <select value={values.condition} onChange={update("condition")}>
          <option value="new">New</option>
          <option value="used">Used</option>
        </select>
      </label>

      <label className="checkbox-label">
        <input
          type="checkbox"
          checked={values.isGifted}
          onChange={update("isGifted")}
        />
        This was a gift
      </label>

      <label>
        Price
        <input
          type="number"
          inputMode="decimal"
          min="0"
          step="0.01"
          value={values.price}
          onChange={update("price")}
        />
      </label>

      <label>
        Currency
        <select value={values.currency} onChange={update("currency")}>
          <option value="sgd">SGD</option>
          <option value="idr">IDR</option>
          <option value="krw">KRW</option>
          <option value="thb">THB</option>
          {!KNOWN_CURRENCIES.includes(values.currency) && (
            <option value={values.currency}>{values.currency}</option>
          )}
        </select>
      </label>

      <label>
        Purchase date
        <input
          type="date"
          value={values.buyDate}
          onChange={update("buyDate")}
        />
      </label>

      <label>
        Store
        <input value={values.store} onChange={update("store")} />
      </label>

      <div className="form-actions">
        <button type="button" onClick={() => onSave(values)} disabled={saving}>
          {saving ? "Saving..." : "Save copy"}
        </button>
        <button type="button" onClick={onCancel} disabled={saving}>
          Cancel
        </button>
      </div>
    </div>
  );
}

export default CopyForm;
