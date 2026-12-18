
import { createClient } from
    'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

import { SUPABASE_URL, SUPABASE_KEY } from './config.js';

const $ = id => document.getElementById(id);

const msg = text => {
    $('message').textContent = text;
};

const el = (tag, text) => {
    const node = document.createElement(tag);

    if (text !== undefined) {
        node.textContent = text;
    }

    return node;
};

let client;
let user;
let rows = [];
let authRevision = 0;

function check(result) {
    if (result.error) {
        throw result.error;
    }

    return result.data;
}

class AccessDeniedError extends Error {}

// Display the loading screen.
function loadingView(text = 'Checking administrator session...') {
    $('loading').hidden = false;
    $('loadingText').textContent = text;
    $('loading').querySelector('progress').hidden = false;
    $('retry').hidden = true;

    $('login').hidden = true;
    $('dashboard').hidden = true;
    $('logout').hidden = true;
}

// Display a retry option without signing out.
function retryView(error) {
    loadingView('Unable to load the administrator portal.');

    $('loading').querySelector('progress').hidden = true;
    $('retry').hidden = false;

    msg(error.message || 'Please check your connection.');
}

// Display the administrator sign-in page.
function loginView() {
    authRevision++;

    user = null;
    rows = [];

    $('items').replaceChildren();
    $('stats').replaceChildren();

    $('loading').hidden = true;
    $('dashboard').hidden = true;
    $('logout').hidden = true;
    $('login').hidden = false;
}

// Display the authorized administrator dashboard.
function dashboardView() {
    $('loading').hidden = true;
    $('login').hidden = true;
    $('dashboard').hidden = false;
    $('logout').hidden = false;
}

// Verify the authenticated user and administrator role.
async function authorize() {
    const result = await client.auth.getUser();

    if (result.error) {
        if (
            result.error.status === 401 ||
            result.error.status === 403 ||
            result.error.name === 'AuthSessionMissingError'
        ) {
            throw new AccessDeniedError(
                'Your session is no longer valid.'
            );
        }

        throw result.error;
    }

    const currentUser = result.data.user;

    if (!currentUser) {
        throw new AccessDeniedError(
            'Administrator sign in required.'
        );
    }

    const profile = check(
        await client
            .from('profiles')
            .select('role')
            .eq('id', currentUser.id)
            .maybeSingle()
    );

    if (!profile || profile.role !== 'admin') {
        throw new AccessDeniedError(
            'Administrator access required.'
        );
    }

    return currentUser;
}

// Load administrator submissions.
async function load() {
    const revision = authRevision;
    const authorizedUser = await authorize();

    const submissions = check(
        await client
            .from('submissions')
            .select('*')
            .order('submitted_at', {
                ascending: false
            })
    );

    if (
        revision !== authRevision ||
        client.auth === undefined
    ) {
        return false;
    }

    user = authorizedUser;
    rows = submissions;

    await render();

    return revision === authRevision;
}

// Render dashboard statistics and submissions.
async function render() {
    const stats = $('stats');

    stats.replaceChildren();

    const statistics = [
        ['Total', rows.length],

        [
            'Pending',
            rows.filter(
                row => row.status === 'pending'
            ).length
        ],

        [
            'Suitable',
            rows.filter(
                row => row.status === 'suitable'
            ).length
        ],

        [
            'Not suitable',
            rows.filter(
                row => row.status === 'not_suitable'
            ).length
        ]
    ];

    for (const [label, count] of statistics) {
        const node = el('div', label);

        node.className = 'stat';
        node.append(el('strong', count));

        stats.append(node);
    }

    const list = $('items');

    list.replaceChildren();

    const filtered = rows.filter(
        row =>
            $('filter').value === 'all' ||
            row.status === $('filter').value
    );

    if (!filtered.length) {
        list.append(
            el('p', 'No submissions found.')
        );
    }

    for (const row of filtered) {
        const card = el('article');
        const photo = el('div', 'Loading photo…');
        const details = el('div');

        card.append(photo, details);
        list.append(card);

        details.append(
            el('h2', row.item_name),

            el(
                'p',
                `Status: ${row.status} · ${
                    new Date(
                        row.submitted_at
                    ).toLocaleString()
                }`
            )
        );

        if (row.admin_comment) {
            details.append(
                el('p', row.admin_comment)
            );
        }

        // Review pending submissions.
        if (row.status === 'pending') {
            const form = el('form');
            const decision = el('select');

            const options = [
                [
                    'suitable',
                    'Suitable for recycling'
                ],
                [
                    'not_suitable',
                    'Not suitable for recycling'
                ]
            ];

            for (const [value, text] of options) {
                const option = el('option', text);

                option.value = value;
                decision.append(option);
            }

            const comment = el('textarea');

            comment.required = true;

            comment.placeholder =
                'Enter recycling advice or reason';

            comment.setAttribute(
                'aria-label',
                'Administrator comment'
            );

            decision.setAttribute(
                'aria-label',
                'Review decision'
            );

            const button = el('button', 'Save review');

            form.append(decision, comment, button);
            details.append(form);

            form.onsubmit = async event => {
                event.preventDefault();

                if (!comment.value.trim()) {
                    return;
                }

                button.disabled = true;

                try {
                    const revision = authRevision;
                    const administrator = await authorize();

                    if (revision !== authRevision) {
                        return;
                    }

                    const updated = check(
                        await client
                            .from('submissions')
                            .update({
                                status: decision.value,

                                admin_comment:
                                    comment.value.trim(),

                                reviewed_by:
                                    administrator.id,

                                reviewed_at:
                                    new Date().toISOString()
                            })
                            .eq('id', row.id)
                            .eq('status', 'pending')
                            .select('id')
                            .single()
                    );

                    if (revision !== authRevision) {
                        return;
                    }

                    if (!updated) {
                        throw new Error(
                            'Review not saved.'
                        );
                    }

                    msg('Review saved.');

                    await load();

                } catch (error) {
                    if (error instanceof AccessDeniedError) {
                        await denyAccess(error);
                    } else {
                        msg(
                            error.message ||
                            'Review failed.'
                        );
                    }

                } finally {
                    button.disabled = false;
                }
            };
        }

        // Load submission image.
        client.storage
            .from('submission-images')
            .createSignedUrl(row.image_path, 3600)
            .then(({ data, error }) => {
                photo.replaceChildren();

                if (error || !data) {
                    photo.textContent =
                        'Photo unavailable';

                    return;
                }

                const image = el('img');

                image.alt = 'Submitted item';
                image.src = data.signedUrl;

                image.onerror = () => {
                    photo.textContent =
                        'Photo unavailable';
                };

                photo.append(image);
            })
            .catch(() => {
                photo.textContent =
                    'Photo unavailable';
            });
    }
}

