# ==============================
# 🐳 Agentic AI Trading Dockerfile
# ==============================

# Base image
FROM python:3.12-slim

# Install curl for healthcheck
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy the entire project
COPY . /app

# ==============================
# 📦 Install dependencies
# ==============================

# Move into IntelliTrade module which contains pyproject.toml
WORKDIR /app/intellitrade
RUN pip install --no-cache-dir .

# Return to app root for running the application
WORKDIR /app

# ==============================
# 🌐 Expose port for Gradio UI
# ==============================
EXPOSE 7860

# ==============================
# 🩺 Healthcheck
# ==============================
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl --fail http://localhost:7860 || exit 1

# ==============================
# 🚀 Entrypoint
# ==============================
# Use the main IntelliTrade app as entrypoint
CMD ["python", "intellitrade/app.py"]

# ==============================
# 🧹 Suggested .dockerignore entries
# ==============================
# __pycache__/
# *.pyc
# *.pyo
# *.pyd
# .env
# *.db
# backups/
# .git/
# .venv/
# venv/
# node_modules/
# *.log
# .DS_Store
# .vscode/
# .idea/
