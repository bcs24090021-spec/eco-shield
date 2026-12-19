import { SUPABASE_URL, SUPABASE_KEY } from './config.js';
import { chartTicks, submissionsByItem } from './submission_summary.js';
const $ = (selector) => document.querySelector(selector);
const esc = (value) =>
  String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
const icon = (name) => `<i data-lucide="${name}"></i>`;
const icons = () => window.lucide?.createIcons();
const labels = {
  pending: 'Pending',
  suitable: 'Suitable for Recycling',
  not_suitable: 'Not Suitable for Recycling',
};
const roles = {
  admin: 'Super Admin',
  reviewer: 'Reviewer',
  editor: 'Content Manager',
  member: 'Member',
};
const states = { draft: 'Unpublished', published: 'Published', archived: 'Archived' };
const actions = {
  delete: 'Deleted app account',
  recycle: 'Confirmed recycling',
  review: 'Reviewed item',
  correction: 'Corrected comment',
  role: 'Changed role',
  activate: 'Reactivated account',
  suspend: 'Suspended account',
  profile: 'Edited profile',
  guide: 'Updated waste guide',
  points: 'Updated recycling point',
};
const pages = {
  home: ['Dashboard', 'layout-dashboard'],
  users: ['User Management', 'users'],
  items: ['Item Submissions', 'inbox'],
  guide: ['Waste Guide', 'book-open'],
  points: ['Recycling Points', 'map-pin'],
  comments: ['Comments & Notifications', 'message-square'],
  reports: ['Reports & Analytics', 'chart-column'],
  events: ['Activity Log', 'history'],
  settings: ['Admin Settings', 'settings'],
};
const zone = { timeZone: 'Asia/Kuala_Lumpur' };
const day = (value) => (value ? new Date(value).toLocaleDateString('sv-SE', zone) : '');
const date = (value) =>
  value
    ? new Date(value).toLocaleString('en-GB', { ...zone, dateStyle: 'medium', timeStyle: 'short' })
    : '—';
const detail = $('#detail'),
  confirmation = $('#confirm');
let client, account, data, page, filters, offset, allowed;
let epoch = 0,
  loading = false,
  saving = false,
  messageTimer,
  expiry;
function message(text) {
  clearTimeout(messageTimer);
  $('#message').textContent = text;
  messageTimer = setTimeout(() => ($('#message').textContent = ''), 6500);
}
function check({ data, error }) {
  if (error) throw error;
  return data;
}
function view(name) {
  for (const id of ['loading', 'login', 'portal']) $('#' + id).hidden = id !== name;
  icons();
}
function login() {
  epoch++;
  pendingSave = null;
  clearTimeout(expiry);
  data = account = null;
  loading = false;
  detail.close();
  confirmation.close();
  for (const key of ['main', 'nav', '#profile', '#alerts', '#detail', '#confirm'])
    $(key).replaceChildren();
  $('#password').type = 'password';
  $('#loginForm').reset();
  view('login');
}
async function logout() {
  login();
  try {
    check(await client.auth.signOut({ scope: 'local' }));
  } catch (error) {
    message(error.message);
  }
}
function resetExpiry() {
  if (!account) return;
  clearTimeout(expiry);
  expiry = setTimeout(
    () => {
      logout();
      message('Session expired. Please sign in again.');
    },
    30 * 60 * 1000,
  );
}
for (const event of ['pointerdown', 'keydown', 'scroll'])
  document.addEventListener(event, resetExpiry);

async function visibleProfiles(user) {
  // Older projects can store the name and email only in Supabase Auth.
  const optional = new Set(['full_name', 'name', 'email', 'created_at']);
  const users = [];
  while (true) {
    const result = await client
      .from('profiles')
      .select(['id', 'role', ...optional].join(','), { count: 'exact' })
      .order('id')
      .range(users.length, users.length + 499);
    if (result.error?.code === '42703') {
      const missing = result.error.message.match(/profiles\.(\w+) does not exist/)?.[1];
      if (optional.delete(missing)) continue;
    }
    const rows = check(result);
    for (const row of rows) {
      const self = row.id === user.id;
      users.push({
        id: row.id,
        name: row.full_name || row.name || (self ? user.user_metadata?.full_name : ''),
        email: row.email || (self ? user.email : ''),
        created_at: row.created_at || (self ? user.created_at : null),
        role: row.role === 'user' ? 'member' : row.role,
      });
    }
    if (!rows.length || users.length >= result.count) break;
  }
  return users.sort((a, b) => (b.created_at || '').localeCompare(a.created_at || ''));
}

