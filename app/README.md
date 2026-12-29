# MEP Project Intelligence — Application

This directory contains the separate React + TypeScript cloud-app foundation. It does not replace the existing root-level GitHub Pages prototype.

## Requirements
- Node.js 20 or later
- npm

## Local development
1. Open a terminal in the `app/` directory.
2. Run `npm install`.
3. Copy `.env.example` to `.env.local`.
4. Keep the Supabase values blank until the development backend is provisioned.
5. Run `npm run dev`.

## Validation
- `npm run typecheck`
- `npm run build`

## Security
Only public Supabase URL and anon key belong in browser environment variables. Never add service-role keys, database passwords or AI provider secrets to this directory or commit them to Git.
