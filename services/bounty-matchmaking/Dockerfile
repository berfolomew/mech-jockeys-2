FROM node:22-alpine
WORKDIR /app
COPY server.js relay.js state_store.js start.js ./
ENV PORT=8080
ENV RELAY_PORT=24591
EXPOSE 8080/tcp
EXPOSE 24591/udp
CMD ["node", "start.js"]
