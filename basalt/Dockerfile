# Basalt fork by abliter8-ai (MIT), which reads the EXL3 packs; upstream Basalt refuses them.
# Official release archive, pinned by SHA-256. RTX 50 only (sm_120). No model weights inside, nothing is compiled.
#   docker build -t basalt-abliter8:0.10.0 basalt/
ARG CUDA_VERSION=13.3.1
FROM nvidia/cuda:${CUDA_VERSION}-runtime-ubuntu24.04

ARG BASALT_TAG=v0.10.0-abliter8.1
ARG BASALT_SHA256=27acbaf84f59d1e9cca7dab9eb2fe8ee1aa3d423d99096c538103ba69eca7458
ARG UV_VERSION=0.11.32
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl python3 python3-venv \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    curl -fsSL -o /tmp/basalt.tar.gz "https://github.com/abliter8-ai/basalt/releases/download/${BASALT_TAG}/basalt-${BASALT_TAG}-linux-x64.tar.gz"; \
    echo "${BASALT_SHA256}  /tmp/basalt.tar.gz" | sha256sum -c -; \
    mkdir -p /opt/basalt; tar xzf /tmp/basalt.tar.gz -C /opt/basalt --strip-components=1; rm /tmp/basalt.tar.gz; \
    python3 -m venv /tmp/uv; /tmp/uv/bin/pip install -q "uv==${UV_VERSION}"; \
    cd /opt/basalt; \
    UV_PYTHON=/usr/bin/python3 UV_PYTHON_PREFERENCE=only-system UV_PYTHON_DOWNLOADS=never UV_LINK_MODE=copy \
      /tmp/uv/bin/uv sync --frozen --no-cache; \
    rm -rf /tmp/uv; chmod -R a+rX /opt/basalt

ENV HOME=/data PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PATH=/opt/basalt/bin:$PATH
WORKDIR /opt/basalt
EXPOSE 18080
ENTRYPOINT ["basalt"]
CMD ["doctor"]
