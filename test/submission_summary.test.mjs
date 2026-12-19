import assert from 'node:assert/strict';
import test from 'node:test';
import { chartTicks, submissionsByItem } from '../admin_panel/submission_summary.js';

test('all decisions count once and equivalent item names share one bar', () => {
  const rows = [
    { item_name: 'Plastic bottle', status: 'pending' },
    { item_name: 'Can', status: 'suitable' },
    { item_name: ' plastic   BOTTLE ', status: 'not_suitable' },
    { item_name: 'Plastic bottle', status: 'suitable' },
  ];
  assert.deepEqual(submissionsByItem(rows), [
    { label: 'Plastic bottle', count: 3 },
    { label: 'Can', count: 1 },
  ]);
});

test('the chart includes all items beyond the first page and handles empty results', () => {
  const rows = Array.from({ length: 14 }, (_, i) => ({ item_name: 'Item ' + i }));
  const groups = submissionsByItem(rows);
  assert.equal(groups.length, 14);
  assert.equal(groups.reduce((sum, group) => sum + group.count, 0), rows.length);
  assert.deepEqual(submissionsByItem([]), []);
});

test('chart scale covers every quantity using equal, whole-number steps', () => {
  for (const quantity of [0, 1, 5, 6, 11, 23, 100, 101, 100000, 2147483647]) {
    const ticks = chartTicks(quantity);
    assert.equal(ticks[0], 0);
    assert.ok(ticks.at(-1) >= quantity);
    assert.ok(ticks.length >= 4 && ticks.length <= 6);
    ticks.forEach((value, i) => {
      assert.ok(Number.isInteger(value));
      assert.equal(value, i * ticks[1]);
    });
  }
});
