# Contributing to KSIT Dormitory Management System

Thank you for your interest in improving the KSIT Dormitory Management System! Contributions from developers, educators, dormitory operators, translators, and security researchers are warmly welcomed.

## Getting Started

1. **Search existing issues** before opening a duplicate.
2. **Fork** the repository and create a focused branch from `main`:
   ```bash
   git checkout -b feat/your-feature-name
   ```
3. **Configure local environment variables** using the provided templates:
   - `backend/.env.example` -> `backend/.env`
   - `frontend/.env.local.example` -> `frontend/.env.local`
   - Never commit `.env`, `.env.local`, service-role keys, or real student data.

## Development & Verification

Before opening a pull request, please verify both workspaces locally:

### Backend
```bash
cd backend
npm install
npm test
```

### Frontend
```bash
cd frontend
npm install
npm run lint
npm run build
```

## Pull Request Guidelines

- Keep changes scoped to a single feature, bug fix, or documentation improvement.
- Avoid destructive changes to existing database migrations, routes, or role-based access controls.
- Add or update tests in `backend/tests/` when modifying backend contracts or domain logic.
- Include a clear summary of the problem, solution, and verification steps in your PR description.
