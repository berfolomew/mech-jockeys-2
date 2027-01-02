"use strict";

const { spawn } = require("node:child_process");

const children = [
  spawn(process.execPath, ["server.js"], { stdio: "inherit" }),
  spawn(process.execPath, ["relay.js"], { stdio: "inherit" }),
];
let stopping = false;

function stop(signal = "SIGTERM") {
  if (stopping) return;
  stopping = true;
  for (const child of children) if (!child.killed) child.kill(signal);
}
for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => stop(signal));
for (const child of children) {
  child.on("error", () => {
    if (!stopping) {
      process.exitCode = 1;
      stop();
    }
  });
  child.on("exit", (code) => {
    if (!stopping) {
      process.exitCode = code === 0 ? 1 : (code || 1);
      stop();
    }
  });
}
