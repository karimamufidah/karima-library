import {
  EMPTY_FILTERS,
  LANGUAGE_LABELS,
  LOCATION_LABELS,
  STATUS_OPTIONS,
} from "../constants";

function FilterBar({
  filters,
  onChange,
  showLocation,
  resultCount,
  totalCount,
}) {
  const isFiltering = Object.values(filters).some(Boolean);

  function update(field) {
    return (event) => onChange({ ...filters, [field]: event.target.value });
  }

  return (
    <div className="filter-bar">
      <label>
        Status
        <select value={filters.status} onChange={update("status")}>
          <option value="">All</option>
          {STATUS_OPTIONS.map((option) => (
            <option key={option.value} value={option.value}>
              {option.label}
            </option>
          ))}
        </select>
      </label>

      <label>
        Language
        <select value={filters.language} onChange={update("language")}>
          <option value="">All</option>
          {Object.entries(LANGUAGE_LABELS).map(([value, label]) => (
            <option key={value} value={value}>
              {label}
            </option>
          ))}
        </select>
      </label>

      {showLocation && (
        <label>
          Location
          <select value={filters.location} onChange={update("location")}>
            <option value="">All</option>
            {Object.entries(LOCATION_LABELS).map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </label>
      )}

      {isFiltering && (
        <div className="filter-summary">
          <span>
            {resultCount} of {totalCount} books
          </span>
          <button type="button" onClick={() => onChange(EMPTY_FILTERS)}>
            Clear filters
          </button>
        </div>
      )}
    </div>
  );
}

export default FilterBar;
