FROM gcc:16.2.0

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    bc bison flex libssl-dev libelf-dev \
    dwarves cpio kmod rsync python3 \
    libncurses-dev zstd xz-utils && \
    rm -rf /var/lib/apt/lists/*
