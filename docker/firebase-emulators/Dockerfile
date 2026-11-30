FROM node:24.22.3-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends openjdk-17-jre-headless ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g firebase-tools@15.37.0

WORKDIR /srv
COPY firebase.json .firebaserc ./

EXPOSE 9099
CMD ["firebase", "emulators:start", "--only", "auth", "--project", "demo-gifto"]
