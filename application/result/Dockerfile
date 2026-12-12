
FROM node:20-alpine

RUN apk add --no-cache curl tini

WORKDIR /app

COPY package*.json ./

RUN npm ci \
    && npm cache clean --force

COPY . .

ENV PORT=80

EXPOSE 80

ENTRYPOINT ["/sbin/tini", "--"]

CMD ["node", "server.js"]