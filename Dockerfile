FROM rust:1-slim AS chef

RUN apt-get update && apt-get install -y --no-install-recommends pkg-config libssl-dev && rm -rf /var/lib/apt/lists/*
# Installed in its own layer so it is cached independently of the sources.
RUN cargo install cargo-chef --locked

WORKDIR /app

# Reduce the manifests to a recipe that only changes when the dependencies do.
FROM chef AS planner
COPY . .
RUN cargo chef prepare --recipe-path recipe.json

FROM chef AS builder
# Build the dependencies alone. This layer is reused for every source-only
# change, which is what keeps the image build off the full grammers rebuild.
COPY --from=planner /app/recipe.json recipe.json
# --all-targets also builds what the test binaries need, with the same release
# profile, so the tests below reuse these dependencies instead of a second
# (debug) build of them.
RUN cargo chef cook --release --all-targets --recipe-path recipe.json
COPY . .
RUN cargo test --release --locked
RUN cargo build --release --locked && ls -la /app/target/release/telegram*

FROM debian:trixie-slim

RUN apt-get update && apt-get upgrade -y --no-install-recommends && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*

COPY --from=builder /app/target/release/telegram_user_bot /app/telegram_user_bot

USER 10001

# Unhealthy as soon as the last successful Telegram round trip is older than
# two heartbeats; the heartbeat itself is written by schedulers::health.
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD [ -f /tmp/health ] && [ $(( $(date +%s) - $(stat -c %Y /tmp/health) )) -lt 120 ]

ENTRYPOINT ["/app/telegram_user_bot"]
