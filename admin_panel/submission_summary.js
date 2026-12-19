// Count each submission once across all review statuses and table pages.
export function submissionsByItem(rows) {
  const items = new Map();
  for (const row of rows) {
    const label = row.item_name?.trim().replace(/\s+/g, ' ') || 'Unnamed item';
    const key = label.toLowerCase();
    const item = items.get(key) ?? { label, count: 0 };
    item.count++;
    items.set(key, item);
  }
  return [...items.values()].sort((a, b) => b.count - a.count || a.label.localeCompare(b.label));
}

// Use whole-number intervals, including for reports with only one item.
export function chartTicks(maximum) {
  const interval = Math.max(1, maximum / 5);
  const power = 10 ** Math.floor(Math.log10(interval));
  const step = [1, 2, 5, 10].find((n) => n * power >= interval) * power;
  const count = Math.max(3, Math.ceil(maximum / step));
  return Array.from({ length: count + 1 }, (_, i) => i * step);
}
