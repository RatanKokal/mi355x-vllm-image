FROM vllm/vllm-openai-rocm:v0.34.0

USER root

ENV DEBIAN_FRONTEND=noninteractive \
    HF_HOME=/workspace/.cache/huggingface \
    HF_HUB_CACHE=/workspace/.cache/huggingface/hub \
    PYTHONUNBUFFERED=1

# Basic utilities
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    wget \
    curl \
    vim \
    htop \
    tmux \
    pciutils \
    python3-venv \
    && rm -rf /var/lib/apt/lists/*

# Hugging Face CLI
RUN python -m pip install --no-cache-dir huggingface_hub

# ROCm 10.0 profiling tools
# Includes ROCm Compute Profiler and ROCm Systems Profiler.
# The base ROCm SDK provides rocprofv3.
RUN python -m pip install --no-cache-dir \
    --index-url https://stable.repo.amd.com/rocm/whl-next/ \
    "rocm[profiler]==10.0.0"

# Fail the build if any required software is missing.
RUN set -eux; \
    (python -m pip check || echo 'pip check reported issues (non-fatal, pre-existing in base image)'); \
    python -c "import torch; print('PyTorch:', torch.__version__); print('HIP:', torch.version.hip)"; \
    python -c "import vllm; print('vLLM:', vllm.__version__)"; \
    hf --version; \
    command -v rocprofv3; \
    command -v rocprof-compute; \
    command -v rocprof-sys-instrument; \
    command -v rocprof-sys-sample; \
    rocprofv3 --help >/dev/null; \
    rocprof-compute --help >/dev/null; \
    rocprof-sys-instrument --help >/dev/null; \
    rocprof-sys-sample --help >/dev/null

COPY scripts/ /opt/scripts/
RUN chmod +x /opt/scripts/*.sh

WORKDIR /workspace

# The base image starts "vllm serve" by default; clear it so we get a shell.
ENTRYPOINT []
CMD ["/bin/bash"]
