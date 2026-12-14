# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :--- |
| `v1.0.x` | Yes |
| `< v1.0.0` | No |

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities.

Instead, report suspected vulnerabilities privately through **GitHub Security Advisories** (`Security` -> `Advisories` -> `Report a vulnerability` on `yenneangchea/ksit-dormitory-system`).

When reporting, please include:
- A description of the vulnerability and affected component (`frontend`, `backend`, or `supabase` schema/RLS).
- Steps to reproduce or a minimal proof of concept.
- Any suggested remediation or mitigation.

## Security Practices

- Keep `SUPABASE_SERVICE_ROLE_KEY`, `JWT_SECRET`, `TELEGRAM_BOT_TOKEN`, Google Drive service account credentials, and KHQR provider secrets strictly server-side.
- Never commit `.env` files, database dumps containing personal student data, or live credentials.
- Rotate any credential immediately if it is accidentally exposed.