async function fetchPortal(user) {
  const result = await client.rpc('portal_data');
  if (result.error?.code !== 'PGRST202') return check(result);
  // Keep the original review flow usable before the migration is installed.
  const profile = check(
    await client.from('profiles').select('role').eq('id', user.id).maybeSingle(),
  );
  if (profile?.role !== 'admin') throw Error('Administrator access required.');
  const items = check(
    await client.from('submissions').select('*').order('submitted_at', { ascending: false }),
  );
  const portal = { legacy: true, role: 'reviewer', email: user.email, items };
  try {
    portal.users = await visibleProfiles(user);
  } catch (error) {
    portal.directoryError = error.message;
  }
  return portal;
}
async function load(initial = false) {
  if (loading) return;
  loading = true;
  const revision = epoch;
  $('#refresh').disabled = true;
  try {
    const user = check(await client.auth.getUser()).user;
    const next = await fetchPortal(user);
    if (epoch !== revision) return;
    if (!initial && (user.id !== account.id || next.role !== data.role)) {
      login();
      message('Access changed. Sign in again.');
      return;
    }
    if (!initial && (detail.open || confirmation.open)) return;
    account = user;
    data = { ...next };
    for (const key of ['items', 'events', 'users', 'guide', 'points']) data[key] ??= [];
    data.accounts = data.users;
    data.users = data.accounts.filter((u) => u.role === 'member' && u.id !== account.id);
    data.pending = data.items.filter((row) => row.status === 'pending');
    allowed = data.legacy
      ? ['home', 'users', 'items', 'comments', 'settings']
      : {
          admin: Object.keys(pages),
          reviewer: ['home', 'items', 'comments', 'events', 'settings'],
          editor: ['home', 'guide', 'points', 'events', 'settings'],
        }[data.role];
    $('nav').innerHTML = allowed
      .map(
        (key) =>
          `<button data-page="${key}">${icon(pages[key][1])}${pages[key][0]}${key === 'items' ? `<b>${data.pending.length}</b>` : ''}</button>`,
      )
      .join('');
    $('#alerts').hidden = !allowed.includes('items');
    $('#alerts').innerHTML = icon('bell') + data.pending.length;
    $('#profile').innerHTML =
      `<b>${esc((data.name || user.email).slice(0, 1).toUpperCase())}</b><span>${esc(data.name || user.email)}<small>${data.legacy ? 'Administrator' : roles[data.role]}</small></span>`;
    view('portal');
    if (initial) {
      resetExpiry();
      const requested = new URLSearchParams(location.search).get('page');
      navigate(allowed.includes(requested) ? requested : 'home');
    } else {
      document
        .querySelectorAll('nav button')
        .forEach((btn) => btn.classList.toggle('active', btn.dataset.page === page));
      render();
    }
  } catch (error) {
    if (revision !== epoch) return;
    if (
      [401, 403].includes(error.status) ||
      error.name === 'AuthSessionMissingError' ||
      error.message.includes('Administrator access required')
    ) {
      await logout();
      message(error.message);
      return;
    }
    if (initial) {
      view('loading');
      $('#loadText').textContent = error.message;
      $('#retry').hidden = false;
      $('progress').hidden = true;
    } else message('Refresh failed. ' + error.message);
  } finally {
    if (revision === epoch) loading = false;
    $('#refresh').disabled = false;
  }
}
async function init() {
  try {
    const { createClient } =
      await import('https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm');
    client = createClient(SUPABASE_URL, SUPABASE_KEY);
    client.auth.onAuthStateChange((event, session) => {
      if (event === 'SIGNED_OUT' || (account && session && session.user.id !== account.id)) login();
    });
    if (check(await client.auth.getSession()).session) await load(true);
    else login();
  } catch (error) {
    $('#loadText').textContent = error.message;
    $('#retry').hidden = false;
    $('progress').hidden = true;
  }
}
$('#loginForm').onsubmit = async (event) => {
  event.preventDefault();
  const button = event.submitter;
  button.disabled = true;
  try {
    check(
      await client.auth.signInWithPassword({
        email: $('#email').value.trim(),
        password: $('#password').value,
      }),
    );
    view('loading');
    await load(true);
  } catch (error) {
    message(error.message);
  } finally {
    button.disabled = false;
    $('#password').value = '';
  }
};
$('#reveal').onclick = () => {
  const show = $('#password').type === 'password';
  $('#password').type = show ? 'text' : 'password';
  $('#reveal').ariaLabel = show ? 'Hide password' : 'Show password';
  $('#reveal').innerHTML = icon(show ? 'eye-off' : 'eye');
  icons();
};
$('#retry').onclick = () => location.reload();
$('#logout').onclick = logout;
$('#refresh').onclick = () => load();
$('#menu').onclick = () => $('aside').classList.toggle('open');
let refreshTimer;
function scheduleRefresh() {
  clearInterval(refreshTimer);
  const seconds = Number(localStorage.getItem('eco-refresh') || 60);
  if ([60, 300].includes(seconds))
    refreshTimer = setInterval(() => {
      if (
        account &&
        !saving &&
        !detail.open &&
        !confirmation.open &&
        !document.hidden &&
        page !== 'settings'
      )
        load();
    }, seconds * 1000);
}
document.addEventListener('change', (event) => {
  if (event.target.id === 'interval') {
    localStorage.setItem('eco-refresh', event.target.value);
    scheduleRefresh();
  }
});
scheduleRefresh();

