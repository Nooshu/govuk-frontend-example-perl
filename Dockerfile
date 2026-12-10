# Cloud Run image.
# Stage 1: Node — pin govuk-frontend and compile Sass.
# Stage 2: Perl — install Mojolicious and Crypt::URandom into ./local.
# Stage 3: Runtime — Perl + local deps + Frontend assets + baseline policy.

FROM node:22-bookworm AS styles
WORKDIR /build
COPY package.json package-lock.json ./
RUN npm ci
COPY styles ./styles
COPY scripts ./scripts
RUN npm run build:styles

FROM perl:5.40-bookworm AS perl-deps
WORKDIR /app
RUN cpanm --notest App::cpanminus \
  && cpanm --notest -L /app/local Mojolicious@9.55 Crypt::URandom@0.55

FROM perl:5.40-slim-bookworm
WORKDIR /app
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/*

COPY --from=perl-deps /app/local ./local
COPY --from=styles /build/node_modules/govuk-frontend ./node_modules/govuk-frontend
COPY --from=styles /build/dist ./dist
COPY lib ./lib
COPY script ./script
COPY baseline ./baseline
COPY package.json ./
COPY cpanfile ./

ENV PERL5LIB=/app/lib:/app/local/lib/perl5 \
    DEMOS_ENABLED=true \
    NODE_ENV=production

EXPOSE 8080
CMD ["perl", "script/govuk-example"]
