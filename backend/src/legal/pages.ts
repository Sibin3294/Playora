/** Public HTML legal pages for Play Console / external links. */

const shell = (title: string, bodyHtml: string) => `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${title} · Playora</title>
  <style>
    body { font-family: system-ui, -apple-system, Segoe UI, sans-serif; margin: 0; background: #050713; color: #f4f7ff; }
    main { max-width: 720px; margin: 0 auto; padding: 32px 20px 64px; line-height: 1.55; }
    h1 { font-size: 1.75rem; margin: 0 0 8px; }
    .muted { color: #9aa3c7; margin-bottom: 28px; }
    h2 { font-size: 1.1rem; margin-top: 1.6rem; color: #33f0ff; }
    a { color: #33f0ff; }
    p, li { color: #d7def7; }
  </style>
</head>
<body>
  <main>
    <h1>${title}</h1>
    <p class="muted">Playora · Last updated: 6 December 2026</p>
    ${bodyHtml}
  </main>
</body>
</html>`;

export const privacyHtml = shell(
  'Privacy Policy',
  `
  <p>Playora (“we”, “us”) provides a multi-category game hub. This Privacy Policy explains what information we collect and how we use it.</p>
  <h2>1. Information we collect</h2>
  <ul>
    <li>Account data — if you register: email address, password (stored hashed), and optional display name.</li>
    <li>Guest data — a device identifier created on your device so guest progress can continue across sessions.</li>
    <li>Gameplay data — scores, levels, hunt history, cricket rooms/matches, and similar progress needed to run the games.</li>
    <li>App information — basic technical details needed to operate the service (for example API requests).</li>
  </ul>
  <p>We do not sell your personal information. We do not use third-party advertising SDKs in the current version of Playora.</p>
  <h2>2. How we use information</h2>
  <ul>
    <li>To create and secure your account or guest session.</li>
    <li>To sync gameplay progress and deliver game features.</li>
    <li>To provide customer support when you contact us.</li>
    <li>To maintain security, prevent abuse, and improve reliability.</li>
  </ul>
  <h2>3. Storage and retention</h2>
  <p>Account and gameplay data are stored on our cloud servers. We keep data while your account or guest profile is active. If you delete your account, we remove associated account and gameplay records from our systems, subject to short-term backups required for reliability.</p>
  <h2>4. Sharing</h2>
  <p>We share data only with infrastructure providers that host our API/database, and only as needed to run Playora. We may disclose information if required by law.</p>
  <h2>5. Children</h2>
  <p>Playora is not directed at children under 13. If you believe a child has provided personal data, contact us and we will take appropriate steps.</p>
  <h2>6. Your choices</h2>
  <ul>
    <li>Update your display name in Profile (when signed in).</li>
    <li>Sign out at any time.</li>
    <li>Delete your account from the app menu when signed in. Guests can clear local app data in device settings.</li>
    <li>Contact us to ask questions about your data.</li>
  </ul>
  <h2>7. Security</h2>
  <p>We use industry-standard practices such as hashed passwords and authenticated API access. No method of transmission or storage is 100% secure.</p>
  <h2>8. Contact</h2>
  <p>Email: <a href="mailto:srjtechsupport@gmail.com">srjtechsupport@gmail.com</a></p>
  `,
);

export const termsHtml = shell(
  'Terms of Service',
  `
  <p>Welcome to Playora. By downloading or using the app you agree to these Terms.</p>
  <h2>1. The service</h2>
  <p>Playora is a game hub with categories such as number games, sports, and cards. Features may change, and some content may be online-only.</p>
  <h2>2. Accounts and guests</h2>
  <p>You may play as a guest or create an account. You are responsible for keeping login details secure. Guests are tied to the device and may lose progress if app data is cleared.</p>
  <h2>3. Acceptable use</h2>
  <p>You agree not to cheat, harass others, overload our servers, or use Playora for unlawful purposes.</p>
  <h2>4. Virtual progress</h2>
  <p>Points, streaks, unlocks, and similar items have no real-world cash value and may be reset when we balance games or fix issues.</p>
  <h2>5. Intellectual property</h2>
  <p>Playora branding, UI, and original game content belong to us or our licensors.</p>
  <h2>6. Disclaimer</h2>
  <p>Playora is provided “as is”. We do not guarantee uninterrupted or error-free play.</p>
  <h2>7. Termination</h2>
  <p>You may stop using Playora and delete your account. We may suspend access for abuse or to protect the service.</p>
  <h2>8. Contact</h2>
  <p>Email: <a href="mailto:srjtechsupport@gmail.com">srjtechsupport@gmail.com</a></p>
  `,
);
