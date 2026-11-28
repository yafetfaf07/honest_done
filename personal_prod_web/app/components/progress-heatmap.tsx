const levels = [0, 1, 2, 3, 1, 0, 2, 3, 3, 1, 2, 0, 1, 3, 2, 3, 1, 0, 2, 2, 3, 1, 3, 2, 0, 1, 2, 3, 3, 2, 1, 0, 2, 3, 1, 2, 3, 2, 1, 0, 3, 2, 1, 2, 3, 3, 2, 1, 0, 2, 3, 1, 2, 3, 2, 0, 1, 2, 3, 3, 1, 2, 0, 1, 3, 2, 3, 1, 2, 0, 2, 3];

export function ProgressHeatmap() {
  return <div className="grid grid-flow-col grid-rows-7 gap-1" aria-label="12 week activity heatmap">{levels.map((level, index) => <span key={index} title={`${level} completed tasks`} className={`size-3 rounded-sm ${level === 0 ? "bg-muted" : level === 1 ? "bg-primary/35" : level === 2 ? "bg-primary/65" : "bg-primary"}`} />)}</div>;
}
