# Hugging Face Spaces (Docker SDK) — FastAPI backend for FOLIO
FROM python:3.12-slim

WORKDIR /app

# Install Python deps first for better build-layer caching
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy backend code + seed database (the build context only contains
# what the deploy script copied into the Space repo)
COPY . .

# HF Spaces routes all traffic to this port
EXPOSE 7860

CMD ["uvicorn", "backend.api:app", "--host", "0.0.0.0", "--port", "7860"]