function navigate(key) {
  if (!allowed.includes(key)) return;
  page = key;
  offset = 0;
  filters = {};
  if (page === 'items') filters.status = 'pending';
  $('aside').classList.remove('open');
  $('#title').textContent = pages[key][0];
  document
    .querySelectorAll('nav button')
    .forEach((btn) => btn.classList.toggle('active', btn.dataset.page === key));
  window.scrollTo(0, 0);
  render();
}
const link = (key, text) =>
  `<button class="soft" data-page="${key}">${text}${icon('arrow-up-right')}</button>`;
const badge = (key, label) => `<span class="badge ${key}">${esc(label)}</span>`;
const status = (row) => badge(row.status, labels[row.status]);
const identity = (row) =>
  `<strong>${esc(row.name || row.email || row.user_id || row.id)}</strong><small>${esc(row.name ? row.email : '')}</small>`;
function accountRole(user) {
  if (data.legacy && user.role === 'admin') return 'Administrator';
  return roles[user.role] || user.role || 'Member';
}
const button = (action, id, text) =>
  `<button class="soft" data-action="${action}" data-id="${esc(id)}">${text}</button>`;
const photo = (row) => `<div class="photo" data-photo="${esc(row.image_path)}">…</div>`;
async function photos(container) {
  for (const node of container.querySelectorAll('[data-photo]')) {
    const unavailable = () => (node.textContent = 'No photo');
    client.storage
      .from('submission-images')
      .createSignedUrl(node.dataset.photo, 900)
      .then((result) => {
        const image = new Image();
        image.alt = 'Submitted item';
        image.onerror = unavailable;
        image.src = check(result).signedUrl;
        node.replaceChildren(image);
      })
      .catch(unavailable);
  }
}
const empty = '<p class="empty">No matching records.</p>';
function table(headings, rows) {
  return rows.length
    ? `<div class="scroll"><table><thead><tr>${headings.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows.map((cells) => `<tr>${cells.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`
    : empty;
}
function submissions(rows, comments = false) {
  return table(
    ['Item', 'Submitted by', comments ? 'Published comment' : 'Submitted (MYT)', 'Decision', ''],
    rows.map((row) => [
      `<div class="item">${photo(row)}<strong>${esc(row.item_name)}</strong></div>`,
      identity(row),
      comments
        ? `${esc(row.admin_comment)}<small>Available in My Submissions · ${date(row.reviewed_at)}</small>`
        : date(row.submitted_at),
      status(row),
      button('review', row.id, row.status === 'pending' ? 'Review' : 'Details'),
    ]),
  );
}
function activity(events, full = false) {
  return (
    events
      .map(
        (
          event,
        ) => `<div class="event">${icon(pages[event.action]?.[1] || 'circle-check')}<div><strong>${actions[event.action]} · ${esc(event.details.name || event.target)}</strong>
 <small>${esc(event.administrator)} · ${date(event.occurred_at)}</small>
 ${
   full
     ? `<details><summary>View changes</summary>Record ${esc(event.target)}${Object.entries(
         event.details,
       )
         .filter(([key]) => !['id', 'modified'].includes(key))
         .map(([key, value]) => `<p><b>${esc(key)}</b> ${esc(value)}</p>`)
         .join('')}</details>`
     : ''
 }</div></div>`,
      )
      .join('') || empty
  );
}
function stats(entries) {
  return `<div class="stats">${entries.map(([label, value, symbol]) => `<div class="card ${label === 'Pending submissions' ? 'highlight' : ''}">${icon(symbol)}${label}<strong>${value}</strong></div>`).join('')}</div>`;
}
function totals(items, reviews) {
  const entries = [];
  if (data.role === 'admin') {
    const active = data.users.filter((u) => !u.suspended).length;
    entries.push(
      ['Total users', data.users.length, 'users'],
      ['Active users', active, 'user-check'],
    );
    if (page === 'reports') entries.push(['Suspended', data.users.length - active, 'user-minus']);
  }
  entries.push(
    ['Pending submissions', items.filter((i) => i.status === 'pending').length, 'clock'],
    ['Approved', items.filter((i) => i.status === 'suitable').length, 'check-circle'],
    ['Rejected', items.filter((i) => i.status === 'not_suitable').length, 'x-circle'],
  );
  if (page === 'home')
    entries.push([
      'Reviewed today',
      items.filter((i) => day(i.reviewed_at) === day(Date.now())).length,
      'calendar-check',
    ]);
  else {
    const hours = reviews.reduce(
      (sum, i) => sum + (Date.parse(i.reviewed_at) - Date.parse(i.submitted_at)) / 3600000,
      0,
    );
    entries.push(
      ['Received', items.length, 'inbox'],
      ['Reviewed', reviews.length, 'clipboard-check'],
      [
        'Avg. review time',
        reviews.length ? (hours / reviews.length).toFixed(1) + ' h' : '—',
        'timer',
      ],
    );
  }
  return stats(entries);
}
function chart(title, counts) {
  const max = Math.max(1, ...Object.values(counts));
  return `<section class="card"><h2>${title}</h2>${
    Object.entries(counts)
      .map(
        ([key, count]) =>
          `<div class="bar">${esc(key)}<b>${count}</b></div><div class="track"><div style="width:${(100 * count) / max}%"></div></div>`,
      )
      .join('') || empty
  }</section>`;
}
function home() {
  const shortcuts = ['items', 'users', 'guide', 'points']
    .filter((k) => allowed.includes(k))
    .map((key) => link(key, key === 'items' ? 'Review pending items' : pages[key][0]))
    .join('');
  const queue = allowed.includes('items')
    ? totals(data.items) +
      `<section class="card"><div class="row"><h2>Pending review queue · ${data.pending.length}</h2>${link('items', 'View all')}</div>${submissions(data.pending.slice(0, 5))}</section>`
    : stats([
        ['Waste guide', data.guide.length, 'book-open'],
        ['Recycling points', data.points.length, 'map-pin'],
      ]);
  return `<div class="tools">${shortcuts}</div>${queue}<div class="columns">${allowed.includes('items') ? chart('Submission overview', Object.fromEntries(Object.entries(labels).map(([key, label]) => [label, data.items.filter((i) => i.status === key).length]))) : ''}
 ${data.legacy ? '' : `<section class="card"><h2>Recent activity</h2>${activity(data.events.slice(0, 5))}</section>`}</div>`;
}
function options(values, current) {
  return Object.entries(values)
    .map(
      ([value, text]) =>
        `<option value="${esc(value)}" ${value === current ? 'selected' : ''}>${esc(text)}</option>`,
    )
    .join('');
}
const select = (key, values) =>
  `<select aria-label="${key}" data-filter="${key}">${options(values, filters[key])}</select>`;
const search = (placeholder) =>
  `<input type="search" aria-label="${placeholder}" placeholder="${placeholder}" data-filter="search" value="${esc(filters.search)}">`;
const matches = (...fields) =>
  fields
    .join(' ')
    .toLowerCase()
    .includes((filters.search || '').trim().toLowerCase());
const within = (value) =>
  value &&
  (!filters.from || day(value) >= filters.from) &&
  (!filters.to || day(value) <= filters.to);
function paged(rows, display) {
  if (offset >= rows.length) offset = 0;
  return (
    display(rows.slice(offset, offset + 10)) +
    (rows.length > 10
      ? `<div class="row"><button data-step="-10" ${offset ? '' : 'disabled'}>Previous</button>${offset + 1}–${Math.min(rows.length, offset + 10)} of ${rows.length}<button data-step="10" ${offset + 10 >= rows.length ? 'disabled' : ''}>Next</button></div>`
      : '')
  );
}
function reportRows() {
  return data.items.filter((i) => within(i.submitted_at));
}
function counts(rows, key) {
  const result = new Map();
  for (const row of rows) {
    const value = key(row);
    result.set(value, (result.get(value) || 0) + 1);
  }
  return [...result];
}
function submissionChart(rows) {
  const groups = submissionsByItem(rows);
  const title = '<h2 id="quantity-heading">Submissions by item</h2>';
  if (!rows.length) {
    return `<section class="card submission-chart">${title}<p>No submissions for this period.</p></section>`;
  }
  const ticks = chartTicks(groups[0].count);
  const ceiling = ticks.at(-1);
  const number = (value) => value.toLocaleString('en-GB');
  const grid = ticks.map((tick) =>
    `<div class="quantity-line" style="bottom:${100 * tick / ceiling}%"><span>${number(tick)}</span></div>`
  ).join('');
  const bars = groups.map(({ label, count }) =>
    `<li class="quantity-column">
      <span class="quantity-label">${esc(label)}</span>
      <div class="quantity-track">
        <div class="quantity-bar" style="height:${100 * count / ceiling}%"><strong>${number(count)}</strong></div>
      </div>
    </li>`
  ).join('');
  const period = filters.from || filters.to ? 'Selected dates (MYT)' : 'All dates';
  return `<section class="card submission-chart">
    <div>${title}
      <p>${number(rows.length)} submission${rows.length === 1 ? '' : 's'} · ${number(groups.length)} distinct item${groups.length === 1 ? '' : 's'} · ${period}</p>
    </div>
    <div class="quantity-scroll" tabindex="0" role="region" aria-labelledby="quantity-heading">
      <div class="quantity-plot" style="--groups:${groups.length};--axis:${number(ceiling).length + 2}ch">
        <div class="quantity-grid" aria-hidden="true">${grid}</div>
        <ul class="quantity-columns">${bars}</ul>
      </div>
    </div>
  </section>`;
}

function reports() {
  const rows = reportRows();
  const reviews = data.items.filter((i) => within(i.reviewed_at));
  const dates = ['from', 'to']
    .map(
      (key) =>
        `<label>${key === 'from' ? 'From' : 'To'}<input type="date" data-filter="${key}" value="${esc(filters[key])}"></label>`,
    )
    .join('');
  const tools = `<div class="tools">${dates}
    ${filters.from || filters.to ? button('clear-dates', '', 'All dates') : ''}
    ${button('csv', '', 'Export received CSV')}</div>`;
  if (filters.from && filters.to && filters.from > filters.to)
    return tools + 'Choose an end date on or after the start date.';
  const recentDays = counts(rows, (item) => day(item.submitted_at)).slice(0, 7);
  return (
    tools +
    totals(rows, reviews) +
    submissionChart(rows) +
    `<section class="card"><h2>Received submissions</h2>${paged(rows, submissions)}</section>` +
    chart('Received by day · latest 7 active days', Object.fromEntries(recentDays))
  );
}
function exportCSV() {
  const rows = reportRows();
  if (!rows.length) return message('No submissions in this range.');
  const csv = [
    ['ID', 'Item', 'Submitted', 'Decision', 'Reviewed'],
    ...rows.map((i) => [i.id, i.item_name, i.submitted_at, labels[i.status], i.reviewed_at]),
  ]
    .map((row) =>
      row
        .map((value) => {
          const text = String(value ?? '');
          return '"' + (/^[\s]*[=+@-]/.test(text) ? "'" : '') + text.replaceAll('"', '""') + '"';
        })
        .join(','),
    )
    .join('\r\n');
  const anchor = document.createElement('a');
  anchor.href = URL.createObjectURL(new Blob(['\ufeff', csv], { type: 'text/csv;charset=utf-8' }));
  anchor.download = 'ecoshield-submissions.csv';
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(anchor.href), 1000);
}
function listing() {
  let tools = '',
    body = '';
  if (page === 'items' || page === 'comments') {
    const comments = page === 'comments';
    const decisions = comments
      ? { suitable: labels.suitable, not_suitable: labels.not_suitable }
      : { ...labels, pending: 'Pending (' + data.pending.length + ')' };
    tools =
      search('Search item or submitter') +
      select('status', { '': 'All decisions', ...decisions }) +
      select('sort', { new: 'Newest first', old: 'Oldest first' });
    const rows = data.items.filter(
      (i) =>
        (!comments || i.status !== 'pending') &&
        (!filters.status || i.status === filters.status) &&
        matches(i.item_name, i.name, i.email, i.user_id),
    );
    if (filters.sort === 'old') rows.reverse();
    body = paged(rows, (r) => submissions(r, comments));
  } else if (page === 'users') {
    if (data.directoryError) {
      return `<section class="card"><h2>Registered accounts</h2><p role="alert">Could not load profiles. ${esc(data.directoryError)}</p><p>Use Refresh to try again.</p></section>`;
    }
    tools =
      search('Search name, email or user ID') +
      (data.legacy
        ? ''
        : select('status', { '': 'All statuses', active: 'Active', suspended: 'Suspended' })) +
      select('activity', {
        '': 'All accounts',
        none: 'No submissions',
        submitted: 'Has submissions',
      }) +
      select('sort', { new: 'Newest first', name: 'Name', activity: 'Most submissions' });
    const activityCounts = new Map(counts(data.items, (i) => i.user_id));
    const total = (u) => activityCounts.get(u.id) || 0;
    const rows = data.users.filter(
      (u) =>
        matches(u.name, u.email, u.id) &&
        (!filters.activity || (filters.activity === 'none' ? !total(u) : total(u) > 0)) &&
        (!filters.status || filters.status === (u.suspended ? 'suspended' : 'active')),
    );
    if (filters.sort === 'name')
      rows.sort((a, b) => (a.name || a.email || '').localeCompare(b.name || b.email || ''));
    if (filters.sort === 'activity') rows.sort((a, b) => total(b) - total(a));
    const title = data.legacy ? 'Visible app users' : 'Registered app users';
    const note = data.legacy
      ? '<p>Supabase profile permissions control which accounts appear here. Apply portal.sql for the full registration list and account controls.</p>'
      : '';
    body =
      `<h2>${title} · ${rows.length} of ${data.users.length}</h2>${note}` +
      paged(rows, (users) =>
        table(
          ['App user', 'Registered', ...(data.legacy ? [] : ['Status']), 'Submissions', ''],
          users.map((u) => [
            identity(u) +
              (u.email_confirmed === false ? '<small>Email confirmation pending</small>' : ''),
            date(u.created_at),
            ...(data.legacy
              ? []
              : [u.suspended ? badge('suspended', 'Suspended') : badge('published', 'Active')]),
            total(u),
            button('user', u.id, data.legacy ? 'Details' : 'Manage'),
          ]),
        ),
      );
  } else if (page === 'events') body = paged(data.events, (events) => activity(events, true));
  else {
    const guide = page === 'guide';
    tools =
      search(guide ? 'Search waste guide' : 'Search facilities') +
      select('state', { '': 'All publication states', ...states });
    if (guide)
      tools += select('category', {
        '': 'All categories',
        ...Object.fromEntries(data.guide.map((g) => [g.category, g.category])),
      });
    tools += button('content', '', guide ? 'Add entry' : 'Add facility');
    const rows = data[page].filter(
      (r) =>
        matches(r.name, r.address, r.category, r.accepted_materials) &&
        (!filters.category || r.category === filters.category) &&
        (!filters.state || filters.state === (r.state || 'draft')),
    );
    body = paged(rows, (list) =>
      table(
        ['Name', guide ? 'Category' : 'Address', 'Publication', 'Last updated', ''],
        list.map((r) => [
          esc(r.name),
          esc(guide ? r.category : r.address),
          badge(r.state || 'draft', states[r.state || 'draft']),
          date(r.modified) + '<small>' + esc(r.editor) + '</small>',
          button('content', r.id, 'Edit'),
        ]),
      ),
    );
  }
  return `<section class="card"><div class="tools">${tools}</div>${body}</section>`;
}
function render() {
  const active = document.activeElement.dataset.filter;
  const position = document.activeElement.selectionStart;
  $('main').innerHTML =
    (data.legacy && page !== 'users'
      ? '<p>Review mode · Apply portal.sql to enable management and audit history.</p>'
      : '') +
    (page === 'home'
      ? home()
      : page === 'reports'
        ? reports()
        : page === 'settings'
          ? settings()
          : listing());
  icons();
  photos($('main'));
  if (active) {
    const field = $('[data-filter="' + active + '"]');
    field?.focus();
    if (position != null) field?.setSelectionRange(position, position);
  }
}
$('main').oninput = (event) => {
  const key = event.target.dataset.filter;
  if (key) {
    filters[key] = event.target.value;
    offset = 0;
    render();
  }
};


function field(name, label, value = '', attrs = 'required') {
  return `<label>${label}<input name="${name}" value="${esc(value)}" ${attrs}></label>`;
}
function popup(title, body) {
  detail.innerHTML = `<div class="row"><h2>${esc(title)}</h2><button aria-label="Close" data-close>×</button></div>${body}<p role="alert"></p>`;
  detail.showModal();
  photos(detail);
  icons();
}
function form(operation, id, body, submit) {
  return `<form data-operation="${operation}" data-id="${esc(id)}">${body}<button>${submit}</button></form>`;
}
function review(row) {
  const recorded = data.recycling?.find((entry) => entry.submission_id === String(row.id));
  const recycling = recorded
    ? `<p>Recycled ${esc(recorded.quantity)} · ${esc(recorded.material)} · ${esc(recorded.recycled_on)}</p>`
    : '';
  const pending = row.status === 'pending';
  const decision = pending
    ? `<fieldset><legend>Decision</legend>
 <label><input type="radio" name="decision" value="suitable" required>Approve — Suitable for Recycling</label>
 <label><input type="radio" name="decision" value="not_suitable" required>Reject — Not Suitable for Recycling</label></fieldset>`
    : `<p>${esc(row.admin_comment)}</p><small>Reviewed by ${esc(row.reviewer || row.reviewed_by)} · ${date(row.reviewed_at)}</small>`;
  const comment = `<label>Comment for submitter<textarea name="comment" maxlength="1000" required placeholder="Explain the decision and give disposal guidance.">${esc(row.admin_comment)}</textarea></label><small>Up to 1,000 characters</small>`;
  const history = data.events.filter(
    (e) => e.target === String(row.id) && e.action === 'correction',
  );
  popup(
    row.item_name,
    `${photo(row)}<p>${status(row)}</p>${identity(row)}<small>Submitted ${date(row.submitted_at)} MYT · ID ${esc(row.id)}</small>` +
      (pending
        ? form('review', row.id, decision + comment, 'Preview review')
        : decision +
          (data.legacy
            ? ''
            : `<details><summary>Correct comment</summary>${form('correction', row.id, comment, 'Preview correction')}</details>`)) +
      recycling +
      (history.length ? activity(history, true) : ''),
  );
}
function profile(user) {
  return form(
    'profile',
    user.id,
    field('name', 'Display name', user.name, 'required maxlength="100"'),
    'Save name',
  );
}
function settings() {
  const roleControls =
    data.role === 'admin'
      ? `<section class="card">
    <h2>Portal roles</h2>
    ${form(
      'role',
      '',
      `<label>Account<select name="id" required>
    <option value="">Choose account</option>
    ${data.accounts
      .filter((u) => u.id !== account.id)
      .map(
        (u) =>
          `<option value="${esc(u.id)}">${esc(u.email || u.id)} · ${esc(accountRole(u))}</option>`,
      )
      .join('')}
    </select></label><label>New role<select name="role" required><option value="">Choose role</option>${options(roles)}</select></label>`,
      'Update role',
    )}
    </section>`
      : '';
  return `<section class="card"><h2>${esc(data.email)}</h2><p>${data.legacy ? 'Administrator' : roles[data.role]} · Sign out after 30 minutes of inactivity</p>
 ${data.legacy ? '' : profile({ ...data, id: account.id })}
 <label>Refresh interval<select id="interval">${options({ 60: 'Every minute', 300: 'Every 5 minutes', 0: 'Manual' }, localStorage.getItem('eco-refresh') || '60')}</select></label>
 </section>${roleControls}`;
}
function userDetail(user) {
  const history = data.items.filter((r) => r.user_id === user.id);
  const summary = `${identity(user)}<small>User ID · ${esc(user.id)}</small>
    <p>${esc(accountRole(user))} · Registered ${date(user.created_at)}</p>`;
  const submissionsList = `<h3>Submission history · ${history.length}</h3>${
    history.length ? submissions(history) : '<p>No submissions yet.</p>'
  }`;
  if (data.legacy) {
    popup('Account details', summary + submissionsList);
    return;
  }
  const accountActions = user.suspended
    ? form('activate', user.id, '', 'Reactivate account')
    : form('suspend', user.id, field('reason', 'Reason for suspension'), 'Suspend account');
  const deletion = data.can_delete_users
    ? `<details class="danger"><summary>Delete account</summary>
       <p>This blocks sign-in and removes the user from this list. Submissions and reports are retained.</p>
       ${form('delete', user.id, field('reason', 'Reason for deletion', '', 'required maxlength="500"'), 'Delete account')}</details>`
    : '<p>Apply the updated portal.sql to enable soft deletion.</p>';
  popup(
    'Account details',
    `${summary}<p>${user.suspended ? 'Suspended' : 'Active'}</p><h3>Edit account</h3>${profile(user)}${accountActions}${deletion}${submissionsList}`,
  );
}
function content(row = {}) {
  const guide = page === 'guide';
  const fields = guide
    ? field('category', 'Category', row.category) +
      `<label>Disposal instructions<textarea name="instruction" required>${esc(row.disposal_instruction)}</textarea></label>`
    : field('address', 'Address', row.address) +
      field(
        'materials',
        'Accepted materials, separated by commas',
        row.accepted_materials?.join(', '),
      ) +
      field(
        'latitude',
        'Latitude',
        row.latitude,
        'type="number" step="any" min="-90" max="90" required',
      ) +
      field(
        'longitude',
        'Longitude',
        row.longitude,
        'type="number" step="any" min="-180" max="180" required',
      ) +
      field('phone', 'Phone (optional)', row.phone_number, '');
  popup(
    guide ? 'Waste guide entry' : 'Recycling point',
    form(
      page,
      row.id,
      field('name', guide ? 'Item name' : 'Facility name', row.name) +
        fields +
        `<label>Publication<select name="state">${options(states, row.state || 'draft')}</select></label>` +
        field('note', 'Verification source or note', row.note, '') +
        field('checked', 'Last verified', row.checked, `type="date" max="${day(Date.now())}"`) +
        '<small>Publication requires a verification source and date.</small>',
      'Preview changes',
    ),
  );
}
let pendingSave;
document.addEventListener('submit', (event) => {
  const operation = event.target.dataset.operation;
  if (!operation) return;
  event.preventDefault();
  const payload = Object.fromEntries(new FormData(event.target));
  for (const key in payload) payload[key] = payload[key].trim();
  const id = event.target.dataset.id;
  const row = data.items.find((i) => String(i.id) === id);
  const error = event.target.parentElement.closest('dialog')?.querySelector('[role=alert]');
  const warn = (text) => {
    if (error) error.textContent = text;
    else message(text);
  };
  if ([...event.target.elements].some((el) => el.required && !payload[el.name]))
    return warn('Complete all required fields.');
  if (payload.state === 'published' && (!payload.note || !payload.checked))
    return warn('Verify the source and date before publishing.');
  const preview = Object.entries(payload)
    .map(
      ([key, value]) =>
        `<p><b>${esc(key)}</b> ${esc({ decision: labels, state: states, role: roles }[key]?.[value] || value || '—')}</p>`,
    )
    .join('');
  if (id) payload.id = id;
  if (operation === 'correction') payload.original = row.admin_comment;
  if (payload.state) payload.modified = data[operation].find((r) => r.id === id)?.modified;
  pendingSave = { operation, payload };
  const subject =
    payload.name ||
    (['review', 'correction'].includes(operation)
      ? row.item_name
      : data.accounts.find((u) => u.id === payload.id)?.email || payload.id);
  const deleting = operation === 'delete';
  confirmation.innerHTML = `<h2>${{ delete: 'Delete app account', recycle: 'Record confirmed recycling', review: 'Publish review', correction: 'Correct comment', activate: 'Reactivate account', suspend: 'Suspend account', role: 'Change role' }[operation] || 'Save changes'}?</h2><strong>${esc(subject)}</strong>${preview}${deleting ? '<p>Access will be blocked. Submission and recycling history will be retained.</p>' : ''}<p role="alert"></p><div class="row"><button class="soft" data-close>Back</button><button id="save" class="${deleting ? 'danger' : ''}">${deleting ? 'Delete account' : 'Confirm and save'}</button></div>`;
  confirmation.showModal();
});
async function save() {
  if (saving) return;
  if (loading) {
    $('#confirm [role=alert]').textContent = 'Refresh in progress. Confirm again in a moment.';
    return;
  }
  saving = true;
  const revision = epoch;
  const { operation, payload } = pendingSave;
  confirmation.querySelectorAll('button').forEach((b) => (b.disabled = true));
  try {
    if (data.legacy) {
      if (operation !== 'review') throw Error('Apply portal.sql to enable this action.');
      check(
        await client
          .from('submissions')
          .update({
            status: payload.decision,
            admin_comment: payload.comment,
            reviewed_by: account.id,
            reviewed_at: new Date().toISOString(),
          })
          .eq('id', payload.id)
          .eq('status', 'pending')
          .select('id')
          .single(),
      );
    } else check(await client.rpc('portal_save', { operation, payload }));
    if (revision !== epoch) return;
    confirmation.close();
    detail.close();
    message(operation === 'review' ? 'Review saved to My Submissions.' : 'Changes saved.');
    await load();
  } catch (error) {
    if (revision === epoch) $('#confirm [role=alert]').textContent = error.message;
  } finally {
    saving = false;
    confirmation.querySelectorAll('button').forEach((b) => (b.disabled = false));
  }
}
confirmation.oncancel = (event) => {
  if (saving) event.preventDefault();
};
document.addEventListener('click', (event) => {
  const btn = event.target.closest('button');
  if (!btn) return;
  const { page: key, action, id, step } = btn.dataset;
  if (btn.hasAttribute('data-close')) btn.closest('dialog').close();
  if (btn.id === 'save') save();
  if (key) navigate(key);
  if (step) {
    offset += Number(step);
    render();
  }
  if (action === 'review') review(data.items.find((i) => String(i.id) === id));
  if (action === 'user') userDetail(data.users.find((u) => u.id === id));
  if (page === 'reports' && action === 'clear-dates') {
    filters = {};
    offset = 0;
    render();
  }
  if (action === 'content') content(data[page].find((r) => r.id === id));
  if (action === 'csv' && data.role === 'admin') exportCSV();
});
init();
