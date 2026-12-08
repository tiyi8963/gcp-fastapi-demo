FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

WORKDIR /app

# 先複製相依設定檔，善用 Docker Layer 快取加速建置
COPY pyproject.toml uv.lock* ./
RUN uv sync --no-dev --no-install-project

# 再複製應用程式碼
COPY . .

# Cloud Run 會透過環境變數 PORT 告知容器應監聽的埠號（預設 8080）
ENV PORT=8080
CMD ["sh", "-c", "uv run uvicorn main:app --host 0.0.0.0 --port ${PORT}"]
