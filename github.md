# FOLIO — Clothing Aggregator

## Brief Description
FOLIO is a full-stack, big data web scraper and search service that pulls public product catalogues from various clothing brands and allows users to search across them by item, country, and price. It features a robust real-time data ingestion pipeline using Kafka and Spark, machine learning-based site filtering using a `RandomForestClassifier`, and a scalable architecture comprising a FastAPI backend and a React frontend.

---

## Relevant `.gitignore` Components
When setting up the repository, the following `.gitignore` components are crucial to keep the repository clean from dependencies, build artifacts, and local environment files:

```gitignore
# Logs
logs
*.log
npm-debug.log*
yarn-debug.log*
yarn-error.log*
pnpm-debug.log*
lerna-debug.log*

# Dependencies
node_modules
__pycache__/

# Build and Environment
dist
dist-ssr
*.local
data/*.db # To avoid committing large SQLite databases

# Editor directories and files
.vscode/*
!.vscode/extensions.json
.idea
.DS_Store
*.suo
*.ntvs*
*.njsproj
*.sln
*.sw?
```

---

## Project Details

### Architecture & Data Pipeline
The application architecture is designed to handle high-throughput web scraping and real-time data streaming rather than scraping on user request, which would be prohibitively slow.
- **Scrapers:** Automated Python scrapers (e.g., `clothing_scraper.py`, `ml_scraper.py`) discover and extract data from brand websites on a scheduled basis.
- **Kafka & Spark Streaming:** The ingested data is streamed through an Apache Kafka broker and processed by an Apache Spark streaming application (`spark-stream/stream_job.py`). This pipeline cleans the data, drops duplicates, and handles schema parsing before storing it.
- **Database:** Processed listings are stored in a local SQLite database utilizing FTS5 (Full-Text Search) for rapid, responsive search querying.
- **Backend (FastAPI):** A fast, RESTful API serves the frontend with endpoints for search, country filtering, brand filtering, and site statistics.
- **Frontend (React):** A dynamic React frontend (using Vite) provides an interactive UI, fetching real-time data and rendering recommendations and product aggregations smoothly.

### Machine Learning Integration
The project utilizes multiple machine learning techniques to enhance functionality and user experience:
- **Site Filtering (`ml_scraper.py`):** A `RandomForestClassifier` analyzes the structure and content of dynamically discovered websites to predict accessibility and determine if a brand's site is suitable for scraping, actively avoiding bot-blocking mechanisms.
- **Personalized Recommendations (`recommendation_ml.py`):** A content-based recommendation engine leverages **TF-IDF (Term Frequency-Inverse Document Frequency)** and **Cosine Similarity**. It analyzes a user's past search history to compute similarity scores against the product catalog, providing highly relevant and personalized clothing recommendations.

### User Authentication & Persistence
- **Firebase Integration:** The application utilizes Firebase Authentication to manage user sign-ups and secure logins. Cloud Firestore is employed to persist user profiles and track individual search histories. This ensures returning users receive tailored product recommendations immediately upon logging in and maintains a seamless, customized user experience across sessions.

### Resilience and Error Handling
The scraping orchestrator is built with fault tolerance. It silently skips brands that return HTTP 403/429/503 errors, encounter network timeouts, or have unpredictable schema changes. This ensures the Kafka-Spark pipeline remains unblocked and only valid, clean data reaches the frontend.

### Running the Stack
To launch the full stack, developers can use the `start.bat` script or run the React frontend and Python backend simultaneously, alongside the Dockerized Kafka and Spark containers defined in the `docker-compose.yml`.

