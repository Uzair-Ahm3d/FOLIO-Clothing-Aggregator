# FOLIO — Clothing Aggregator

A web scraper + search service that pulls public product catalogues from
clothing brands and lets users search across them by item, country, and price.
Brands that block requests are silently skipped.

## Architecture

```
┌─────────────┐    ┌──────────┐    ┌─────────┐    ┌──────────┐    ┌──────────┐
│ Brand sites │ -> │ Scrapers │ -> │ SQLite  │ -> │ FastAPI  │ -> │  React   │
│ (/products  │    │  (cron)  │    │ + FTS5  │    │  search  │    │ frontend │
│   .json)    │    └──────────┘    └─────────┘    └──────────┘    └──────────┘
└─────────────┘
```

### Why this shape, not "scrape on user request"

Scraping 10 brands per request takes 30+ seconds even when nothing blocks. Real
comparison sites pre-scrape on a schedule, store the data, and query their own
fast index. That's what this does:

- **Scrapers** run as a scheduled job (cron, K8s CronJob, GitHub Action)
- **SQLite + FTS5** gives you full-text search with ranking, no extra services
- **FastAPI** serves a clean REST API
- **React** consumes the API

You already run K8s — drop the scraper as a `CronJob` running every 6 hours,
the API as a `Deployment` + `Service`, and you're done.

## Project layout

```
clothing-scraper/
├── scrapers/
│   ├── base_scraper.py     # BaseScraper, Product dataclass
│   ├── shopify_scraper.py  # Generic Shopify /products.json scraper
│   ├── brands.py           # One subclass per real brand
│   ├── mock_scraper.py     # Demo data fallback (skip in prod)
│   └── run_all.py          # Orchestrator: runs concurrent scrapers, skips blocked
├── backend/
│   └── api.py              # FastAPI app: /api/search, /api/countries, /api/stats
├── data/
│   └── products.db         # SQLite, created by scrapers
└── frontend/
    └── folio.jsx           # React component (single-file, drop into any React app)
```

## How "skip blocked brands" works

Each scraper is wrapped in a try/except in the orchestrator. Three failure modes,
all silently skipped:

1. **HTTP 403 / 429 / 503** → `BaseScraper.fetch()` returns `None`, scraper
   raises `RuntimeError("brand appears to be blocking")`
2. **Network error / timeout** → caught after retries
3. **Schema change** (HTML or JSON layout shifted) → parse exception caught

In all three cases, the brand is logged as skipped but doesn't break the run.
The frontend never sees it. Users only see brands that actually returned data.

## Running locally

```bash
# 1. Install deps
pip install requests fastapi "uvicorn[standard]"

# 2. Populate the DB (real scrapers will get blocked from cloud IPs;
#    set USE_MOCK=1 to also seed demo brands so the API has data)
USE_MOCK=1 python -m scrapers.run_all

# 3. Start the API
uvicorn backend.api:app --reload --port 8000

# 4. Drop folio.jsx into a React app, point API_BASE to http://localhost:8000
```

Visit `http://localhost:8000/api/search?q=black+t-shirt&country=US` to confirm.

## API surface

| Endpoint              | What it does                                   |
| --------------------- | ---------------------------------------------- |
| `GET /api/search`     | `q` (query), `country`, `min_price`, `max_price`, `limit`, `offset` |
| `GET /api/countries`  | All countries with at least one in-stock item  |
| `GET /api/brands`     | All brands, optionally filtered by country     |
| `GET /api/categories` | Category counts                                |
| `GET /api/stats`      | DB stats — handy for Grafana                   |

## Adding a new brand

If it's a Shopify store:

```python
# scrapers/brands.py
class MyBrandScraper(ShopifyScraper):
    name = "My Brand"
    base_url = "https://mybrand.com"
    countries = ["US", "CA"]

ALL_SCRAPERS.append(MyBrandScraper)
```

If it's not Shopify, subclass `BaseScraper` directly and implement `scrape()`
returning `list[Product]`.

## Caveats / production notes

- **Datacenter IPs get blocked.** Real Shopify stores work fine from a
  residential IP or browser, but not from AWS/GCP IPs. For production:
  use rotating residential proxies (Bright Data, Oxylabs) or, better,
  switch to **affiliate APIs** (Rakuten, CJ, Awin, Skimlinks) which give you
  the same data legitimately and pay commission on clicks.
- **Currency normalization isn't done.** `/products.json` doesn't return
  currency reliably. In prod, fetch one variant's `price.currency` from
  `/products/{handle}.js` (Shopify's storefront endpoint) per brand and
  cache it.
- **Sizes are messy.** "M", "Medium", "38" all mean overlapping things.
  The FTS index hides this for search but you'll want a normalization
  step before computing things like "find me X in size M across brands."
- **Robots.txt.** `/products.json` is publicly served by Shopify and used
  by Google Shopping etc., but always check each brand's robots.txt
  before adding them, and respect rate limits.

## Monitoring (relevant to your DevOps work)

Add a `/metrics` endpoint to `api.py` exposing scraper success rate per brand,
last-scrape timestamp per brand, and product counts. Scrape it with Prometheus,
alert when a brand's success rate drops below 50% over 24h — that's how you
catch silent breakage from HTML/JSON changes.


Frontend only (Demo)
https://staging.d2nc5m3fn3diw3.amplifyapp.com
