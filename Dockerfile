# -----------------------------
# Stage 1: Builder
# -----------------------------
FROM quay.io/ukhomeofficedigital/hof-nodejs:24.24.0_5-alpine@sha256:cc4d0b2118b0f8db31ebfa3927adac910f467a752a19f3c1d4c454b70fb4f89d AS builder

USER root
WORKDIR /app

COPY . /app

# hof-nodejs 24.24.0_5+ no longer ships npm/npx. If a dependency needs node-gyp
# (e.g. hot-shots -> optional unix-dgram), yarn tries to auto-install it and then
# silently skips the root "postinstall" (hof-build), so translations/default.json
# and public/ are never generated. Run the build explicitly so it can't be skipped.
RUN yarn install --frozen-lockfile --production && yarn build

# -----------------------------
# Stage 2: Runtime
# -----------------------------
FROM quay.io/ukhomeofficedigital/hof-nodejs:24.24.0_5-alpine@sha256:cc4d0b2118b0f8db31ebfa3927adac910f467a752a19f3c1d4c454b70fb4f89d

USER root

RUN addgroup --system nodejs --gid 998 && \
    adduser --system nodejs --uid 999 --home /app/ && \
    chown -R 999:998 /app/

WORKDIR /app

COPY --from=builder --chown=999:998 /app/node_modules /app/node_modules
COPY --from=builder --chown=999:998 /app/. /app

USER 999

HEALTHCHECK --interval=5m --timeout=3s \
 CMD curl --fail http://localhost:8080 || exit 1

CMD ["sh", "/app/run.sh"]

EXPOSE 8080
