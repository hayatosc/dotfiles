import assert from "node:assert/strict";
import test from "node:test";
import { formatOpError } from "./op.ts";

test("formatOpError reports aborted operations without leaking child output", () => {
	const controller = new AbortController();
	controller.abort();
	const error = formatOpError(["read", "op://vault/item/credential"], new Error("secret-output"), controller.signal);
	assert.equal(error.message, "1Password read op://vault/item/credential was aborted");
});

test("formatOpError reports missing op binary", () => {
	const missing = Object.assign(new Error("spawn op ENOENT"), { code: "ENOENT" });
	const error = formatOpError(["read", "op://vault/item/credential"], missing);
	assert.equal(error.message, "1Password CLI (op) was not found in PATH");
});

test("formatOpError reports command timeout separately from auth failure", () => {
	const timedOut = Object.assign(new Error("Command failed"), { killed: true, signal: "SIGTERM" });
	const error = formatOpError(["read", "op://vault/item/credential"], timedOut);
	assert.equal(error.message, "1Password read op://vault/item/credential timed out after 30s");
});

test("formatOpError preserves generic auth and permission guidance for other errors", () => {
	const failed = Object.assign(new Error("secret-output"), { code: 1 });
	const error = formatOpError(["item", "edit", "item-id"], failed);
	assert.equal(error.message, "1Password item edit failed; check op authentication and vault permissions");
});
