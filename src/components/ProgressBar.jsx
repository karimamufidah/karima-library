// Thin progress bar; showDetails adds the percentage and page numbers
function ProgressBar({ currentPage, totalPages, showDetails = false }) {
  // Nothing to show without a logged page and a known page count
  if (!currentPage || !totalPages) return null;

  const percent = Math.min(100, Math.round((currentPage / totalPages) * 100));

  return (
    <div className="progress-meter">
      <div className="progress-meter-row">
        <div
          className="progress-bar"
          role="progressbar"
          aria-label="Reading progress"
          aria-valuemin={0}
          aria-valuemax={100}
          aria-valuenow={percent}
        >
          <div className="progress-bar-fill" style={{ width: `${percent}%` }} />
        </div>
        {showDetails && <span className="progress-percent">{percent}%</span>}
      </div>
      {showDetails && (
        <p className="progress-pages">
          Page {currentPage} of {totalPages}
        </p>
      )}
    </div>
  );
}

export default ProgressBar;