// Enter the administrator dashboard.
async function enter() {
    const loaded = await load();

    if (loaded) {
        dashboardView();
    }
}

// Reject unauthorized or invalid sessions.
async function denyAccess(error) {
    loginView();

    try {
        check(
            await client.auth.signOut({
                scope: 'local'
            })
        );
    } catch (signOutError) {
        msg(signOutError.message);
        return;
    }

    msg(error.message || 'Administrator access required.');
}

// Restore an existing administrator session.
async function restoreSession() {
    loadingView();

    msg('');

    try {
        const { session } = check(
            await client.auth.getSession()
        );

        if (!session) {
            loginView();
            return;
        }

        await enter();

    } catch (error) {
        if (error instanceof AccessDeniedError) {
            await denyAccess(error);
        } else {
            // Temporary failures must not destroy
            // an otherwise valid administrator session.
            retryView(error);
        }
    }
}

// Initialize the administrator portal.
try {
    client = createClient(
        SUPABASE_URL,
        SUPABASE_KEY,
        {
            auth: {
                persistSession: true,
                autoRefreshToken: true
            }
        }
    );

    // Administrator sign-in.
    $('loginForm').onsubmit = async event => {
        event.preventDefault();

        const button =
            event.currentTarget.querySelector('button');

        button.disabled = true;

        try {
            msg('');

            check(
                await client.auth.signInWithPassword({
                    email: $('email').value.trim(),
                    password: $('password').value
                })
            );

            loadingView(
                'Verifying administrator access...'
            );

            await enter();

        } catch (error) {
            if (error instanceof AccessDeniedError) {
                await denyAccess(error);

            } else if (
                error.name === 'AuthApiError' &&
                !$('login').hidden
            ) {
                loginView();

                msg(
                    error.message ||
                    'Sign in failed.'
                );

            } else {
                retryView(error);
            }

        } finally {
            $('password').value = '';
            button.disabled = false;
        }
    };

    // Administrator sign-out.
    $('logout').onclick = async () => {
        try {
            check(
                await client.auth.signOut()
            );

            loginView();

            msg('Signed out.');

        } catch (error) {
            msg(error.message);
        }
    };

    // Refresh submissions without leaving dashboard.
    $('refresh').onclick = async () => {
        const button = $('refresh');

        button.disabled = true;

        try {
            msg('Refreshing submissions...');

            const loaded = await load();

            if (loaded) {
                msg('Updated.');
            }

        } catch (error) {
            if (error instanceof AccessDeniedError) {
                await denyAccess(error);
            } else {
                msg(error.message);
            }

        } finally {
            button.disabled = false;
        }
    };

    // Filter submissions.
    $('filter').onchange = render;

    // Retry temporary loading failures.
    $('retry').onclick = restoreSession;

    // Respond to session termination.
    client.auth.onAuthStateChange(event => {
        if (event === 'SIGNED_OUT') {
            loginView();
        }
    });

    // Check the existing session before showing
    // either the login page or dashboard.
    await restoreSession();

} catch (error) {
    $('loadingText').textContent =
        'Unable to initialize the administrator portal.';

    $('loading').querySelector('progress').hidden = true;

    msg(
        'Check config.js and your internet connection, ' +
        'then reload the page.'
    );
}
