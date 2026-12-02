# Old, end-of-life base image on purpose: OS-level vulnerabilities for the runtime story.
FROM node:16-bullseye
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY src ./src
COPY views ./views
EXPOSE 8080
CMD ["node", "src/server.js"]
