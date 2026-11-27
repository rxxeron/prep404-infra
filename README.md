# Prep404 Infrastructure & Polyrepo Orchestration (`prep404-infra`)

Orchestrates all Prep404 microservices locally via Docker Compose, houses PostgreSQL migrations (`db/`), and provides a polyrepo GitHub push script.

## Quick Start (Local Dev: All Microservices + Gateway on `:4040`)
```bash
cp .env.example .env
docker compose up --build -d
```

## Production / Free Deployment (`docker-compose.prod.yml`)
Hardened Compose for Supabase Postgres + password-protected internal Redis + Cloudflare Tunnel (`127.0.0.1:4040`):
```bash
cp .env.prod.example .env.prod
# Fill DATABASE_URL, JWT_SECRET, REDIS_PASSWORD, BILLING_WEBHOOK_SECRET, SUPABASE_*, CORS_ALLOWED_ORIGINS
docker compose --env-file .env.prod -f docker-compose.prod.yml up --build -d
```
- Uses external PostgreSQL (`DATABASE_URL`) and removes `postgres` / `adminer` and public backend ports (`4041`–`4047`).
- Add `--profile with-admin` if self-hosting `prep404-admin` in Docker instead of Vercel.

## Service Topology
| Service | Port | Repo |
|---|---|---|
| API Gateway (Nginx) | `4040` | `prep404-gateway` |
| Auth, Onboarding & Support | `4041` | `prep404-auth-service` |
| Exam, Question Bank & Practice | `4042` | `prep404-exam-service` |
| Real-time 1v1 Battle & Leaderboard | `4043` | `prep404-battle-service` |
| AI Tutor & Variant Generator | `4044` | `prep404-ai-service` |
| Analytics, Streaks & Notifications | `4045` | `prep404-analytics-notify-service` |
| Admin CMS & Blueprints | `4046` | `prep404-cms-service` |
| Admin Studio (Next.js) | `3001` | `prep404-admin` |
| Landing Site | `3000` | `prep404-landing` |

## Pushing All Separate Repositories to GitHub
```powershell
# Using GitHub CLI (creates repos + pushes automatically):
.\push_all_repos.ps1 -GithubOwner rxxeron -CreateWithGhCli -Private

# Or if you already created the empty repos on GitHub:
.\push_all_repos.ps1 -GithubOwner rxxeron
```
