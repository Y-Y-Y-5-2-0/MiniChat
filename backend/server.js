const WebSocket = require("ws");

const PORT = process.env.PORT || 8080;
const wss = new WebSocket.Server({ port: PORT });
const clients = new Map();

function broadcast(payload) {
  const data = JSON.stringify(payload);
  for (const client of wss.clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(data);
    }
  }
}

wss.on("connection", (ws) => {
  clients.set(ws, { name: "Anonymous" });

  ws.on("message", (raw) => {
    let payload;
    try {
      payload = JSON.parse(raw.toString());
    } catch (error) {
      return;
    }

    if (payload.type === "join" && typeof payload.name === "string") {
      clients.set(ws, { name: payload.name });
      broadcast({
        type: "system",
        messageType: "text",
        content: `${payload.name} joined the chat.`,
        timestamp: Date.now(),
      });
      return;
    }

    if (payload.type === "message") {
      const senderName = clients.get(ws)?.name || payload.name || "Anonymous";
      broadcast({
        type: "message",
        senderName,
        messageType: payload.messageType,
        content: payload.content,
        timestamp: payload.timestamp || Date.now(),
      });
    }
  });

  ws.on("close", () => {
    const name = clients.get(ws)?.name;
    clients.delete(ws);
    if (name) {
      broadcast({
        type: "system",
        messageType: "text",
        content: `${name} left the chat.`,
        timestamp: Date.now(),
      });
    }
  });
});

console.log(`WebSocket chat server running on ws://0.0.0.0:${PORT}`);
