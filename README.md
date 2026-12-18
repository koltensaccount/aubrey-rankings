# Aubrey Rankings

Aubrey Rankings is a self-hosted web application for ranking movies, television series, seasons, episodes, and custom collections. The project draws its format from "Aubrey's Awesome and Correct Black Mirror Ratings".

## What it does

- Each account has a private library, custom rating systems, and personal reviews.
- Users can rank media in three modes:
  - TV show rankings sort episodes or seasons and pull metadata and stills from TMDB.
  - Movie franchise rankings track official TMDB collections alongside custom entries.
  - Custom collections combine movies, television shows, seasons, episodes, and manual entries.
- Weighted rating systems let users define scoring categories such as Acting, Writing, Vibes, Cinematography, and Sound Design with editable weights. Each system supports 1 to 5, 1 to 10, and 1 to 100 scales and recalculates weighted averages as scores change.
- Artwork pulls posters and stills from TMDB and supports custom image uploads, cropping, and fallback images.
- The interface defaults to dark mode, uses Motion for animations, and adapts to desktop and mobile screens.

## Tech stack

- The frontend uses Next.js App Router, TypeScript, Tailwind CSS, shadcn/ui, and Motion.
- The backend uses PostgreSQL, Drizzle ORM, and Better Auth.
- External services include the TMDB API for media metadata and Resend for transactional email.
- Deployment uses Docker Compose and Cloudflare Tunnel.

## Getting started

### Prerequisites

Local development requires Node.js 20 or later and PostgreSQL 16 or later.

### Local setup

1. Copy `.env.example` to `.env.local` and fill in the required environment variables:
   ```bash
   cp .env.example .env.local
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Push the database schema:
   ```bash
   npm run db:push
   ```
4. Start the development server:
   ```bash
   npm run dev
   ```
5. Open [http://localhost:3000](http://localhost:3000) in a browser.
