FROM node:24.22.3-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends openjdk-17-jre-headless ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g firebase-tools@15.37.0 \
    && groupadd --system --gid 10001 firebase \
    && useradd --system --uid 10001 --gid firebase --create-home --home-dir /home/firebase firebase \
    && mkdir -p /home/firebase/.cache/firebase /srv \
    && chown -R firebase:firebase /home/firebase /srv

WORKDIR /srv
COPY --chown=firebase:firebase firebase.json .firebaserc ./

USER firebase
ENV HOME=/home/firebase

EXPOSE 9099

# Auth emulator listens on 9099. Node is already in the image; no curl or wget.
HEALTHCHECK --interval=10s --timeout=3s --start-period=30s --retries=5 \
  CMD node -e "fetch('http://127.0.0.1:9099/').then(()=>process.exit(0)).catch(()=>process.exit(1))"

CMD ["firebase", "emulators:start", "--only", "auth", "--project", "demo-gifto"]
