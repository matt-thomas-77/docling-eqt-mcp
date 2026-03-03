
FROM python:3.11-slim-bookworm

# Install UV package manager
RUN pip install uv

WORKDIR /app

# Enable bytecode compilation
ENV UV_COMPILE_BYTECODE=1

# Install system dependencies required for docling (OCR, PDF processing)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1-mesa-glx \
    libglib2.0-0 \
    poppler-utils \
    tesseract-ocr \
    && rm -rf /var/lib/apt/lists/*

# Copy dependency files
COPY pyproject.toml uv.lock README.md ./

# Install all dependencies from the lockfile (ensures correct full dependency tree)
RUN uv sync --frozen --no-dev --no-install-project

# Copy application source code
COPY docling_mcp/ ./docling_mcp/

# Install the project itself from the lockfile
RUN uv sync --frozen --no-dev

# Replace torch/torchvision with CPU-only builds to reduce image size
# This swaps out the GPU version installed above without touching other packages
RUN uv pip install torch torchvision \
    --index-url https://download.pytorch.org/whl/cpu \
    --allow-insecure-host download.pytorch.org

# Add the virtual environment to PATH
ENV PATH="/app/.venv/bin:$PATH"

# Expose the port the app runs on
EXPOSE 8080

# Run the application
# Using streamable-http transport for container deployment as per README
# Binding to 0.0.0.0 to make it accessible from outside the container
CMD ["docling-mcp-server", "--transport", "streamable-http", "--host", "0.0.0.0", "--port", "8080"]
