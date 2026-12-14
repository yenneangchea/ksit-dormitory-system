<div align="center">

# KSIT Dormitory Management System

**An open-source campus residence operations platform for educational institutions in Cambodia and beyond.**

[![Next.js](https://img.shields.io/badge/Next.js-15-black?logo=next.js)](https://nextjs.org/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![React](https://img.shields.io/badge/React-19-149ECA?logo=react&logoColor=white)](https://react.dev/)
[![Express](https://img.shields.io/badge/Express-5-000000?logo=express&logoColor=white)](https://expressjs.com/)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

</div>

## Overview

KSIT Dormitory Management System is a full-stack campus and dormitory operations platform designed for technical institutes, universities, and educational institutions that are moving from paper registers and disconnected spreadsheets to reliable digital workflows.

The system brings student applications, room allocation, attendance, utility billing, maintenance, and role-specific administration into one auditable platform. It is especially useful for institutions in developing regions where staff need practical software that can run with lightweight infrastructure, support Khmer and Latin student records, and integrate with tools residents already use, including Telegram and KHQR-enabled payments.

This repository contains the complete application: a Next.js web portal, an Express REST API, Supabase/PostgreSQL schema assets, sample-data tooling, and operational documentation.

## Project goals

- Replace paper-based dormitory records with searchable, role-controlled digital workflows.
- Make room allocation repeatable, transparent, and capacity-aware.
- Give students self-service access to applications, bills, assignments, attendance, and maintenance requests.
- Reduce administrative effort through utility split-billing, QR workflows, and centralized reporting.
- Provide an adaptable open-source reference for institutions with limited implementation budgets.

## Key features

### Four-role access control

Dedicated experiences are protected server-side for the following roles:

| Role | Primary responsibilities |
| --- | --- |
| **Admin** | User and role administration, institutional oversight, reporting, application and maintenance governance. |
| **Manager** | Buildings, rooms, applications, assignments, resident rosters, billing, CSV exports, and daily operations. |
| **Teacher** | QR validation, attendance recording, and assigned-student visibility. |
| **Student** | Applications, assigned residence, bills, KHQR references, attendance visibility, and maintenance requests. |

JWT bearer-token authentication, bcrypt password hashing, and role-aware middleware protect operational API routes.

### Residence lifecycle

- Online dormitory applications with review and lifecycle status tracking.
- Academic, family, guarantor, document, and eligibility profile support.
- Automated waterfall room assignment that considers gender compatibility, major/year cohorts, available capacity, and deterministic building/floor/room ordering.
- Building and room inventory, occupancy tracking, bed capacity, and residence status management.
- Generated room QR codes and resident assignment records.

### Utility and KHQR billing

- Meter-based electricity, water, and service-cost calculations.
- Equal splitting across active residents.
- Per-student charges, payment status, and transaction references.
- Deterministic development KHQR references, with a server-side adapter boundary for an approved Bakong/KHQR provider.

> **Production note:** configure a secured institution-approved payment provider before using real transactions. Payment-provider credentials must remain backend-only and must never be placed in `NEXT_PUBLIC_*` variables.

### QR attendance and maintenance

- QR resolution validates a room and its active residents before a workflow is performed.
- Teachers can record or update daily attendance through QR-assisted workflows.
- Students can report maintenance issues linked to a room, with category and urgency fields.
- Managers and administrators can triage tickets, update status, and record resolution notes.

### Telegram Mini App integration

The backend validates Telegram Mini App `initData` with server-side signature and freshness checks. Telegram users can register or sign in and receive a normal application JWT; the server—not the client—controls the assigned role.

## Architecture

```text
Browser / Telegram Mini App
            |
            v
+---------------------------+
| Next.js App Router UI     |
| React + TypeScript        |
+---------------------------+
            | HTTPS / JSON
            v
+---------------------------+
| Express REST API          |
| JWT + RBAC middleware     |
| Domain workflow services  |
+---------------------------+
            |
            v
+---------------------------+
| Supabase / PostgreSQL     |
| Tables, constraints,      |
| indexes, triggers         |
+---------------------------+
```

## Technology stack

| Layer | Technology |
| --- | --- |
| Web application | Next.js 15 App Router, React 19, TypeScript 5 |
| UI | Tailwind CSS 4, shadcn/base-ui components, Lucide icons |
| API | Node.js, Express 5, JWT, bcrypt |
| Database | Supabase PostgreSQL and the Supabase JavaScript client |
| Integrations | Telegram Mini App authentication, KHQR-compatible payment reference boundary, optional Google Drive document storage |
| Testing | Node.js built-in test runner and project validation scripts |

## Repository structure

```text
ksit-dormitory-system/
├── frontend/                  # Next.js App Router portal
│   ├── src/app/               # Public pages, login, and four role dashboards
│   ├── src/components/        # Shared portal and UI components
│   ├── src/lib/               # Typed API client and shared definitions
│   └── .env.local.example     # Browser-safe frontend configuration
├── backend/                   # Node.js / Express REST API
│   ├── config/                # Supabase client configuration
│   ├── controllers/           # Authentication and domain workflows
│   ├── middleware/            # Authentication, authorization, and errors
│   ├── routes/                # REST route definitions
│   ├── services/              # Billing, storage, sync, and integration services
│   ├── lib/                   # Telegram authentication and application storage
│   ├── scripts/               # Seed and migration utilities
│   ├── tests/                 # Backend tests
│   └── .env.example           # Server-only configuration template
├── supabase/
│   ├── schema.sql             # Directly executable PostgreSQL/Supabase schema
│   └── migrations/            # Incremental, idempotent database migrations
├── scripts/                   # Supabase backup and restore scripts
├── docs/                      # Deployment and integration documentation
├── system_design.md           # Detailed schema and platform design
└── WATERFALL_ALGORITHM.md      # Room assignment algorithm reference
```

## Database overview

The Supabase/PostgreSQL model is centered on these domains:

- `users` and `academic_profiles`
- `buildings` and `rooms`
- `room_applications` and `room_assignments`
- `utility_bills` and `student_bills`
- `attendances`
- `maintenance_requests`
- operational announcements, documents, and supporting workflow records

Constraints, indexes, status types, occupancy support, and update triggers are defined in `supabase/schema.sql`. Incremental migrations are available under `supabase/migrations/` and should be applied in order for an existing installation.

## Getting started

### Prerequisites

- Node.js 18 or newer (Node.js LTS recommended)
- npm
- A Supabase project or a compatible local Supabase PostgreSQL environment
- Git
- Optional for integrations: a Telegram Bot, a Google Drive service account, and an approved KHQR provider endpoint

### 1. Clone the repository

```bash
git clone https://github.com/yenneangchea/ksit-dormitory-system.git
cd ksit-dormitory-system
```

### 2. Prepare Supabase

For a new Supabase project, open the Supabase SQL Editor and execute:

```text
supabase/schema.sql
```

For an existing deployment, apply the ordered files in `supabase/migrations/` instead of re-running a schema that is already in use. Review every migration in a development/staging database first.

### 3. Configure the backend

```bash
cd backend
cp .env.example .env
npm install
```

At minimum, configure the server-side values in `backend/.env`:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your_supabase_service_role_key
FRONTEND_URL=http://localhost:3000
PORT=5000
NODE_ENV=development
JWT_SECRET=replace_with_a_random_secret_of_at_least_32_characters
KHR_PER_USD=4100
```

`backend/.env.example` documents optional Telegram, Google Drive, KHQR, demo-seeding, and migration variables. Keep the service-role key, JWT secret, Telegram bot token, and payment-provider credentials on the server only.

### 4. Configure and start the frontend

Open a second terminal:

```bash
cd frontend
cp .env.local.example .env.local
npm install
npm run dev
```

The default frontend configuration is:

```env
NEXT_PUBLIC_API_URL=http://localhost:5000
```

Variables prefixed with `NEXT_PUBLIC_` are embedded into browser bundles and therefore must contain no secrets.

### 5. Start the backend

In the backend terminal:

```bash
npm run dev
```

The application is available at `http://localhost:3000`, and the unauthenticated API health endpoint is available at `http://localhost:5000/health`.

### 6. Optional: load safe sample data

```bash
cd backend
npm run seed:sample
```

The idempotent seeder creates clearly identified demonstration records. It should not be run against a production database unless those records are explicitly intended. Demo-account seeding uses password values supplied through environment variables.

## Useful commands

### Backend

```bash
cd backend
npm run dev            # Development server with nodemon
npm start              # Production-style Node.js server
npm test               # Run backend tests
npm run seed:sample    # Create/update safe sample records
```

### Frontend

```bash
cd frontend
npm run dev            # Development server
npm run lint           # ESLint
npm run build          # Production build
npm start              # Serve the production build
```

## API overview

The REST API uses JSON and `Authorization: Bearer <token>` for protected requests.

| Area | Representative endpoints |
| --- | --- |
| Authentication | `POST /api/auth/login`, `GET /api/auth/me`, Telegram registration/sign-in |
| Users | `GET /api/users`, role and academic-profile operations |
| Buildings and rooms | `GET/POST /api/buildings`, `GET/POST /api/rooms` |
| Applications | Submission, review, approval, rejection, and assignment workflows |
| Utility billing | Bill creation, resident split calculation, and payment updates |
| Attendance | QR room resolution and role-filtered attendance records |
| Maintenance | Ticket creation, triage, status transitions, and resolution notes |
| Storage | Approved student, attendance, and billing document workflows |

Refer to `backend/routes/` for the complete route surface and `backend/controllers/` for workflow behavior.

## Security and deployment considerations

- Never commit `.env` files, service-role keys, JWT secrets, bot tokens, payment-provider credentials, private keys, or real database dumps.
- Use a generated, high-entropy `JWT_SECRET` and HTTPS in production.
- Restrict CORS to trusted frontend origins.
- Configure and review Supabase Row Level Security for every deployment model.
- Apply least-privilege identities for operational database access.
- Rotate credentials immediately if they are exposed in a repository or commit history.
- Test migrations and backups in staging before production use. Backup scripts and recovery procedures are documented in `docs/LOCAL_SUPABASE_BACKUP.md`.
- Add rate limiting, centralized audit logging, secret scanning, and dependency monitoring as deployment requirements.

The included application is an implementation foundation. Institutions should complete privacy, accessibility, data-retention, payment, and local regulatory reviews before production deployment.

## Roadmap

- [ ] Institution-configurable academic terms and residence policies
- [ ] Supabase Row Level Security hardening and deployment examples
- [ ] Production Bakong/KHQR provider reference adapter
- [ ] Notification delivery for applications, bills, and maintenance updates
- [ ] Expanded audit trails and downloadable compliance reports
- [ ] Automated end-to-end role workflow tests
- [ ] Additional localization and accessibility improvements
- [ ] Containerized and infrastructure-as-code deployment options

## Contributing

Contributions are welcome from developers, designers, educators, dormitory operators, translators, and security researchers.

1. Search existing issues before opening a duplicate.
2. Fork the repository and create a focused branch.
3. Keep changes scoped and avoid destructive schema or route changes.
4. Add or update tests for behavior changes.
5. Run backend tests and the frontend lint/build checks.
6. Never include credentials or personal student data in code, issues, fixtures, or screenshots.
7. Open a pull request with the problem, implementation, migration impact, and validation steps.

Small, well-documented pull requests are preferred. Bug reports, accessibility improvements, localization help, documentation, and deployment guides are all valuable contributions.

## Evaluation checklist

Reviewers can quickly validate the project by:

1. Inspecting the architecture and domain schema in this README and `system_design.md`.
2. Applying `supabase/schema.sql` to a development Supabase project.
3. Copying the two environment examples and starting both applications.
4. Running `npm test` in `backend/`.
5. Running `npm run build` in `frontend/`.
6. Exercising the four dashboards and the application, assignment, billing, QR attendance, and maintenance workflows with safe sample data.

## License

Distributed under the [MIT License](LICENSE). Copyright © 2026 Chea Yenneang.
